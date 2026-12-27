import 'dart:ui';

import 'package:ecoalert/domain/entities/detection.dart';
import 'package:ecoalert/domain/entities/waste_category.dart';
import 'package:ecoalert/presentation/widgets/organisms/detection_labels.dart';
import 'package:flutter_test/flutter_test.dart';

Detection found(
  double left,
  double top, {
  WasteCategory category = WasteCategory.plastico,
  double confidence = 0.8,
  double size = 0.1,
}) => Detection(
  category: category,
  confidence: confidence,
  box: BoundingBox(left, top, left + size, top + size),
);

void main() {
  const canvas = Size(400, 400);
  List<DetectionLabel> place(List<Detection> detections, {Rect? visible}) =>
      placeLabels(
        detections,
        canvas,
        measure: (_) => const Size(110, 24),
        visible: visible,
      );

  bool overlaps(List<DetectionLabel> labels) => [
    for (final (i, a) in labels.indexed)
      for (final b in labels.skip(i + 1)) a.area.overlaps(b.area),
  ].contains(true);

  test('las etiquetas de un montón no se tapan entre sí', () {
    final pile = [
      for (var i = 0; i < 9; i++)
        found(
          0.4 + i % 3 * 0.06,
          0.6 + i ~/ 3 * 0.06,
          confidence: 0.9 - i / 50,
        ),
    ];
    final labels = place(pile);
    expect(labels, isNotEmpty);
    expect(overlaps(labels), isFalse);
    expect(labels.first.detection, pile.first);
  });

  test('cada categoría conserva una etiqueta aunque falte espacio', () {
    final labels = place([
      for (var i = 0; i < 6; i++) found(0.40 + i * 0.02, 0.5),
      found(0.42, 0.5, category: WasteCategory.papel, confidence: 0.4),
      found(0.44, 0.5, category: WasteCategory.vidrio, confidence: 0.4),
    ]);
    expect(labels.map((label) => label.detection.category).toSet(), {
      WasteCategory.plastico,
      WasteCategory.papel,
      WasteCategory.vidrio,
    });
    expect(overlaps(labels), isFalse);
  });

  test('las cajas separadas llevan su etiqueta', () {
    expect(place([found(0.1, 0.3), found(0.6, 0.7)]), hasLength(2));
  });

  test('la etiqueta queda dentro de la parte visible', () {
    const visible = Rect.fromLTRB(100, 0, 300, 400);
    final labels = place([
      found(0.2, 0.5, size: 0.3),
      found(0.0, 0.1),
    ], visible: visible);
    // La segunda caja quedó fuera de la pantalla.
    final area = labels.single.area;
    expect(area.left, greaterThanOrEqualTo(visible.left));
    expect(area.right, lessThanOrEqualTo(visible.right));
  });
}
