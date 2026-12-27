import 'dart:typed_data';

import 'package:ecoalert/data/datasources/device/photo_compressor.dart';
import 'package:ecoalert/data/datasources/device/yolo_codec.dart';
import 'package:ecoalert/domain/entities/detection.dart';
import 'package:ecoalert/domain/entities/waste_category.dart';
import 'package:ecoalert/domain/repositories/waste_detector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

const _size = YoloCodec.inputSize;

/// Salida con candidatos (cx, cy, ancho, alto, clase, puntaje) en píxeles.
Float32List output(List<(double, double, double, double, int, double)> boxes) {
  final channels = 4 + YoloCodec.classes.length;
  final data = Float32List(channels * boxes.length);
  for (final (i, (cx, cy, w, h, label, score)) in boxes.indexed) {
    for (final (row, value) in [cx, cy, w, h].indexed) {
      data[row * boxes.length + i] = value;
    }
    data[(4 + label) * boxes.length + i] = score;
  }
  return data;
}

LetterboxedImage letterbox(int width, int height, {int size = _size}) =>
    LetterboxedImage(
      pixels: Float32List(0),
      size: size,
      contentWidth: width,
      contentHeight: height,
      aspectRatio: width / height,
    );

/// Color del cuadrado de entrada en la posición dada, de 0 a 255.
List<int> pixel(LetterboxedImage image, int x, int y) {
  final index = (y * _size + x) * 3;
  return [for (var c = 0; c < 3; c++) (image.pixels[index + c] * 255).round()];
}

void main() {
  group('decode', () {
    test('descuenta los márgenes al normalizar la caja', () {
      final detection = YoloCodec.decode(
        output([(320, 320, 180, 320, 2, 0.8)]),
        letterbox(360, 640),
      ).single;
      expect(detection.category, WasteCategory.vidrio);
      expect(detection.box.left, closeTo(0.25, 1e-6));
      expect(detection.box.right, closeTo(0.75, 1e-6));
      expect(detection.box.top, closeTo(0.25, 1e-6));
    });

    test('descarta puntajes bajos y cajas repetidas', () {
      final detections = YoloCodec.decode(
        output([
          (100, 100, 80, 80, 0, 0.6),
          (102, 101, 80, 80, 0, 0.9),
          (400, 400, 80, 80, 1, 0.5),
          (250, 250, 80, 80, 0, 0.05),
        ]),
        letterbox(640, 640),
      );
      expect(detections.map((d) => d.category), [
        WasteCategory.plastico,
        WasteCategory.papel,
      ]);
      expect(detections.first.confidence, closeTo(0.9, 1e-6));
    });

    test('aplica a cada categoría su confianza mínima', () {
      List<WasteCategory> found(double score) => YoloCodec.decode(
        output([
          for (final label in [0, 1, 2, 3, 4])
            (100.0 + label * 100, 100, 80, 80, label, score),
        ]),
        letterbox(640, 640),
      ).map((d) => d.category).toList();

      expect(found(0.25), isEmpty);
      expect(found(0.32), [WasteCategory.plastico, WasteCategory.papel]);
      expect(found(0.4), isNot(contains(WasteCategory.vidrio)));
      expect(found(0.6), containsAll(WasteCategory.values));
    });

    test('agrupa metal y voluminosos en Otros', () {
      final detections = YoloCodec.decode(
        output([(100, 100, 80, 80, 3, 0.6), (400, 400, 80, 80, 5, 0.6)]),
        letterbox(640, 640),
      );
      expect(detections.map((d) => d.category).toSet(), {WasteCategory.otros});
    });
  });

  group('combine', () {
    Detection found(WasteCategory category, double confidence, double left) =>
        Detection(
          category: category,
          confidence: confidence,
          box: BoundingBox(left, 0.1, left + 0.2, 0.3),
        );

    test('promedia la confianza de los dos modelos', () {
      // Papel exige 0,175 de promedio: 0,30 y 0,10 llegan; 0,30 solo, no.
      final both = YoloCodec.combine([
        [found(WasteCategory.papel, 0.30, 0.1)],
        [found(WasteCategory.papel, 0.10, 0.6)],
      ]);
      expect(both.map((d) => d.category), [WasteCategory.papel]);
      final single = YoloCodec.combine([
        [found(WasteCategory.papel, 0.30, 0.1)],
        [],
      ]);
      expect(single, isEmpty);
    });

    test('muestra una sola caja si ambos ven el mismo residuo', () {
      final detections = YoloCodec.combine([
        [found(WasteCategory.vidrio, 0.7, 0.10)],
        [found(WasteCategory.vidrio, 0.9, 0.11)],
      ]);
      expect(detections.single.confidence, 0.9);
    });

    test('conserva cada categoría aceptada aunque las cajas coincidan', () {
      final detections = YoloCodec.combine([
        [found(WasteCategory.plastico, 0.8, 0.1)],
        [found(WasteCategory.vidrio, 0.8, 0.1)],
      ]);
      expect(detections.map((d) => d.category).toSet(), {
        WasteCategory.plastico,
        WasteCategory.vidrio,
      });
    });

    test('oculta las cajas dudosas de una categoría aceptada', () {
      final detections = YoloCodec.combine([
        [
          found(WasteCategory.papel, 0.9, 0.1),
          found(WasteCategory.papel, 0.30, 0.6),
        ],
        [found(WasteCategory.papel, 0.8, 0.1)],
      ]);
      expect(detections.single.confidence, 0.9);
    });

    test('una categoría aceptada con poca confianza muestra su mejor caja', () {
      final detections = YoloCodec.combine([
        [
          found(WasteCategory.papel, 0.30, 0.1),
          found(WasteCategory.papel, 0.20, 0.6),
        ],
        [found(WasteCategory.papel, 0.25, 0.1)],
      ]);
      expect(detections.single.confidence, 0.30);
    });
  });

  test('un montón de plástico no oculta el papel que asoma detrás', () {
    final boxes = YoloCodec.candidates(
      output([
        for (var i = 0; i < 20; i++)
          (30.0 + i * 30, 100, 20, 20, 0, 0.9 - i * 0.01),
        (320, 400, 80, 80, 1, 0.4),
      ]),
      letterbox(640, 640),
    );
    expect(boxes.map((d) => d.category), contains(WasteCategory.papel));
  });

  test('la caja se normaliza igual en el modelo de más resolución', () {
    final detection = YoloCodec.candidates(
      output([(480, 480, 270, 480, 2, 0.8)]),
      letterbox(540, 960, size: YoloCodec.detailSize),
    ).single;
    expect(detection.box.left, closeTo(0.25, 1e-6));
    expect(detection.box.top, closeTo(0.25, 1e-6));
  });

  test('la foto queda centrada sobre márgenes grises', () {
    final photo = img.Image(width: 100, height: 200)
      ..clear(img.ColorRgb8(255, 0, 0));
    final encoded = YoloCodec.encodePhoto(
      YoloCodec.decodePhoto(img.encodePng(photo)),
    );
    expect(encoded.contentWidth, 320);
    expect(encoded.aspectRatio, 0.5);
    expect(pixel(encoded, 320, 320), [255, 0, 0]);
    expect(pixel(encoded, 10, 320), [114, 114, 114]);
    final detail = YoloCodec.encodePhoto(photo, size: YoloCodec.detailSize);
    expect(detail.contentWidth, 480);
    expect(detail.pixels.length, 960 * 960 * 3);
  });

  test('el cuadro de cámara se endereza según el sensor', () {
    // Cuadro de 4x2: la mitad izquierda es blanca y la derecha, negra.
    final frame = CameraFrame(
      width: 4,
      height: 2,
      y: Uint8List.fromList([255, 255, 0, 0, 255, 255, 0, 0]),
      u: Uint8List.fromList([128, 128]),
      v: Uint8List.fromList([128, 128]),
      yRowStride: 4,
      uvRowStride: 2,
      uvPixelStride: 1,
      rotationDegrees: 90,
    );
    final encoded = YoloCodec.encodeFrame(frame);
    expect(encoded.aspectRatio, 0.5);
    // Al girar 90° en sentido horario, la izquierda pasa a ser la parte alta.
    expect(pixel(encoded, 320, 40), [255, 255, 255]);
    expect(pixel(encoded, 320, 600), [0, 0, 0]);
  });

  test('la compresión limita el tamaño y retira los metadatos', () {
    final photo = img.Image(width: 3000, height: 2000);
    for (final p in photo) {
      p.setRgb((p.x * 7) % 256, (p.y * 5) % 256, (p.x * p.y) % 256);
    }
    photo.exif.gpsIfd.gpsLatitudeRef = 'S';
    final result = PhotoCompressor.compressBytes(
      img.encodeJpg(photo),
      1024,
      400 * 1024,
    );
    final decoded = img.decodeJpg(result)!;
    expect(decoded.width, 1024);
    expect(result.length, lessThanOrEqualTo(400 * 1024));
    expect(decoded.exif.gpsIfd.isEmpty, isTrue);
  });
}
