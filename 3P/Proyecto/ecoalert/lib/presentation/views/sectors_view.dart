import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/report_status.dart';
import '../../domain/entities/sector_stats.dart';
import '../../domain/entities/waste_category.dart';
import '../viewmodels/reports_view_model.dart';
import '../widgets/molecules/notices.dart';

/// Estadísticas de contaminación por sector.
class SectorsView extends StatelessWidget {
  const SectorsView({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ReportsViewModel>();
    final sectors = model.sectors;
    return Scaffold(
      appBar: AppBar(title: const Text('Sectores')),
      body: sectors.isEmpty
          ? model.isLoading
                ? const Center(child: CircularProgressIndicator())
                : const EmptyState(
                    icon: LucideIcons.chartColumn,
                    title: 'Sin estadísticas todavía',
                    message: 'Aparecerán cuando la comunidad envíe sus primeros reportes.',
                  )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                _WasteTypes(sectors),
                const SizedBox(height: 22),
                Text(
                  'Reportes por sector',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const _Legend(),
                const SizedBox(height: 12),
                for (final sector in sectors) ...[
                  _SectorCard(sector),
                  const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }
}

class _WasteTypes extends StatelessWidget {
  const _WasteTypes(this.sectors);

  final List<SectorStats> sectors;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final totals = {
      for (final category in WasteCategory.values)
        category: sectors.fold(
          0,
          (sum, sector) => sum + (sector.byCategory[category] ?? 0),
        ),
    };
    final maximum = totals.values.reduce((a, b) => a > b ? a : b);
    final ordered = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Residuos más reportados', style: text.titleMedium),
            const SizedBox(height: 14),
            for (final entry in ordered)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: MergeSemantics(
                  child: Row(
                    children: [
                      SizedBox(
                        width: 82,
                        child: Text(entry.key.label, style: text.labelMedium),
                      ),
                      Expanded(
                        child: _Bar(
                          parts: [(entry.value, entry.key.color)],
                          maximum: maximum,
                        ),
                      ),
                      SizedBox(
                        width: 34,
                        child: Text(
                          '${entry.value}',
                          textAlign: TextAlign.end,
                          style: text.labelLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 16,
    runSpacing: 6,
    children: [
      for (final status in ReportStatus.values)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: status.tone.main,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 6),
            Text(status.label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
    ],
  );
}

class _SectorCard extends StatelessWidget {
  const _SectorCard(this.sector);

  final SectorStats sector;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(sector.sector, style: text.titleSmall)),
                Text(
                  Formatters.count(sector.total, 'reporte', 'reportes'),
                  style: text.labelMedium,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Semantics(
              label:
                  '${sector.pending} pendientes, ${sector.inProgress} en '
                  'atención, ${sector.resolved} resueltos',
              child: _Bar(
                parts: [
                  (sector.pending, ReportStatus.pendiente.tone.main),
                  (sector.inProgress, ReportStatus.enAtencion.tone.main),
                  (sector.resolved, ReportStatus.resuelto.tone.main),
                ],
                // Cada barra reparte el total de su sector por estado.
                maximum: sector.total,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              [
                '${Formatters.percent(sector.resolvedRatio)} resuelto',
                if (sector.critical > 0)
                  Formatters.count(
                    sector.critical,
                    'caso crítico activo',
                    'casos críticos activos',
                  ),
              ].join(' · '),
              style: text.bodySmall?.copyWith(
                color: sector.critical > 0
                    ? AppColors.redDark
                    : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Barra horizontal por tramos, proporcional a [maximum].
class _Bar extends StatelessWidget {
  const _Bar({required this.parts, required this.maximum});

  final List<(int, Color)> parts;
  final int maximum;

  @override
  Widget build(BuildContext context) {
    final total = parts.fold(0, (sum, part) => sum + part.$1);
    final visible = parts.where((part) => part.$1 > 0).toList();
    return Container(
      height: 10,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.fill,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          for (final (index, (value, color)) in visible.indexed) ...[
            if (index > 0) const SizedBox(width: 2),
            Expanded(
              flex: value,
              child: ColoredBox(color: color, child: const SizedBox.expand()),
            ),
          ],
          if (maximum > total) Spacer(flex: maximum - total),
        ],
      ),
    );
  }
}
