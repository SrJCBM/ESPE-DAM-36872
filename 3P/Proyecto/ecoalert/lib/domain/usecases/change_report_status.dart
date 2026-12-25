import '../entities/app_user.dart';
import '../entities/failure.dart';
import '../entities/report.dart';
import '../repositories/report_repository.dart';

/// Avanza un reporte al estado siguiente. Solo lo usa un administrador.
class ChangeReportStatus {
  const ChangeReportStatus(this._repository);

  final ReportRepository _repository;

  Future<void> call({
    required AppUser user,
    required Report report,
    String note = '',
  }) {
    if (!user.isAdmin) {
      throw const Failure('Solo un administrador puede cambiar el estado.');
    }
    final next = report.status.next;
    if (next == null) throw const Failure('El reporte ya está resuelto.');
    if (note.trim().length > 200) {
      throw const Failure('La nota supera los 200 caracteres.');
    }
    return _repository.changeStatus(
      report: report,
      status: next,
      note: note.trim(),
    );
  }
}
