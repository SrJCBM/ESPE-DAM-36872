import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/critical_point.dart';
import '../../../domain/entities/geo_location.dart';
import '../../../domain/entities/report.dart';
import '../../../domain/entities/report_status.dart';
import '../atoms/map_attribution.dart';

extension GeoLocationPoint on GeoLocation {
  LatLng get point => LatLng(latitude, longitude);
}

/// Capa de OpenStreetMap con colores atenuados para resaltar los reportes.
class OsmTiles extends StatelessWidget {
  const OsmTiles({super.key});

  static const _muted = ColorFilter.matrix([
    0.62, 0.30, 0.06, 0, 14, //
    0.14, 0.76, 0.06, 0, 14, //
    0.14, 0.30, 0.52, 0, 14, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) => ColorFiltered(
    colorFilter: _muted,
    child: TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'ec.edu.espe.ecoalert',
      maxNativeZoom: 19,
    ),
  );
}

/// Mapa de incidencias con reportes agrupados y zonas críticas.
class ReportsMap extends StatelessWidget {
  const ReportsMap({
    required this.controller,
    required this.reports,
    required this.criticalPoints,
    required this.onReportTap,
    required this.onBackgroundTap,
    this.selectedId,
    this.userLocation,
    super.key,
  });

  /// Centro de Quito: vista inicial mientras no hay ubicación.
  static const initialCenter = LatLng(-0.1807, -78.4678);

  final MapController controller;
  final List<Report> reports;
  final List<CriticalPoint> criticalPoints;
  final ValueChanged<Report> onReportTap;
  final VoidCallback onBackgroundTap;
  final String? selectedId;
  final GeoLocation? userLocation;

  @override
  Widget build(BuildContext context) => FlutterMap(
    mapController: controller,
    options: MapOptions(
      initialCenter: userLocation?.point ?? initialCenter,
      initialZoom: 14,
      minZoom: 5,
      maxZoom: 19,
      backgroundColor: AppColors.fill,
      onTap: (_, _) => onBackgroundTap(),
      interactionOptions: const InteractionOptions(
        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
      ),
    ),
    children: [
      const OsmTiles(),
      CircleLayer(
        circles: [
          for (final point in criticalPoints)
            CircleMarker(
              point: point.center.point,
              radius: 150,
              useRadiusInMeter: true,
              color: AppColors.red.withValues(alpha: 0.14),
              borderColor: AppColors.red.withValues(alpha: 0.55),
              borderStrokeWidth: 1.5,
            ),
          if (userLocation != null)
            CircleMarker(
              point: userLocation!.point,
              radius: 22,
              color: AppColors.blue.withValues(alpha: 0.16),
            ),
        ],
      ),
      if (userLocation != null)
        CircleLayer(
          circles: [
            CircleMarker(
              point: userLocation!.point,
              radius: 7,
              color: AppColors.blue,
              borderColor: Colors.white,
              borderStrokeWidth: 3,
            ),
          ],
        ),
      _Pins(
        reports: reports,
        selectedId: selectedId,
        onReportTap: onReportTap,
        controller: controller,
      ),
      MarkerLayer(
        markers: [
          for (final point in criticalPoints)
            Marker(
              point: point.center.point,
              width: 190,
              height: 90,
              alignment: Alignment.center,
              child: Align(
                alignment: Alignment.topCenter,
                child: IgnorePointer(child: _CriticalTag(point)),
              ),
            ),
        ],
      ),
      const MapAttribution(),
    ],
  );
}

class _CriticalTag extends StatelessWidget {
  const _CriticalTag(this.point);

  final CriticalPoint point;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.red.withValues(alpha: 0.35)),
    ),
    child: Text(
      'Punto crítico · ${point.count} reportes',
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: AppColors.redDark),
    ),
  );
}

/// Marcadores que se agrupan cuando quedan cerca en la pantalla.
class _Pins extends StatelessWidget {
  const _Pins({
    required this.reports,
    required this.selectedId,
    required this.onReportTap,
    required this.controller,
  });

  static const _groupDistance = 38.0;

  final List<Report> reports;
  final String? selectedId;
  final ValueChanged<Report> onReportTap;
  final MapController controller;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    // El zoom por pasos evita que los grupos cambien en cada cuadro.
    final zoom = (camera.zoom * 2).round() / 2;
    final groups = <(Offset, List<Report>)>[];
    for (final report in reports) {
      final position = camera.projectAtZoom(report.location.point, zoom);
      final index = groups.indexWhere(
        (group) => (group.$1 - position).distance < _groupDistance,
      );
      if (index < 0) {
        groups.add((position, [report]));
      } else {
        groups[index].$2.add(report);
      }
    }
    return MarkerLayer(
      markers: [
        for (final (_, group) in groups)
          Marker(
            point: _center(group),
            width: 48,
            height: 48,
            child: _Pin(
              group: group,
              isSelected: group.any((report) => report.id == selectedId),
              onTap: () => _open(camera, group),
            ),
          ),
      ],
    );
  }

  void _open(MapCamera camera, List<Report> group) {
    if (group.length > 1 && camera.zoom < 18) {
      controller.move(_center(group), math.min(camera.zoom + 2, 18));
    }
    onReportTap(group.first);
  }

  static LatLng _center(List<Report> group) {
    var latitude = 0.0, longitude = 0.0;
    for (final report in group) {
      latitude += report.location.latitude;
      longitude += report.location.longitude;
    }
    return LatLng(latitude / group.length, longitude / group.length);
  }
}

class _Pin extends StatelessWidget {
  const _Pin({
    required this.group,
    required this.isSelected,
    required this.onTap,
  });

  final List<Report> group;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = group.where((report) => report.isActive).length;
    final status = group
        .map((report) => report.status)
        .reduce((a, b) => a.index < b.index ? a : b);
    final color = active >= 3 ? AppColors.red : status.tone.main;
    return Semantics(
      button: true,
      label: group.length == 1
          ? '${group.first.placeName}, ${status.label}'
          : '${group.length} reportes, $active activos',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: isSelected ? 40 : 30,
            height: isSelected ? 40 : 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x330F172A),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: status == ReportStatus.resuelto
                ? const Icon(LucideIcons.check, size: 15, color: Colors.white)
                : Text(
                    '$active',
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: Colors.white),
                  ),
          ),
        ),
      ),
    );
  }
}
