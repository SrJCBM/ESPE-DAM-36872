import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/failure.dart';
import '../../domain/entities/report.dart';
import '../navigation/routes.dart';
import '../viewmodels/notifications_view_model.dart';
import '../viewmodels/reports_view_model.dart';
import '../widgets/atoms/app_logo.dart';
import '../widgets/atoms/tags.dart';
import '../widgets/molecules/notices.dart';
import '../widgets/molecules/stat_box.dart';
import '../widgets/molecules/status_filters.dart';
import '../widgets/organisms/reports_map.dart';

class MapView extends StatefulWidget {
  const MapView({super.key});

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  final _map = MapController();
  final _search = TextEditingController();
  late final ReportsViewModel _reports = context.read<ReportsViewModel>();
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _reports.addListener(_showReports);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _showReports();
      _locate(silent: true);
    });
  }

  /// Encuadra los reportes una vez, mientras el GPS responde.
  void _showReports() {
    if (_reports.reports.isEmpty) return;
    _reports.removeListener(_showReports);
    if (_reports.location != null) return;
    final critical = _reports.criticalPoints.firstOrNull;
    final target = critical?.center ?? _reports.reports.first.location;
    _map.move(target.point, 15);
  }

  @override
  void dispose() {
    _reports.removeListener(_showReports);
    _map.dispose();
    _search.dispose();
    super.dispose();
  }

  void _message(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _locate({bool silent = false}) async {
    final reports = context.read<ReportsViewModel>();
    try {
      await reports.locate();
      if (!mounted || reports.location == null) return;
      _map.move(reports.location!.point, 15.5);
    } on Failure catch (failure) {
      if (mounted && !silent) _message(failure.message);
    }
  }

  /// Busca primero entre los reportes y luego en OpenStreetMap.
  Future<void> _submitSearch(String query) async {
    if (query.trim().isEmpty) return;
    final reports = context.read<ReportsViewModel>();
    final found = reports.nearest;
    if (found.isNotEmpty) {
      _select(found.first);
      return;
    }
    try {
      final place = await reports.searchPlace(query.trim());
      if (!mounted) return;
      if (place == null) {
        _message('No se encontró «${query.trim()}».');
        return;
      }
      _clearSearch();
      _map.move(place.location.point, 15.5);
    } on Failure catch (failure) {
      if (mounted) _message(failure.message);
    }
  }

  void _clearSearch() {
    _search.clear();
    context.read<ReportsViewModel>().setQuery('');
  }

  void _select(Report report) {
    setState(() => _selectedId = report.id);
    _map.move(report.location.point, _map.camera.zoom.clamp(15.5, 19));
  }

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportsViewModel>();
    final visible = reports.nearest;
    Report? selected;
    for (final report in visible) {
      if (report.id == _selectedId) selected = report;
    }
    return ColoredBox(
      color: AppColors.surface,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const _Header(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _search,
                onChanged: reports.setQuery,
                onSubmitted: _submitSearch,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Buscar sector o punto crítico',
                  fillColor: AppColors.fill,
                  isDense: true,
                  prefixIcon: const Icon(
                    LucideIcons.search,
                    size: 19,
                    color: AppColors.muted,
                  ),
                  suffixIcon: reports.query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Borrar búsqueda',
                          onPressed: _clearSearch,
                          icon: const Icon(LucideIcons.x, size: 18),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            StatusFilters(
              selected: reports.status,
              countOf: reports.countOf,
              onSelected: reports.setStatus,
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ReportsMap(
                      controller: _map,
                      reports: visible,
                      criticalPoints: reports.criticalPoints,
                      selectedId: selected?.id,
                      userLocation: reports.location,
                      onReportTap: (report) =>
                          setState(() => _selectedId = report.id),
                      onBackgroundTap: () => setState(() => _selectedId = null),
                    ),
                  ),
                  if (!reports.isOnline)
                    const Positioned(
                      left: 16,
                      right: 16,
                      top: 10,
                      child: InlineNotice(
                        kind: NoticeKind.warning,
                        message: 'Sin conexión. Se muestran datos guardados.',
                      ),
                    ),
                  Positioned(
                    right: 14,
                    bottom: 34,
                    child: _LocateButton(
                      isBusy: reports.isLocating,
                      onTap: _locate,
                    ),
                  ),
                ],
              ),
            ),
            _Panel(report: selected ?? visible.firstOrNull),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final unread = context.select<NotificationsViewModel, int>((m) => m.unread);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      child: Row(
        children: [
          const AppLogo(),
          const Spacer(),
          IconButton(
            key: const Key('avisos'),
            tooltip: unread == 0 ? 'Avisos' : 'Avisos: $unread sin leer',
            onPressed: () => context.push(Routes.notifications),
            icon: Badge.count(
              count: unread,
              isLabelVisible: unread > 0,
              backgroundColor: AppColors.red,
              child: const Icon(LucideIcons.bell, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocateButton extends StatelessWidget {
  const _LocateButton({required this.isBusy, required this.onTap});

  final bool isBusy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(14),
    elevation: 2,
    shadowColor: const Color(0x550F172A),
    child: IconButton(
      tooltip: 'Centrar en mi ubicación',
      onPressed: isBusy ? null : onTap,
      icon: isBusy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            )
          : const Icon(
              LucideIcons.locateFixed,
              size: 21,
              color: AppColors.greenDark,
            ),
    ),
  );
}

/// Panel inferior con las cifras y el reporte elegido o más cercano.
class _Panel extends StatelessWidget {
  const _Panel({required this.report});

  final Report? report;

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<ReportsViewModel>();
    final text = Theme.of(context).textTheme;
    final current = report;
    return Container(
      transform: Matrix4.translationValues(0, -18, 0),
      margin: const EdgeInsets.only(bottom: 0),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1A0F172A),
            blurRadius: 14,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              StatBox(
                value: reports.criticalPoints.length,
                label: 'Puntos críticos',
                tone: (
                  main: AppColors.red,
                  text: AppColors.redDark,
                  soft: AppColors.redSoft,
                ),
              ),
              const SizedBox(width: 8),
              StatBox(
                value: reports.activeCount,
                label: 'Activos',
                tone: (
                  main: AppColors.amber,
                  text: AppColors.amberDark,
                  soft: AppColors.amberSoft,
                ),
              ),
              const SizedBox(width: 8),
              StatBox(
                value: reports.resolvedToday,
                label: 'Resueltos hoy',
                tone: (
                  main: AppColors.teal,
                  text: AppColors.tealDark,
                  soft: AppColors.tealSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (reports.error != null)
            InlineNotice(message: reports.error!, onAction: reports.retry)
          else if (current != null)
            _SelectedReport(
              report: current,
              distance: reports.distanceTo(current),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                reports.isLoading
                    ? 'Cargando reportes…'
                    : reports.reports.isEmpty
                    ? 'Todavía no hay reportes. Usa la cámara para crear el primero.'
                    : 'Ningún reporte coincide con el filtro.',
                style: text.bodyMedium?.copyWith(color: AppColors.muted),
              ),
            ),
        ],
      ),
    );
  }
}

class _SelectedReport extends StatelessWidget {
  const _SelectedReport({required this.report, required this.distance});

  final Report report;
  final double? distance;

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
        onTap: () => context.push(Routes.report(report.id)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      report.fullPlace,
                      style: text.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusTag(report.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(details, style: text.bodySmall),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: CategoryTags(report.categories)),
                  Text(
                    'Ver detalle',
                    style: text.labelMedium?.copyWith(
                      color: AppColors.greenDark,
                    ),
                  ),
                  const Icon(
                    LucideIcons.chevronRight,
                    size: 16,
                    color: AppColors.greenDark,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
