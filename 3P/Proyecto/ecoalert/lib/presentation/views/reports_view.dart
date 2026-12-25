import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../domain/entities/report.dart';
import '../../domain/entities/report_status.dart';
import '../navigation/routes.dart';
import '../viewmodels/reports_view_model.dart';
import '../widgets/molecules/notices.dart';
import '../widgets/molecules/report_card.dart';
import '../widgets/molecules/status_filters.dart';

/// Seguimiento de los reportes propios y, para administradores, la gestión.
class ReportsView extends StatefulWidget {
  const ReportsView({super.key});

  @override
  State<ReportsView> createState() => _ReportsViewState();
}

class _ReportsViewState extends State<ReportsView> {
  bool _showAll = true;
  ReportStatus? _status;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ReportsViewModel>();
    final isAdmin = model.user?.isAdmin ?? false;
    final showAll = isAdmin && _showAll;
    final source = showAll ? model.reports : model.mine;
    final visible = [
      for (final report in source)
        if (_status == null || report.status == _status) report,
    ];
    final waiting = model.mine
        .where((report) => !report.isSynced && !report.isRejected)
        .length;
    return Scaffold(
      appBar: AppBar(
        title: Text(showAll ? 'Gestión de reportes' : 'Mis reportes'),
      ),
      body: Column(
        children: [
          if (isAdmin)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: true, label: Text('Todos')),
                    ButtonSegment(value: false, label: Text('Míos')),
                  ],
                  selected: {showAll},
                  onSelectionChanged: (value) =>
                      setState(() => _showAll = value.single),
                ),
              ),
            ),
          const SizedBox(height: 8),
          StatusFilters(
            selected: _status,
            countOf: (status) => status == null
                ? source.length
                : source.where((report) => report.status == status).length,
            onSelected: (status) => setState(() => _status = status),
          ),
          if (waiting > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: InlineNotice(
                kind: NoticeKind.warning,
                message:
                    '${Formatters.count(waiting, 'reporte espera', 'reportes esperan')}'
                    ' conexión para enviarse.',
                actionLabel: 'Enviar',
                onAction: model.isOnline ? model.sync : null,
              ),
            ),
          Expanded(child: _content(context, model, source.isEmpty, visible)),
        ],
      ),
    );
  }

  Widget _content(
    BuildContext context,
    ReportsViewModel model,
    bool isEmpty,
    List<Report> visible,
  ) {
    if (model.error != null && isEmpty) {
      return EmptyState(
        icon: LucideIcons.cloudOff,
        title: 'No se pudieron cargar los reportes',
        message: model.error!,
        actionLabel: 'Reintentar',
        onAction: model.retry,
      );
    }
    if (model.isLoading && isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (isEmpty) {
      return EmptyState(
        icon: LucideIcons.clipboardList,
        title: 'Aún no hay reportes',
        message: 'Fotografía un lugar con basura y sigue aquí su atención.',
        actionLabel: 'Crear un reporte',
        onAction: () => context.push(Routes.capture),
      );
    }
    if (visible.isEmpty) {
      return EmptyState(
        icon: LucideIcons.listFilter,
        title: 'Nada en «${_status!.label}»',
        message: 'Prueba con otro estado.',
        actionLabel: 'Ver todos',
        onAction: () => setState(() => _status = null),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: visible.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => ReportCard(
        report: visible[index],
        distance: model.distanceTo(visible[index]),
        onTap: () => context.push(Routes.report(visible[index].id)),
      ),
    );
  }
}
