import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/detection.dart';
import 'detection_labels.dart';

/// Dibuja sobre la imagen las cajas que devolvió el modelo.
class DetectionOverlay extends StatelessWidget {
  const DetectionOverlay({
    required this.detections,
    this.crop = EdgeInsets.zero,
    super.key,
  });

  final List<Detection> detections;

  /// Bordes de la imagen que quedan fuera de la pantalla.
  final EdgeInsets crop;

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
        crop,
        Theme.of(context).textTheme.labelSmall!,
      ),
    ),
  );
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter(this.detections, this.crop, this.style);

  final List<Detection> detections;
  final EdgeInsets crop;
  final TextStyle style;

  @override
  void paint(Canvas canvas, Size size) {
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
    }
    final texts = {
      for (final detection in detections)
        detection: TextPainter(
          text: TextSpan(
            text:
                '${detection.category.label} · '
                '${Formatters.percent(detection.confidence)}',
            style: style.copyWith(color: AppColors.ink),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
    };
    final labels = placeLabels(
      detections,
      size,
      measure: (detection) =>
          Size(texts[detection]!.width + 14, texts[detection]!.height + 6),
      visible: crop.deflateRect(Offset.zero & size),
    );
    for (final (:detection, :area) in labels) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(area, const Radius.circular(7)),
        Paint()..color = detection.category.color,
      );
      texts[detection]!.paint(canvas, area.topLeft + const Offset(7, 3));
    }
    for (final text in texts.values) {
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.detections != detections || old.crop != crop;
}
