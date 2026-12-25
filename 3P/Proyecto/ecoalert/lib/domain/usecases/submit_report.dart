import '../entities/accumulation_level.dart';
import '../entities/failure.dart';
import '../entities/place.dart';
import '../entities/report.dart';
import '../entities/report_status.dart';
import '../entities/waste_category.dart';
import '../repositories/report_repository.dart';

class SubmitResult {
  const SubmitResult({required this.report, required this.delivered});

  final Report report;

  /// `false` si el reporte quedó guardado a la espera de conexión.
  final bool delivered;
}

/// Valida y registra un reporte ambiental.
class SubmitReport {
  const SubmitReport(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const maxDescription = 280;

  final ReportRepository _repository;
  final DateTime Function() _clock;

  Future<SubmitResult> call({
    required String userId,
    required String photoPath,
    required Place place,
    required AccumulationLevel level,
    required Set<WasteCategory> categories,
    required String description,
    required double confidence,
  }) async {
    final text = description.trim();
    if (photoPath.isEmpty) {
      throw const Failure('Toma una foto del lugar antes de enviar.');
    }
    if (categories.isEmpty) {
      throw const Failure('Elige al menos un tipo de residuo.');
    }
    if (text.length > maxDescription) {
      throw const Failure('La descripción supera los 280 caracteres.');
    }
    final now = _clock();
    final report = Report(
      id: _repository.newId(),
      userId: userId,
      placeName: place.name,
      sector: place.sector,
      location: place.location,
      level: level,
      categories: categories,
      status: ReportStatus.pendiente,
      createdAt: now,
      updatedAt: now,
      description: text,
      localPhotoPath: photoPath,
      confidence: confidence,
      history: [StatusChange(status: ReportStatus.pendiente, at: now)],
      isSynced: false,
    );
    final delivered = await _repository.submit(report);
    return SubmitResult(report: report, delivered: delivered);
  }
}
