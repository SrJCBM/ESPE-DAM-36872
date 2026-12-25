import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/report_status.dart';

/// Filtros por estado con el número de reportes de cada uno.
class StatusFilters extends StatelessWidget {
  const StatusFilters({
    required this.selected,
    required this.countOf,
    required this.onSelected,
    super.key,
  });

  final ReportStatus? selected;
  final int Function(ReportStatus? status) countOf;
  final ValueChanged<ReportStatus?> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        for (final status in [null, ...ReportStatus.values])
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: _FilterPill(
              label: '${status?.label ?? 'Todos'} (${countOf(status)})',
              tone:
                  status?.tone ??
                  (
                    main: AppColors.greenDark,
                    text: AppColors.greenDark,
                    soft: AppColors.greenSoft,
                  ),
              isSelected: status == selected,
              onTap: () => onSelected(status),
            ),
          ),
      ],
    ),
  );
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.tone,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final Tone tone;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: isSelected,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? tone.text : tone.soft,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: isSelected ? Colors.white : tone.text),
          ),
        ),
      ),
    ),
  );
}
