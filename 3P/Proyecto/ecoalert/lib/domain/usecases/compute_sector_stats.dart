import '../entities/accumulation_level.dart';
import '../entities/report.dart';
import '../entities/report_status.dart';
import '../entities/sector_stats.dart';
import '../entities/waste_category.dart';

/// Resume los reportes por sector, del más afectado al menos afectado.
class ComputeSectorStats {
  const ComputeSectorStats();

  List<SectorStats> call(Iterable<Report> reports) {
    final groups = <String, List<Report>>{};
    for (final report in reports) {
      groups.putIfAbsent(report.sector, () => []).add(report);
    }
    return [
      for (final entry in groups.entries) _summarize(entry.key, entry.value),
    ]..sort((a, b) {
      final byActive = b.active.compareTo(a.active);
      if (byActive != 0) return byActive;
      final byTotal = b.total.compareTo(a.total);
      return byTotal != 0 ? byTotal : a.sector.compareTo(b.sector);
    });
  }

  SectorStats _summarize(String sector, List<Report> reports) {
    int count(ReportStatus status) =>
        reports.where((report) => report.status == status).length;
    final byCategory = <WasteCategory, int>{};
    for (final report in reports) {
      for (final category in report.categories) {
        byCategory.update(category, (value) => value + 1, ifAbsent: () => 1);
      }
    }
    return SectorStats(
      sector: sector,
      pending: count(ReportStatus.pendiente),
      inProgress: count(ReportStatus.enAtencion),
      resolved: count(ReportStatus.resuelto),
      critical: reports
          .where((r) => r.isActive && r.level == AccumulationLevel.critico)
          .length,
      byCategory: byCategory,
    );
  }
}
