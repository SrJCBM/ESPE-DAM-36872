import 'package:flutter/foundation.dart';

import '../../domain/entities/detection.dart';
import '../../domain/entities/failure.dart';
import '../../domain/entities/geo_location.dart';
import '../../domain/entities/waste_category.dart';
import '../../domain/repositories/location_repository.dart';
import '../../domain/repositories/waste_detector.dart';

/// Evidencia lista para completar el reporte.
class ReportDraft {
  const ReportDraft({
    required this.photoPath,
    required this.categories,
    required this.confidence,
    required this.detectionCount,
    this.location,
  });

  final String photoPath;
  final Set<WasteCategory> categories;
  final double confidence;
  final int detectionCount;
  final GeoLocation? location;
}

/// Cámara, detección de residuos y corrección de categorías.
class CaptureViewModel extends ChangeNotifier {
  CaptureViewModel(this._detector, this._locations);

  /// Por debajo de esta parte de la imagen el detector acierta menos.
  static const _minimumCoverage = 0.10;

  final WasteDetector _detector;
  final LocationRepository _locations;

  DetectionResult _result = DetectionResult.empty;
  Set<WasteCategory> _categories = {};
  String? _photoPath;
  GeoLocation? _location;
  String? _locationError;
  String? _error;
  bool _isAnalyzing = false;
  DetectionResult? _lastFrame;
  bool _isFar = false;
  int _analyses = 0;
  bool _isDisposed = false;

  DetectionResult get result => _result;
  Set<WasteCategory> get categories => _categories;
  String? get photoPath => _photoPath;
  bool get hasPhoto => _photoPath != null;
  GeoLocation? get location => _location;
  String? get locationError => _locationError;
  String? get error => _error;
  bool get isAnalyzing => _isAnalyzing;

  /// `true` si hay cajas que dibujar sobre la foto.
  bool get showsDetections => hasPhoto && _result.detections.isNotEmpty;

  /// `true` si el residuo se ve pequeño o no se reconoce.
  bool get shouldMoveCloser => _isFar && !_isAnalyzing;
  bool get canContinue => hasPhoto && !_isAnalyzing && _categories.isNotEmpty;

  Future<void> start() async {
    await Future.wait([_warmUp(), locate()]);
  }

  Future<void> _warmUp() async {
    try {
      await _detector.warmUp();
    } on Failure catch (failure) {
      _error = failure.message;
      _notify();
    }
  }

  Future<void> locate() async {
    _locationError = null;
    _notify();
    try {
      _location = await _locations.currentLocation();
    } on Failure catch (failure) {
      _locationError = failure.message;
    }
    _notify();
  }

  Future<void> analyzeFrame(CameraFrame frame) async {
    if (hasPhoto || _isAnalyzing) return;
    try {
      final result = await _detector.detectFrame(frame);
      // La foto pudo tomarse mientras el cuadro se analizaba.
      if (result == null || hasPhoto || _isAnalyzing) return;
      _showFrame(result);
      _notify();
    } on Failure {
      // Un cuadro perdido no interrumpe la vista en vivo.
    }
  }

  /// Muestra solo lo que se repite en dos cuadros seguidos, porque un acierto
  /// aislado suele ser un error.
  void _showFrame(DetectionResult frame) {
    final previous = _lastFrame;
    _lastFrame = frame;
    final repeated = previous?.categories ?? const {};
    _result = DetectionResult(
      detections: [
        for (final detection in frame.detections)
          if (repeated.contains(detection.category)) detection,
      ],
      aspectRatio: frame.aspectRatio,
      elapsed: frame.elapsed,
    );
    if (previous != null && _seemsFar(previous) == _seemsFar(frame)) {
      _isFar = _seemsFar(frame);
    }
  }

  bool _seemsFar(DetectionResult result) => result.coverage < _minimumCoverage;

  void _resetFrames() {
    _lastFrame = null;
    _isFar = false;
  }

  Future<void> analyzePhoto(String path) async {
    _photoPath = path;
    _isAnalyzing = true;
    _error = null;
    _result = DetectionResult.empty;
    _categories = {};
    _resetFrames();
    _notify();
    // Al repetir la foto, el análisis anterior puede terminar después.
    final analysis = ++_analyses;
    bool isCurrent() => analysis == _analyses;
    try {
      final result = await _detector.detectPhoto(path);
      if (!isCurrent()) return;
      _result = result;
      _categories = {...result.categories};
      _isFar = _seemsFar(result);
    } on Failure catch (failure) {
      if (isCurrent()) _error = failure.message;
    } on Exception {
      if (isCurrent()) _error = 'No se pudo leer la foto. Tómala de nuevo.';
    } finally {
      if (isCurrent()) {
        _isAnalyzing = false;
        _notify();
      }
    }
  }

  void toggle(WasteCategory category) {
    _categories = {..._categories};
    if (!_categories.remove(category)) _categories.add(category);
    _notify();
  }

  void discard() {
    _analyses++;
    _isAnalyzing = false;
    _photoPath = null;
    _result = DetectionResult.empty;
    _categories = {};
    _error = null;
    _resetFrames();
    _notify();
  }

  ReportDraft get draft => ReportDraft(
    photoPath: _photoPath!,
    categories: _categories,
    confidence: _result.averageConfidence,
    detectionCount: _result.detections.length,
    location: _location,
  );

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
