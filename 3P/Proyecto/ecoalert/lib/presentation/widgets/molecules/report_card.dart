import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/report.dart';
import '../atoms/report_photo.dart';
import '../atoms/status_progress.dart';
import '../atoms/tags.dart';

/// Resumen de un reporte con su avance.
class ReportCard extends StatelessWidget {
  const ReportCard({
    required this.report,
    required this.onTap,
    this.distance,
    this.showProgress = true,
    super.key,
  });

  final Report report;
  final VoidCallback onTap;
  final double? distance;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final details = [
      Formatters.relative(report.updatedAt),
      if (distance != null) 'A ${Formatters.distance(distance!)}',
      'Nivel ${report.level.label.toLowerCase()}',
    ].join(' · ');
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ReportPhoto(report: report, width: 64, height: 64),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                report.placeName,
                                style: text.titleSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (report.isSynced)
                              StatusTag(report.status)
                            else
                              SoftTag(
                                label: report.isRejected
                                    ? 'No enviado'
                                    : 'Por enviar',
                                icon: report.isRejected
                                    ? LucideIcons.cloudAlert
                                    : LucideIcons.cloudUpload,
                                color: report.isRejected
                                    ? AppColors.redDark
                                    : AppColors.inkSoft,
                                background: report.isRejected
                                    ? AppColors.redSoft
                                    : AppColors.fill,
                              ),
                          ],
                        ),
                        Text(
                          report.sector,
                          style: text.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        // Ocupa todo el ancho para no partir el nivel.
                        Text(details, style: text.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
              if (showProgress) ...[
                const SizedBox(height: 12),
                StatusProgress(report.status),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
