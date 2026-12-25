import 'accumulation_level.dart';
import 'geo_location.dart';
import 'report_status.dart';
import 'waste_category.dart';

/// Cambio de estado registrado en el historial de un reporte.
class StatusChange {
  const StatusChange({required this.status, required this.at, this.note = ''});

  final ReportStatus status;
  final DateTime at;
  final String note;
}

/// Reporte ambiental de un lugar con acumulación de residuos.
class Report {
  const Report({
    required this.id,
    required this.userId,
    required this.placeName,
    required this.sector,
    required this.location,
    required this.level,
    required this.categories,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
    this.localPhotoPath,
    this.confidence = 0,
    this.history = const [],
    this.isSynced = true,
    this.isRejected = false,
  });

  final String id;
  final String userId;
  final String placeName;
  final String sector;
  final GeoLocation location;
  final AccumulationLevel level;
  final Set<WasteCategory> categories;
  final ReportStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String description;

  /// Foto guardada en el dispositivo hasta completar el envío.
  final String? localPhotoPath;

  /// Confianza media del modelo, de 0 a 1.
  final double confidence;
  final List<StatusChange> history;

  /// `false` mientras el reporte espera conexión en el dispositivo.
  final bool isSynced;

  /// `true` si el servidor no aceptó el reporte guardado en el dispositivo.
  final bool isRejected;

  bool get isActive => status.isActive;

  /// Lugar y sector, sin repetir el sector que ya está en el nombre.
  String get fullPlace => placeName.toLowerCase().contains(sector.toLowerCase())
      ? placeName
      : '$placeName, $sector';

  Report copyWith({
    String? placeName,
    String? sector,
    ReportStatus? status,
    DateTime? updatedAt,
    List<StatusChange>? history,
    bool? isSynced,
    bool? isRejected,
  }) => Report(
    id: id,
    userId: userId,
    placeName: placeName ?? this.placeName,
    sector: sector ?? this.sector,
    location: location,
    level: level,
    categories: categories,
    status: status ?? this.status,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    description: description,
    localPhotoPath: localPhotoPath,
    confidence: confidence,
    history: history ?? this.history,
    isSynced: isSynced ?? this.isSynced,
    isRejected: isRejected ?? this.isRejected,
  );
}
