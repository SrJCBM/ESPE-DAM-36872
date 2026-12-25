/// Ciclo de vida de un reporte: Pendiente → En atención → Resuelto.
enum ReportStatus {
  pendiente('Pendiente'),
  enAtencion('En atención'),
  resuelto('Resuelto');

  const ReportStatus(this.label);

  final String label;

  bool get isActive => this != ReportStatus.resuelto;

  /// Estado que sigue en el flujo, o `null` si el reporte ya terminó.
  ReportStatus? get next => switch (this) {
    ReportStatus.pendiente => ReportStatus.enAtencion,
    ReportStatus.enAtencion => ReportStatus.resuelto,
    ReportStatus.resuelto => null,
  };

  static ReportStatus fromName(String? name) => values.firstWhere(
    (value) => value.name == name,
    orElse: () => ReportStatus.pendiente,
  );
}
