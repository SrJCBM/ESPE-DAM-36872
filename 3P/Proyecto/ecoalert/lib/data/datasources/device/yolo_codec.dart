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
    this.size = YoloCodec.inputSize,
  });

  /// RGB en punto flotante de 0 a 1, ordenado por filas.
  final Float32List pixels;
  final int contentWidth;
  final int contentHeight;
  final double aspectRatio;

  /// Lado del cuadrado, en píxeles.
  final int size;
}

/// Prepara la entrada y lee la salida del modelo YOLO11.
abstract final class YoloCodec {
  /// Entrada del modelo de la vista en vivo, que también analiza las fotos.
  static const inputSize = 640;

  /// Entrada del segundo modelo, que solo analiza las fotos.
  static const detailSize = 960;

  static const _maxDetections = 12;

  /// Cajas que se conservan de cada modelo antes de promediar.
  ///
  /// En un montón, las más seguras suelen ser todas de plástico; con un tope
  /// bajo se perderían las demás categorías.
  static const _maxCandidates = 60;
  static const _overlap = 0.5;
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

  /// Confianza mínima de cada categoría en la vista en vivo.
  ///
  /// Se eligieron con las fotos de validación del modelo, no con las del
  /// examen. Hay que volver a calcularlas si cambia el modelo. Plástico y papel
  /// piden 0,30 para reducir los avisos en calles sin basura.
  static const thresholds = {
    WasteCategory.plastico: 0.30,
    WasteCategory.papel: 0.30,
    WasteCategory.vidrio: 0.475,
    WasteCategory.otros: 0.35,
    WasteCategory.organico: 0.325,
  };

  /// Promedio mínimo entre los dos modelos que analizan una foto.
  static const photoThresholds = {
    WasteCategory.plastico: 0.10,
    WasteCategory.papel: 0.175,
    WasteCategory.vidrio: 0.275,
    WasteCategory.otros: 0.425,
    WasteCategory.organico: 0.25,
  };

  /// Por debajo de este puntaje una caja no cuenta para el promedio.
  static const _minimumScore = 0.05;

  /// Confianza desde la que se muestran las demás cajas de una categoría.
  static const _visibleScore = 0.35;

  static img.Image decodePhoto(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw const FormatException('Imagen no compatible');
    return img.bakeOrientation(decoded);
  }

  static LetterboxedImage encodePhoto(img.Image photo, {int size = inputSize}) {
    final (width, height) = _fit(photo.width, photo.height, size);
    final resized = img.copyResize(
      photo,
      width: width,
      height: height,
      interpolation: img.Interpolation.linear,
    );
    final pixels = _canvas(size);
    final left = (size - width) ~/ 2, top = (size - height) ~/ 2;
    for (final pixel in resized) {
      final index = ((top + pixel.y) * size + left + pixel.x) * 3;
      pixels[index] = pixel.rNormalized.toDouble();
      pixels[index + 1] = pixel.gNormalized.toDouble();
      pixels[index + 2] = pixel.bNormalized.toDouble();
    }
    return LetterboxedImage(
      pixels: pixels,
      contentWidth: width,
      contentHeight: height,
      aspectRatio: photo.width / photo.height,
      size: size,
    );
  }

  /// Convierte un cuadro YUV a RGB, lo endereza y lo ajusta al cuadrado.
  static LetterboxedImage encodeFrame(CameraFrame frame) {
    final turned = frame.rotationDegrees % 180 != 0;
    final uprightWidth = turned ? frame.height : frame.width;
    final uprightHeight = turned ? frame.width : frame.height;
    final (width, height) = _fit(uprightWidth, uprightHeight, inputSize);
    final pixels = _canvas(inputSize);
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

  /// Residuos de un cuadro de la cámara, según el modelo de la vista en vivo.
  static List<Detection> decode(Float32List output, LetterboxedImage image) =>
      _read(output, image, (category) => thresholds[category]!);

  /// Cajas de un modelo, incluidas las dudosas, para promediarlas después.
  static List<Detection> candidates(
    Float32List output,
    LetterboxedImage image,
  ) => _read(output, image, (_) => _minimumScore, limit: _maxCandidates);

  /// Reúne lo que cada modelo encontró en la misma foto.
  ///
  /// Acepta una categoría si el promedio de la mejor confianza de cada modelo
  /// llega al mínimo. De cada una conserva la mejor caja y las que no son
  /// dudosas.
  static List<Detection> combine(List<List<Detection>> models) {
    final kept = <Detection>[];
    for (final MapEntry(key: category, value: minimum)
        in photoThresholds.entries) {
      final found = [
        for (final model in models)
          [...model.where((detection) => detection.category == category)]
            ..sort(_byConfidence),
      ];
      final average =
          found.fold(0.0, (sum, boxes) {
            return sum + (boxes.isEmpty ? 0 : boxes.first.confidence);
          }) /
          models.length;
      if (average < minimum) continue;
      final boxes = found.expand((boxes) => boxes).toList()
        ..sort(_byConfidence);
      kept.addAll(
        _withoutRepeated([
          boxes.first,
          ...boxes.skip(1).where((box) => box.confidence >= _visibleScore),
        ]),
      );
    }
    return kept..sort(_byConfidence);
  }

  /// Lee la salida `[1, 4 + clases, cajas]` y descarta las repetidas.
  static List<Detection> _read(
    Float32List output,
    LetterboxedImage image,
    double Function(WasteCategory category) minimumFor, {
    int limit = _maxDetections,
  }) {
    final candidates = output.length ~/ (4 + classes.length);
    final left = (image.size - image.contentWidth) / 2;
    final top = (image.size - image.contentHeight) / 2;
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
      if (score < minimumFor(classes[best])) continue;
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
    return _withoutRepeated(found..sort(_byConfidence), limit: limit);
  }

  /// Quita las cajas que se superponen con otra de mayor confianza.
  static List<Detection> _withoutRepeated(
    List<Detection> sorted, {
    int limit = _maxDetections,
  }) {
    final kept = <Detection>[];
    for (final detection in sorted) {
      if (kept.length == limit) break;
      final repeated = kept.any(
        (other) => other.box.intersectionOverUnion(detection.box) > _overlap,
      );
      if (!repeated) kept.add(detection);
    }
    return kept;
  }

  static int _byConfidence(Detection a, Detection b) =>
      b.confidence.compareTo(a.confidence);

  static (int, int) _fit(int width, int height, int size) {
    final scale = math.min(size / width, size / height);
    return (
      (width * scale).round().clamp(1, size),
      (height * scale).round().clamp(1, size),
    );
  }

  static Float32List _canvas(int size) =>
      Float32List(size * size * 3)..fillRange(0, size * size * 3, _padding);

  static double _unit(double value) => value.clamp(0, 255) / 255;
}
