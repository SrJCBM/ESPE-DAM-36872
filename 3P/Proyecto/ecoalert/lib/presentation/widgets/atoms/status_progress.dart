import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/report_status.dart';

/// Tres tramos que se llenan conforme avanza el reporte.
class StatusProgress extends StatelessWidget {
  const StatusProgress(this.status, {super.key});

  final ReportStatus status;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final step in ReportStatus.values) ...[
        if (step.index > 0) const SizedBox(width: 5),
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 5,
            decoration: BoxDecoration(
              color: step.index <= status.index
                  ? status.tone.main
                  : AppColors.line,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ],
    ],
  );
}
