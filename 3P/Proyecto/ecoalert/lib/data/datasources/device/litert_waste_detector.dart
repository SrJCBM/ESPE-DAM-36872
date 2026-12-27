import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_litert/flutter_litert.dart' hide CameraFrame, Detection;

import '../../../domain/entities/detection.dart';
import '../../../domain/entities/failure.dart';
import '../../../domain/repositories/waste_detector.dart';
import 'yolo_codec.dart';

/// Detector YOLO11 que corre con LiteRT en un isolate propio.
///
/// La vista en vivo usa un modelo. Las fotos pasan además por otro de más
/// resolución y se promedian los dos resultados.
/// El isolate conserva los intérpretes abiertos, así que la interfaz no se
/// bloquea durante la conversión del cuadro ni durante la inferencia.
class LiteRtWasteDetector implements WasteDetector {
  static const _liveAsset = 'assets/models/residuos_yolo11s_int8.tflite';
  static const _detailAsset = 'assets/models/residuos_yolo11s_960_int8.tflite';

  final _pending = <int, Completer<DetectionResult>>{};

  Future<SendPort>? _worker;
  Isolate? _isolate;
  ReceivePort? _responses;
  int _nextId = 0;
  bool _busy = false;

  @override
  Future<void> warmUp() async => _start();

  @override
  Future<DetectionResult> detectPhoto(String path) async =>
      _request(await File(path).readAsBytes());

  @override
  Future<DetectionResult?> detectFrame(CameraFrame frame) async {
    if (_busy) return null;
    _busy = true;
    try {
      return await _request(frame);
    } finally {
      _busy = false;
    }
  }

  @override
  Future<void> dispose() async {
    _isolate?.kill(priority: Isolate.immediate);
    _responses?.close();
    _failPending();
    _isolate = null;
    _responses = null;
    _worker = null;
  }

  Future<DetectionResult> _request(Object payload) async {
    final port = await _start();
    final id = _nextId++;
    final completer = _pending[id] = Completer<DetectionResult>();
    port.send((id, payload));
    return completer.future;
  }

  Future<SendPort> _start() => _worker ??= _spawn().onError((error, stack) {
    _worker = null;
    throw const Failure('No se pudo iniciar el detector de residuos.');
  });

  Future<SendPort> _spawn() async {
    final models = (await _load(_liveAsset), await _load(_detailAsset));
    final ready = Completer<SendPort>();
    final responses = _responses = ReceivePort();
    responses.listen((message) {
      switch (message) {
        case final SendPort port:
          ready.complete(port);
        case (final int id, final DetectionResult result):
          _pending.remove(id)?.complete(result);
        case (final int id, final String _):
          _pending
              .remove(id)
              ?.completeError(const Failure('No se pudo analizar la imagen.'));
        default:
          // Error sin atrapar o cierre del isolate.
          if (!ready.isCompleted) {
            ready.completeError(const Failure('Detector no disponible.'));
          }
          _failPending();
          _worker = null;
      }
    });
    _isolate = await Isolate.spawn(
      _run,
      (responses.sendPort, models),
      onError: responses.sendPort,
      onExit: responses.sendPort,
      debugName: 'detector-residuos',
    );
    return ready.future;
  }

  static Future<Uint8List> _load(String path) async {
    final asset = await rootBundle.load(path);
    return asset.buffer.asUint8List(asset.offsetInBytes, asset.lengthInBytes);
  }

  void _failPending() {
    for (final completer in _pending.values) {
      completer.completeError(const Failure('El análisis se interrumpió.'));
    }
    _pending.clear();
  }

  static void _run((SendPort, (Uint8List, Uint8List)) setup) {
    final (responses, (liveModel, detailModel)) = setup;
    final live = _open(liveModel);
    // Se abre con la primera foto para no ocupar memoria en la vista en vivo.
    late final detail = _open(detailModel);
    final requests = ReceivePort();
    responses.send(requests.sendPort);
    requests.listen((message) {
      final (id, payload) = message as (int, Object);
      try {
        final watch = Stopwatch()..start();
        final List<Detection> detections;
        final double aspectRatio;
        if (payload is CameraFrame) {
          final image = YoloCodec.encodeFrame(payload);
          detections = YoloCodec.decode(_infer(live, image), image);
          aspectRatio = image.aspectRatio;
        } else {
          final photo = YoloCodec.decodePhoto(payload as Uint8List);
          final image = YoloCodec.encodePhoto(photo);
          final large = YoloCodec.encodePhoto(
            photo,
            size: YoloCodec.detailSize,
          );
          detections = YoloCodec.combine([
            YoloCodec.candidates(_infer(live, image), image),
            YoloCodec.candidates(_infer(detail, large), large),
          ]);
          aspectRatio = image.aspectRatio;
        }
        responses.send((
          id,
          DetectionResult(
            detections: detections,
            aspectRatio: aspectRatio,
            elapsed: watch.elapsed,
          ),
        ));
      } on Object catch (error) {
        responses.send((id, '$error'));
      }
    });
  }

  static Interpreter _open(Uint8List model) =>
      Interpreter.fromBuffer(model, options: InterpreterOptions()..threads = 4)
        ..allocateTensors();

  static Float32List _infer(Interpreter interpreter, LetterboxedImage image) {
    interpreter.getInputTensor(0).data = image.pixels.buffer.asUint8List();
    interpreter.invoke();
    return Uint8List.fromList(interpreter.getOutputTensor(0).data).buffer
        .asFloat32List();
  }
}
