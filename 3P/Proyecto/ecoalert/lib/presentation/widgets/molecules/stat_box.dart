import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// Cifra destacada con su etiqueta.
class StatBox extends StatelessWidget {
  const StatBox({
    required this.value,
    required this.label,
    required this.tone,
    super.key,
  });

  final int value;
  final String label;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Semantics(
        label: '$value $label',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: tone.soft.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: text.titleMedium?.copyWith(color: tone.text),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelSmall?.copyWith(color: AppColors.inkSoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
