import 'dart:math' as math;

import 'waste_category.dart';

/// Caja en coordenadas normalizadas (0 a 1) respecto de la imagen.
class BoundingBox {
  const BoundingBox(this.left, this.top, this.right, this.bottom);

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;
  double get area => width <= 0 || height <= 0 ? 0 : width * height;

  double intersectionOverUnion(BoundingBox other) {
    final overlap = BoundingBox(
      left > other.left ? left : other.left,
      top > other.top ? top : other.top,
      right < other.right ? right : other.right,
      bottom < other.bottom ? bottom : other.bottom,
    ).area;
    final union = area + other.area - overlap;
    return union <= 0 ? 0 : overlap / union;
  }
}

/// Residuo localizado por el modelo de visión.
class Detection {
  const Detection({
    required this.category,
    required this.confidence,
    required this.box,
  });

  final WasteCategory category;
  final double confidence;
  final BoundingBox box;
}

/// Resultado de una inferencia sobre una imagen.
class DetectionResult {
  const DetectionResult({
    required this.detections,
    required this.aspectRatio,
    this.elapsed = Duration.zero,
  });

  static const empty = DetectionResult(detections: [], aspectRatio: 1);

  final List<Detection> detections;

  /// Ancho sobre alto de la imagen analizada.
  final double aspectRatio;
  final Duration elapsed;

  Set<WasteCategory> get categories => {
    for (final detection in detections) detection.category,
  };

  /// Parte de la imagen que ocupa la zona con residuos, de 0 a 1.
  ///
  /// Un montón cuenta entero, aunque cada caja sea pequeña.
  double get coverage {
    if (detections.isEmpty) return 0;
    final boxes = detections.map((detection) => detection.box);
    return BoundingBox(
      boxes.map((box) => box.left).reduce(math.min),
      boxes.map((box) => box.top).reduce(math.min),
      boxes.map((box) => box.right).reduce(math.max),
      boxes.map((box) => box.bottom).reduce(math.max),
    ).area;
  }

  double get averageConfidence => detections.isEmpty
      ? 0
      : detections.fold(0.0, (sum, item) => sum + item.confidence) /
            detections.length;
}
