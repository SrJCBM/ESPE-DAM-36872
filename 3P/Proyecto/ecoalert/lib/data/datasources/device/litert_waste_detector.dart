import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:flutter_litert/flutter_litert.dart' hide CameraFrame;

import '../../../domain/entities/detection.dart';
import '../../../domain/entities/failure.dart';
import '../../../domain/repositories/waste_detector.dart';
import 'yolo_codec.dart';

/// Detector YOLO11 que corre con LiteRT en un isolate propio.
///
/// El isolate conserva el intérprete abierto, así que la interfaz no se
/// bloquea durante la conversión del cuadro ni durante la inferencia.
class LiteRtWasteDetector implements WasteDetector {
  LiteRtWasteDetector({this.assetPath = defaultAsset});

  static const defaultAsset = 'assets/models/residuos_yolo11s_int8.tflite';

  final String assetPath;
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
    final asset = await rootBundle.load(assetPath);
    final model = asset.buffer.asUint8List(
      asset.offsetInBytes,
      asset.lengthInBytes,
    );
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
      (responses.sendPort, model),
      onError: responses.sendPort,
      onExit: responses.sendPort,
      debugName: 'detector-residuos',
    );
    return ready.future;
  }

  void _failPending() {
    for (final completer in _pending.values) {
      completer.completeError(const Failure('El análisis se interrumpió.'));
    }
    _pending.clear();
  }

  static void _run((SendPort, Uint8List) setup) {
    final (responses, model) = setup;
    final interpreter = Interpreter.fromBuffer(
      model,
      options: InterpreterOptions()..threads = 4,
    )..allocateTensors();
    final requests = ReceivePort();
    responses.send(requests.sendPort);
    requests.listen((message) {
      final (id, payload) = message as (int, Object);
      try {
        final watch = Stopwatch()..start();
        final image = payload is CameraFrame
            ? YoloCodec.encodeFrame(payload)
            : YoloCodec.encodePhoto(payload as Uint8List);
        interpreter.getInputTensor(0).data = image.pixels.buffer.asUint8List();
        interpreter.invoke();
        final raw = Uint8List.fromList(interpreter.getOutputTensor(0).data);
        final detections = YoloCodec.decode(raw.buffer.asFloat32List(), image);
        responses.send((
          id,
          DetectionResult(
            detections: detections,
            aspectRatio: image.aspectRatio,
            elapsed: watch.elapsed,
          ),
        ));
      } on Object catch (error) {
        responses.send((id, '$error'));
      }
    });
  }
}
