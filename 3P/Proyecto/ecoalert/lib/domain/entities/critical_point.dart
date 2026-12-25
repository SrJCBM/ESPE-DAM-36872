import 'geo_location.dart';
import 'report.dart';

/// Zona donde se concentran varios reportes sin resolver.
class CriticalPoint {
  const CriticalPoint({required this.center, required this.reports});

  final GeoLocation center;
  final List<Report> reports;

  int get count => reports.length;
  String get sector => reports.first.sector;
}
