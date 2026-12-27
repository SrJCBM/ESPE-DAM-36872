import 'dart:ui';

import '../../../domain/entities/detection.dart';
import '../../../domain/entities/waste_category.dart';

/// Etiqueta de una caja, con el lugar donde se dibuja.
typedef DetectionLabel = ({Detection detection, Rect area});

/// Reparte las etiquetas para que ninguna tape a otra.
///
/// Primero ubica la mejor caja de cada categoría y luego las demás, de mayor a
/// menor confianza. Una caja sin espacio se queda sin etiqueta; su color ya
/// indica la categoría, que siempre conserva al menos una.
///
/// [visible] es la parte del lienzo que se ve, si la imagen está recortada.
List<DetectionLabel> placeLabels(
  List<Detection> detections,
  Size size, {
  required Size Function(Detection detection) measure,
  Rect? visible,
}) {
  final bounds = visible ?? Offset.zero & size;
  Rect boxOf(Detection detection) => Rect.fromLTRB(
    detection.box.left * size.width,
    detection.box.top * size.height,
    detection.box.right * size.width,
    detection.box.bottom * size.height,
  );

  final sorted = [
    for (final detection in detections)
      if (boxOf(detection).overlaps(bounds)) detection,
  ]..sort((a, b) => b.confidence.compareTo(a.confidence));
  final best = <WasteCategory, Detection>{};
  for (final detection in sorted) {
    best.putIfAbsent(detection.category, () => detection);
  }

  final placed = <DetectionLabel>[];
  bool isFree(Rect area) =>
      bounds.top <= area.top &&
      area.bottom <= bounds.bottom &&
      !placed.any((label) => label.area.overlaps(area));

  for (final detection in {...best.values, ...sorted}) {
    final box = boxOf(detection);
    final Size(:width, :height) = measure(detection);
    double fit(double left) =>
        left.clamp(bounds.left, (bounds.right - width).clamp(bounds.left, 1e6));
    // Encima, debajo o dentro de la caja, alineada a su izquierda o derecha.
    final options = [
      for (final top in [
        box.top - height - 4,
        box.bottom + 4,
        if (box.height > height * 2) box.top + 4,
      ])
        for (final left in [fit(box.left), fit(box.right - width)])
          Rect.fromLTWH(left, top, width, height),
    ];
    final others = [
      for (final other in sorted)
        if (other != detection) boxOf(other),
    ];
    var area = options
        .where((area) => isFree(area) && !others.any(area.overlaps))
        .firstOrNull;
    if (area == null && best[detection.category] == detection) {
      // Tapa otra caja antes que dejar la categoría sin nombre.
      area = [
        ...options,
        for (var top = bounds.top; top + height <= bounds.bottom; top += height)
          Rect.fromLTWH(fit(box.left), top, width, height),
      ].where(isFree).firstOrNull;
    }
    if (area != null) placed.add((detection: detection, area: area));
  }
  return placed;
}
