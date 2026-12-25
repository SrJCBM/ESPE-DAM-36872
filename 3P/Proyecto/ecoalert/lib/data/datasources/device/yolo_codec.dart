import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../../domain/entities/detection.dart';
import '../../../domain/entities/waste_category.dart';
import '../../../domain/repositories/waste_detector.dart';

/// Imagen ajustada a un cuadrado, con los márgenes grises que espera YOLO.
class LetterboxedImage {
  const LetterboxedImage({
    required this.pixels,
    required this.contentWidth,
    required this.contentHeight,
    required this.aspectRatio,
  });

  /// RGB en punto flotante de 0 a 1, ordenado por filas.
  final Float32List pixels;
  final int contentWidth;
  final int contentHeight;
  final double aspectRatio;
}

/// Prepara la entrada y lee la salida del modelo YOLO11.
abstract final class YoloCodec {
  static const inputSize = 640;
  static const _padding = 114 / 255;

  /// Orden de las clases con el que se entrenó el modelo.
  ///
  /// EcoAlert reúne metal y voluminosos en la categoría «Otros».
  static const classes = [
    WasteCategory.plastico,
    WasteCategory.papel,
    WasteCategory.vidrio,
    WasteCategory.otros,
    WasteCategory.organico,
    WasteCategory.otros,
  ];

  static LetterboxedImage encodePhoto(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw const FormatException('Imagen no compatible');
    final photo = img.bakeOrientation(decoded);
    final (width, height) = _fit(photo.width, photo.height);
    final resized = img.copyResize(
      photo,
      width: width,
      height: height,
      interpolation: img.Interpolation.linear,
    );
    final pixels = _canvas();
    final left = (inputSize - width) ~/ 2, top = (inputSize - height) ~/ 2;
    for (final pixel in resized) {
      final index = ((top + pixel.y) * inputSize + left + pixel.x) * 3;
      pixels[index] = pixel.rNormalized.toDouble();
      pixels[index + 1] = pixel.gNormalized.toDouble();
      pixels[index + 2] = pixel.bNormalized.toDouble();
    }
    return LetterboxedImage(
      pixels: pixels,
      contentWidth: width,
      contentHeight: height,
      aspectRatio: photo.width / photo.height,
    );
  }

  /// Convierte un cuadro YUV a RGB, lo endereza y lo ajusta al cuadrado.
  static LetterboxedImage encodeFrame(CameraFrame frame) {
    final turned = frame.rotationDegrees % 180 != 0;
    final uprightWidth = turned ? frame.height : frame.width;
    final uprightHeight = turned ? frame.width : frame.height;
    final (width, height) = _fit(uprightWidth, uprightHeight);
    final pixels = _canvas();
    final left = (inputSize - width) ~/ 2, top = (inputSize - height) ~/ 2;
    for (var row = 0; row < height; row++) {
      final v = row * uprightHeight ~/ height;
      var index = ((top + row) * inputSize + left) * 3;
      for (var column = 0; column < width; column++) {
        final u = column * uprightWidth ~/ width;
        final (x, y) = switch (frame.rotationDegrees) {
          90 => (v, frame.height - 1 - u),
          180 => (frame.width - 1 - u, frame.height - 1 - v),
          270 => (frame.width - 1 - v, u),
          _ => (u, v),
        };
        final luma = frame.y[y * frame.yRowStride + x];
        final chroma =
            (y >> 1) * frame.uvRowStride + (x >> 1) * frame.uvPixelStride;
        final cb = frame.u[chroma] - 128, cr = frame.v[chroma] - 128;
        pixels[index++] = _unit(luma + 1.402 * cr);
        pixels[index++] = _unit(luma - 0.344136 * cb - 0.714136 * cr);
        pixels[index++] = _unit(luma + 1.772 * cb);
      }
    }
    return LetterboxedImage(
      pixels: pixels,
      contentWidth: width,
      contentHeight: height,
      aspectRatio: uprightWidth / uprightHeight,
    );
  }

  /// Lee la salida `[1, 4 + clases, candidatos]` y descarta cajas repetidas.
  static List<Detection> decode(
    Float32List output,
    LetterboxedImage image, {
    double threshold = 0.35,
    double overlap = 0.5,
    int maxDetections = 12,
  }) {
    final candidates = output.length ~/ (4 + classes.length);
    final left = (inputSize - image.contentWidth) / 2;
    final top = (inputSize - image.contentHeight) / 2;
    double x(double value) =>
        ((value - left) / image.contentWidth).clamp(0.0, 1.0);
    double y(double value) =>
        ((value - top) / image.contentHeight).clamp(0.0, 1.0);

    final found = <Detection>[];
    for (var i = 0; i < candidates; i++) {
      var best = 0;
      var score = 0.0;
      for (var c = 0; c < classes.length; c++) {
        final value = output[(4 + c) * candidates + i];
        if (value > score) {
          score = value;
          best = c;
        }
      }
      if (score < threshold) continue;
      final centerX = output[i], centerY = output[candidates + i];
      final halfWidth = output[2 * candidates + i] / 2;
      final halfHeight = output[3 * candidates + i] / 2;
      final box = BoundingBox(
        x(centerX - halfWidth),
        y(centerY - halfHeight),
        x(centerX + halfWidth),
        y(centerY + halfHeight),
      );
      if (box.area == 0) continue;
      found.add(
        Detection(
          category: classes[best],
          confidence: math.min(score, 1),
          box: box,
        ),
      );
    }
    found.sort((a, b) => b.confidence.compareTo(a.confidence));

    final kept = <Detection>[];
    for (final detection in found) {
      if (kept.length == maxDetections) break;
      final repeated = kept.any(
        (other) => other.box.intersectionOverUnion(detection.box) > overlap,
      );
      if (!repeated) kept.add(detection);
    }
    return kept;
  }

  static (int, int) _fit(int width, int height) {
    final scale = math.min(inputSize / width, inputSize / height);
    return (
      (width * scale).round().clamp(1, inputSize),
      (height * scale).round().clamp(1, inputSize),
    );
  }

  static Float32List _canvas() =>
      Float32List(inputSize * inputSize * 3)
        ..fillRange(0, inputSize * inputSize * 3, _padding);

  static double _unit(double value) => value.clamp(0, 255) / 255;
}
