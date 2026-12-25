import 'dart:typed_data';

import 'package:ecoalert/data/datasources/device/photo_compressor.dart';
import 'package:ecoalert/data/datasources/device/yolo_codec.dart';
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

LetterboxedImage letterbox(int width, int height) => LetterboxedImage(
  pixels: Float32List(0),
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
          (250, 250, 80, 80, 0, 0.2),
        ]),
        letterbox(640, 640),
      );
      expect(detections.map((d) => d.category), [
        WasteCategory.plastico,
        WasteCategory.papel,
      ]);
      expect(detections.first.confidence, closeTo(0.9, 1e-6));
    });

    test('agrupa metal y voluminosos en Otros', () {
      final detections = YoloCodec.decode(
        output([(100, 100, 80, 80, 3, 0.6), (400, 400, 80, 80, 5, 0.6)]),
        letterbox(640, 640),
      );
      expect(detections.map((d) => d.category).toSet(), {WasteCategory.otros});
    });
  });

  test('la foto queda centrada sobre márgenes grises', () {
    final photo = img.Image(width: 100, height: 200)
      ..clear(img.ColorRgb8(255, 0, 0));
    final encoded = YoloCodec.encodePhoto(img.encodePng(photo));
    expect(encoded.contentWidth, 320);
    expect(encoded.aspectRatio, 0.5);
    expect(pixel(encoded, 320, 320), [255, 0, 0]);
    expect(pixel(encoded, 10, 320), [114, 114, 114]);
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
