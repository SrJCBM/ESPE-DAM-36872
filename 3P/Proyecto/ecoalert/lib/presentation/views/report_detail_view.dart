import 'package:flutter_map/flutter_map.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/report.dart';
import '../viewmodels/reports_view_model.dart';
import '../widgets/atoms/map_attribution.dart';
import '../widgets/atoms/report_photo.dart';
import '../widgets/atoms/tags.dart';
import '../widgets/molecules/notices.dart';
import '../widgets/organisms/advance_status_sheet.dart';
import '../widgets/organisms/reports_map.dart';
import '../widgets/organisms/status_timeline.dart';

class ReportDetailView extends StatelessWidget {
  const ReportDetailView({required this.reportId, super.key});

  final String reportId;

  Future<void> _advance(BuildContext context, Report report) async {
    final messenger = ScaffoldMessenger.of(context);
    final next = report.status.next!;
    if (await AdvanceStatusSheet.show(context, report) ?? false) {
      messenger.showSnackBar(
        SnackBar(content: Text('El reporte pasó a «${next.label}».')),
      );
    }
  }

  Future<void> _discard(BuildContext context, Report report) async {
    final model = context.read<ReportsViewModel>();
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Descartar el reporte?'),
        content: const Text('Se borrarán el reporte y su foto del teléfono.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await navigator.maybePop();
    await model.discard(report);
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ReportsViewModel>();
    final report = model.byId(reportId);
    final canAdvance =
        report != null &&
        report.isSynced &&
        report.status.next != null &&
        (model.user?.isAdmin ?? false);
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del reporte')),
      body: report == null
          ? model.isLoading
                ? const Center(child: CircularProgressIndicator())
                : const EmptyState(
                    icon: LucideIcons.searchX,
                    title: 'Reporte no disponible',
                    message: 'Puede que ya no esté entre los más recientes.',
                  )
          : _Content(
              report: report,
              distance: model.distanceTo(report),
              onDiscard: () => _discard(context, report),
            ),
      bottomNavigationBar: canAdvance
          ? SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: FilledButton(
                key: const Key('avanzar'),
                onPressed: () => _advance(context, report),
                child: Text('Pasar a «${report.status.next!.label}»'),
              ),
            )
          : null,
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.report,
    required this.distance,
    required this.onDiscard,
  });

  final Report report;
  final double? distance;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: EdgeInsets.only(
        bottom: 28 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        ReportPhoto(
          report: report,
          width: double.infinity,
          height: 250,
          radius: 0,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusTag(report.status),
                  SoftTag(
                    label: 'Nivel ${report.level.label.toLowerCase()}',
                    color: report.level.tone.text,
                    background: report.level.tone.soft,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(report.placeName, style: text.headlineSmall),
              const SizedBox(height: 2),
              Text(
                [
                  report.sector,
                  if (distance != null)
                    'a ${Formatters.distance(distance!)} de ti',
                ].join(', '),
                style: text.bodyMedium?.copyWith(color: AppColors.muted),
              ),
              if (!report.isSynced) ...[
                const SizedBox(height: 14),
                InlineNotice(
                  kind: report.isRejected
                      ? NoticeKind.error
                      : NoticeKind.warning,
                  message: report.isRejected
                      ? 'El servidor no aceptó este reporte. Descártalo y crea uno nuevo.'
                      : 'Guardado en el teléfono. Se enviará con conexión.',
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: const Key('descartar'),
                    onPressed: onDiscard,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.redDark,
                    ),
                    icon: const Icon(LucideIcons.trash2, size: 18),
                    label: const Text('Descartar reporte'),
                  ),
                ),
              ],
              if (report.description.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(report.description, style: text.bodyLarge),
              ],
              const Divider(height: 40),
              Text('Residuos', style: text.titleMedium),
              const SizedBox(height: 10),
              CategoryTags(report.categories),
              if (report.confidence > 0) ...[
                const SizedBox(height: 8),
                Text(
                  'Confianza media del modelo: '
                  '${Formatters.percent(report.confidence)}',
                  style: text.bodySmall,
                ),
              ],
              const Divider(height: 40),
              Text('Seguimiento', style: text.titleMedium),
              const SizedBox(height: 14),
              StatusTimeline(report),
              const Divider(height: 32),
              Text('Ubicación', style: text.titleMedium),
              const SizedBox(height: 10),
              _MiniMap(report),
              const SizedBox(height: 8),
              Text(report.location.formatted, style: text.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniMap extends StatelessWidget {
  const _MiniMap(this.report);

  final Report report;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: SizedBox(
      height: 170,
      child: FlutterMap(
        options: MapOptions(
          initialCenter: report.location.point,
          initialZoom: 16,
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.none,
          ),
        ),
        children: [
          const OsmTiles(),
          MarkerLayer(
            markers: [
              Marker(
                point: report.location.point,
                width: 40,
                height: 40,
                alignment: Alignment.topCenter,
                child: Icon(
                  Icons.location_on,
                  size: 40,
                  color: report.status.tone.main,
                ),
              ),
            ],
          ),
          const MapAttribution(),
        ],
      ),
    ),
  );
}
