import '../entities/critical_point.dart';
import '../entities/geo_location.dart';
import '../entities/report.dart';

/// Agrupa los reportes activos cercanos entre sí.
///
/// Una zona es crítica cuando reúne [minimumReports] reportes sin resolver a
/// menos de [radiusInMeters] de su centro.
class FindCriticalPoints {
  const FindCriticalPoints({
    this.radiusInMeters = 150,
    this.minimumReports = 3,
  });

  final double radiusInMeters;
  final int minimumReports;

  List<CriticalPoint> call(Iterable<Report> reports) {
    final remaining = reports.where((report) => report.isActive).toList();
    final points = <CriticalPoint>[];
    while (remaining.length >= minimumReports) {
      var best = const <Report>[];
      for (final seed in remaining) {
        final near = [
          for (final other in remaining)
            if (seed.location.distanceTo(other.location) <= radiusInMeters)
              other,
        ];
        if (near.length > best.length) best = near;
      }
      if (best.length < minimumReports) break;
      points.add(CriticalPoint(center: _center(best), reports: best));
      remaining.removeWhere(best.contains);
    }
    return points;
  }

  GeoLocation _center(List<Report> reports) {
    var latitude = 0.0, longitude = 0.0;
    for (final report in reports) {
      latitude += report.location.latitude;
      longitude += report.location.longitude;
    }
    return GeoLocation(
      latitude: latitude / reports.length,
      longitude: longitude / reports.length,
    );
  }
}
