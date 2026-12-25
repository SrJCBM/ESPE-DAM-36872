import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/accumulation_level.dart';
import '../../domain/entities/geo_location.dart';
import '../../domain/entities/report.dart';
import '../../domain/entities/report_status.dart';
import '../../domain/entities/waste_category.dart';

/// Conversión de [Report] a los formatos de Firestore y SQLite.
abstract final class ReportModel {
  static Map<String, Object?> toFirestore(Report report) => {
    ..._common(report),
    'position': GeoPoint(report.location.latitude, report.location.longitude),
    'createdAt': Timestamp.fromDate(report.createdAt),
    'updatedAt': Timestamp.fromDate(report.updatedAt),
    'history': [for (final change in report.history) changeToFirestore(change)],
  };

  static Map<String, Object?> changeToFirestore(StatusChange change) => {
    'status': change.status.name,
    'at': Timestamp.fromDate(change.at),
    'note': change.note,
  };

  /// Versión de [fromFirestore] que devuelve `null` si el documento está dañado.
  static Report? tryFromFirestore(String id, Map<String, dynamic> data) {
    try {
      return fromFirestore(id, data);
    } on Object {
      return null;
    }
  }

  static Report fromFirestore(String id, Map<String, dynamic> data) {
    final position = data['position'] as GeoPoint;
    return _build(
      id,
      data,
      GeoLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: (data['accuracy'] as num?)?.toDouble() ?? 0,
      ),
      (value) => (value as Timestamp).toDate(),
    );
  }

  static Map<String, Object?> toJson(Report report) => {
    ..._common(report),
    'id': report.id,
    'latitude': report.location.latitude,
    'longitude': report.location.longitude,
    'createdAt': report.createdAt.toIso8601String(),
    'updatedAt': report.updatedAt.toIso8601String(),
    'localPhotoPath': report.localPhotoPath,
    'isSynced': report.isSynced,
    'isRejected': report.isRejected,
    'history': [
      for (final change in report.history)
        {
          'status': change.status.name,
          'at': change.at.toIso8601String(),
          'note': change.note,
        },
    ],
  };

  static Report fromJson(Map<String, dynamic> data) => _build(
    data['id'] as String,
    data,
    GeoLocation(
      latitude: (data['latitude'] as num).toDouble(),
      longitude: (data['longitude'] as num).toDouble(),
      accuracy: (data['accuracy'] as num?)?.toDouble() ?? 0,
    ),
    (value) => DateTime.parse(value as String),
  );

  static Map<String, Object?> _common(Report report) => {
    'userId': report.userId,
    'placeName': report.placeName,
    'sector': report.sector,
    'accuracy': report.location.accuracy,
    'level': report.level.name,
    'categories': [for (final category in report.categories) category.name],
    'status': report.status.name,
    'description': report.description,
    'confidence': report.confidence,
  };

  static Report _build(
    String id,
    Map<String, dynamic> data,
    GeoLocation location,
    DateTime Function(Object? value) date,
  ) => Report(
    id: id,
    userId: data['userId'] as String,
    placeName: data['placeName'] as String,
    sector: data['sector'] as String,
    location: location,
    level: AccumulationLevel.fromName(data['level'] as String?),
    categories: {
      for (final name in data['categories'] as List)
        WasteCategory.fromName(name as String),
    },
    status: ReportStatus.fromName(data['status'] as String?),
    createdAt: date(data['createdAt']),
    updatedAt: date(data['updatedAt']),
    description: data['description'] as String? ?? '',
    localPhotoPath: data['localPhotoPath'] as String?,
    confidence: (data['confidence'] as num?)?.toDouble() ?? 0,
    history: [
      for (final change in data['history'] as List? ?? const [])
        StatusChange(
          status: ReportStatus.fromName((change as Map)['status'] as String?),
          at: date(change['at']),
          note: change['note'] as String? ?? '',
        ),
    ],
    isSynced: data['isSynced'] as bool? ?? true,
    isRejected: data['isRejected'] as bool? ?? false,
  );
}
