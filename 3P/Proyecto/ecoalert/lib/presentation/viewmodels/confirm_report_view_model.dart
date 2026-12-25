import 'package:flutter/foundation.dart';

import '../../domain/entities/accumulation_level.dart';
import '../../domain/entities/failure.dart';
import '../../domain/entities/geo_location.dart';
import '../../domain/entities/place.dart';
import '../../domain/repositories/location_repository.dart';
import '../../domain/repositories/report_repository.dart';
import '../../domain/usecases/submit_report.dart';
import 'capture_view_model.dart';

/// Último paso del reporte: lugar, nivel, descripción y envío.
class ConfirmReportViewModel extends ChangeNotifier {
  ConfirmReportViewModel({
    required this.draft,
    required this.userId,
    required this._locations,
    required ReportRepository reports,
  }) : _submit = SubmitReport(reports);

  final ReportDraft draft;
  final String userId;
  final LocationRepository _locations;
  final SubmitReport _submit;

  Place? _place;
  AccumulationLevel _level = AccumulationLevel.medio;
  String _description = '';
  String? _error;
  bool _needsSettings = false;
  bool _isLocating = false;
  bool _isPicked = false;
  int _lookups = 0;
  bool _isSending = false;
  bool _isDisposed = false;

  Place? get place => _place;
  AccumulationLevel get level => _level;
  String? get error => _error;
  bool get needsSettings => _needsSettings;
  bool get isLocating => _isLocating;

  /// `true` si la persona eligió el punto en el mapa.
  bool get isPicked => _isPicked;
  bool get isSending => _isSending;
  bool get canSend => _place != null && !_isSending && !_isLocating;

  Future<void> locate() => _resolve(
    () async => draft.location ?? await _locations.currentLocation(),
    isPicked: false,
  );

  /// Usa un punto elegido en el mapa en lugar del GPS.
  Future<void> pickLocation(GeoLocation location) =>
      _resolve(() async => location, isPicked: true);

  Future<void> _resolve(
    Future<GeoLocation> Function() read, {
    required bool isPicked,
  }) async {
    // Solo cuenta la última consulta: el GPS puede responder tarde.
    final lookup = ++_lookups;
    _isLocating = true;
    _error = null;
    _needsSettings = false;
    _notify();
    try {
      final place = await _locations.describe(await read());
      if (lookup != _lookups) return;
      _place = place;
      _isPicked = isPicked;
    } on PermissionFailure catch (failure) {
      if (lookup != _lookups) return;
      _error = failure.message;
      _needsSettings = failure.openSettings;
    } on Failure catch (failure) {
      if (lookup != _lookups) return;
      _error = failure.message;
    } finally {
      if (lookup == _lookups) {
        _isLocating = false;
        _notify();
      }
    }
  }

  Future<void> openSettings() => _locations.openSettings();

  void setLevel(AccumulationLevel level) {
    _level = level;
    _notify();
  }

  // El campo de texto conserva su propio estado; no hace falta redibujar.
  void setDescription(String value) => _description = value;

  Future<SubmitResult?> send() async {
    final place = _place;
    if (place == null || _isSending) return null;
    _isSending = true;
    _error = null;
    _notify();
    try {
      return await _submit(
        userId: userId,
        photoPath: draft.photoPath,
        place: place,
        level: _level,
        categories: draft.categories,
        description: _description,
        confidence: draft.confidence,
      );
    } on Failure catch (failure) {
      _error = failure.message;
      return null;
    } on Exception {
      _error = 'No se pudo preparar la foto. Tómala de nuevo.';
      return null;
    } finally {
      _isSending = false;
      _notify();
    }
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
