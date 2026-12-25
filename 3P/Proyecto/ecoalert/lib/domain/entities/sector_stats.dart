import 'waste_category.dart';

/// Resumen de contaminación de un sector.
class SectorStats {
  const SectorStats({
    required this.sector,
    required this.pending,
    required this.inProgress,
    required this.resolved,
    required this.critical,
    required this.byCategory,
  });

  final String sector;
  final int pending;
  final int inProgress;
  final int resolved;

  /// Reportes activos con nivel de acumulación crítico.
  final int critical;
  final Map<WasteCategory, int> byCategory;

  int get active => pending + inProgress;
  int get total => active + resolved;
  double get resolvedRatio => total == 0 ? 0 : resolved / total;
}
