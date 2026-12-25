import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/report.dart';
import '../../../domain/entities/report_status.dart';

/// Historial del reporte y los pasos que faltan.
class StatusTimeline extends StatelessWidget {
  const StatusTimeline(this.report, {super.key});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    StatusChange? changeOf(ReportStatus status) {
      for (final change in report.history) {
        if (change.status == status) return change;
      }
      return null;
    }

    return Column(
      children: [
        for (final status in ReportStatus.values)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  children: [
                    _Marker(status: status, isDone: changeOf(status) != null),
                    if (status != ReportStatus.values.last)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 3),
                          color: status.index < report.status.index
                              ? status.tone.main
                              : AppColors.line,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18, top: 2),
                    child: _Step(status, changeOf(status), text),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.status, this.change, this.text);

  final ReportStatus status;
  final StatusChange? change;
  final TextTheme text;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        status.label,
        style: text.titleSmall?.copyWith(
          color: change == null ? AppColors.muted : AppColors.ink,
        ),
      ),
      Text(
        change == null ? 'Por completar' : Formatters.dateTime(change!.at),
        style: text.bodySmall,
      ),
      if (change != null && change!.note.isNotEmpty) ...[
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.fill,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(change!.note, style: text.bodyMedium),
        ),
      ],
    ],
  );
}

class _Marker extends StatelessWidget {
  const _Marker({required this.status, required this.isDone});

  final ReportStatus status;
  final bool isDone;

  @override
  Widget build(BuildContext context) => Container(
    width: 26,
    height: 26,
    decoration: BoxDecoration(
      color: isDone ? status.tone.main : AppColors.surface,
      shape: BoxShape.circle,
      border: Border.all(
        color: isDone ? status.tone.main : AppColors.line,
        width: 2,
      ),
    ),
    child: isDone
        ? const Icon(LucideIcons.check, size: 14, color: Colors.white)
        : null,
  );
}
