import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/report_status.dart';
import '../../../domain/entities/waste_category.dart';

/// Etiqueta redondeada con fondo suave.
class SoftTag extends StatelessWidget {
  const SoftTag({
    required this.label,
    this.color = AppColors.greenDark,
    this.background = AppColors.greenSoft,
    this.icon,
    this.dot,
    super.key,
  });

  final String label;
  final Color color;
  final Color background;
  final IconData? icon;
  final Color? dot;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dot != null) ...[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
        ],
        if (icon != null) ...[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: color),
          ),
        ),
      ],
    ),
  );
}

class StatusTag extends StatelessWidget {
  const StatusTag(this.status, {super.key});

  final ReportStatus status;

  @override
  Widget build(BuildContext context) => SoftTag(
    label: status.label,
    color: status.tone.text,
    background: status.tone.soft,
    dot: status.tone.main,
  );
}

class CategoryTags extends StatelessWidget {
  const CategoryTags(this.categories, {super.key});

  final Iterable<WasteCategory> categories;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final category in categories) SoftTag(label: category.label),
    ],
  );
}
