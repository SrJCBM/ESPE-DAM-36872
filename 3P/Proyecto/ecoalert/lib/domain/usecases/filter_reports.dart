import '../entities/report.dart';
import '../entities/report_status.dart';

/// Filtra reportes por estado y por texto, sin distinguir tildes.
class FilterReports {
  const FilterReports();

  List<Report> call(
    Iterable<Report> reports, {
    ReportStatus? status,
    String query = '',
  }) {
    final text = _normalize(query);
    return [
      for (final report in reports)
        if ((status == null || report.status == status) &&
            (text.isEmpty ||
                _normalize('${report.placeName} ${report.sector}')
                    .contains(text)))
          report,
    ];
  }

  static String _normalize(String value) {
    const from = 'áéíóúüñ', to = 'aeiouun';
    var text = value.trim().toLowerCase();
    for (var i = 0; i < from.length; i++) {
      text = text.replaceAll(from[i], to[i]);
    }
    return text;
  }
}
