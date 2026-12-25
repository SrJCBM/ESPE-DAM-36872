import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/detection.dart';

/// Dibuja sobre la imagen las cajas que devolvió el modelo.
class DetectionOverlay extends StatelessWidget {
  const DetectionOverlay({required this.detections, super.key});

  final List<Detection> detections;

  @override
  Widget build(BuildContext context) => Semantics(
    label: detections.isEmpty
        ? 'Sin residuos detectados'
        : detections
              .map((d) => '${d.category.label} ${(d.confidence * 100).round()}')
              .join(', '),
    child: CustomPaint(
      size: Size.infinite,
      painter: _OverlayPainter(
        detections,
        Theme.of(context).textTheme.labelSmall!,
      ),
    ),
  );
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter(this.detections, this.style);

  final List<Detection> detections;
  final TextStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final placed = <Rect>[];
    for (final detection in detections.reversed) {
      final color = detection.category.color;
      final box = detection.box;
      final area = RRect.fromLTRBR(
        box.left * size.width,
        box.top * size.height,
        box.right * size.width,
        box.bottom * size.height,
        const Radius.circular(8),
      );
      canvas
        ..drawRRect(area, Paint()..color = color.withValues(alpha: 0.16))
        ..drawRRect(
          area,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..color = color,
        );
      final label = TextPainter(
        text: TextSpan(
          text:
              '${detection.category.label} · '
              '${Formatters.percent(detection.confidence)}',
          style: style.copyWith(color: AppColors.ink),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final width = label.width + 14, height = label.height + 6;
      final left = area.left.clamp(0.0, (size.width - width).clamp(0.0, 1e6));
      // Encima, debajo o dentro de la caja, alineada a su izquierda o a su
      // derecha: la primera posición que no tape otra caja ni otra etiqueta.
      final right = (area.right - width).clamp(0.0, size.width);
      final options = [
        for (final top in [
          area.top - height - 4,
          area.bottom + 4,
          area.top + 4,
        ])
          for (final x in [left, right]) Rect.fromLTWH(x, top, width, height),
      ].where((rect) => rect.top >= 0 && rect.bottom <= size.height);
      final others = [
        ...placed,
        for (final other in detections)
          if (other != detection)
            Rect.fromLTRB(
              other.box.left * size.width,
              other.box.top * size.height,
              other.box.right * size.width,
              other.box.bottom * size.height,
            ),
      ];
      final place = options.firstWhere(
        (rect) => !others.any(rect.overlaps),
        orElse: () => options.isEmpty
            ? Rect.fromLTWH(left, area.top, width, height)
            : options.first,
      );
      placed.add(place);
      canvas.drawRRect(
        RRect.fromRectAndRadius(place, const Radius.circular(7)),
        Paint()..color = color,
      );
      label
        ..paint(canvas, place.topLeft + const Offset(7, 3))
        ..dispose();
    }
  }

  @override
  bool shouldRepaint(_OverlayPainter old) => old.detections != detections;
}
