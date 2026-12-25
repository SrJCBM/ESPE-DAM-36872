import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/entities/critical_point.dart';
import '../../domain/entities/failure.dart';
import '../../domain/entities/geo_location.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/report.dart';
import '../../domain/entities/report_status.dart';
import '../../domain/entities/sector_stats.dart';
import '../../domain/repositories/location_repository.dart';
import '../../domain/repositories/report_repository.dart';
import '../../domain/usecases/change_report_status.dart';
import '../../domain/usecases/compute_sector_stats.dart';
import '../../domain/usecases/filter_reports.dart';
import '../../domain/usecases/find_critical_points.dart';

/// Reportes compartidos por el mapa, el listado, los sectores y el perfil.
class ReportsViewModel extends ChangeNotifier {
  ReportsViewModel(
    this._repository,
    this._locations, {
    Stream<bool>? connectivity,
    this._findCriticalPoints = const FindCriticalPoints(),
    this._computeSectorStats = const ComputeSectorStats(),
    this._filterReports = const FilterReports(),
  }) : _changeStatus = ChangeReportStatus(_repository) {
    _connectivity = connectivity?.listen((online) {
      _isOnline = online;
      notifyListeners();
      if (online) unawaited(sync());
    });
  }

  final ReportRepository _repository;
  final LocationRepository _locations;
  final FindCriticalPoints _findCriticalPoints;
  final ComputeSectorStats _computeSectorStats;
  final FilterReports _filterReports;
  final ChangeReportStatus _changeStatus;
  StreamSubscription<bool>? _connectivity;
  StreamSubscription<List<Report>>? _reportsSubscription;

  AppUser? _user;
  List<Report> _reports = const [];
  List<CriticalPoint> _criticalPoints = const [];
  List<SectorStats> _sectors = const [];
  ReportStatus? _status;
  String _query = '';
  GeoLocation? _location;
  bool _isLoading = true;
  bool _isOnline = true;
  bool _isLocating = false;
  String? _error;

  AppUser? get user => _user;
  List<Report> get reports => _reports;
  List<CriticalPoint> get criticalPoints => _criticalPoints;
  List<SectorStats> get sectors => _sectors;
  ReportStatus? get status => _status;
  String get query => _query;
  GeoLocation? get location => _location;
  bool get isLoading => _isLoading;
  bool get isOnline => _isOnline;
  bool get isLocating => _isLocating;
  String? get error => _error;

  List<Report> get filtered =>
      _filterReports(_reports, status: _status, query: _query);

  List<Report> get mine => [
    for (final report in _reports)
      if (report.userId == _user?.id) report,
  ];

  int get activeCount => _reports.where((report) => report.isActive).length;

  int get resolvedToday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return _reports
        .where((r) => !r.isActive && !r.updatedAt.isBefore(today))
        .length;
  }

  int countOf(ReportStatus? status) => status == null
      ? _reports.length
      : _reports.where((report) => report.status == status).length;

  Report? byId(String id) {
    for (final report in _reports) {
      if (report.id == id) return report;
    }
    return null;
  }

  double? distanceTo(Report report) => _location?.distanceTo(report.location);

  /// Reportes visibles, del más cercano al más lejano si hay ubicación.
  List<Report> get nearest {
    final result = filtered;
    final origin = _location;
    if (origin == null) return result;
    return result..sort(
      (a, b) => origin
          .distanceTo(a.location)
          .compareTo(origin.distanceTo(b.location)),
    );
  }

  /// Sigue los reportes del usuario activo; `null` detiene la escucha.
  void setUser(AppUser? user) {
    final previous = _user;
    _user = user;
    if (user?.id == previous?.id) {
      // El rol cambia las acciones disponibles en las pantallas abiertas.
      if (user?.role != previous?.role) notifyListeners();
      return;
    }
    unawaited(_reportsSubscription?.cancel());
    _reportsSubscription = null;
    _update(const []);
    _status = null;
    _query = '';
    _isLoading = true;
    if (user == null) return;
    _reportsSubscription = _repository
        .watchReports(user.id)
        .listen(
          (reports) {
            _update(reports);
            _isLoading = false;
            _error = null;
            notifyListeners();
          },
          onError: (Object error) {
            _isLoading = false;
            _error = error is Failure
                ? error.message
                : 'No se pudieron cargar los reportes.';
            notifyListeners();
          },
        );
    unawaited(sync());
  }

  void retry() {
    final user = _user;
    if (user == null) return;
    _user = null;
    setUser(user);
    notifyListeners();
  }

  void setStatus(ReportStatus? status) {
    _status = status;
    notifyListeners();
  }

  void setQuery(String query) {
    _query = query;
    notifyListeners();
  }

  Future<void> locate() async {
    if (_isLocating) return;
    _isLocating = true;
    notifyListeners();
    try {
      _location = await _locations.currentLocation();
    } finally {
      _isLocating = false;
      notifyListeners();
    }
  }

  Future<Place?> searchPlace(String query) => _locations.search(query);

  Future<Uint8List?> loadPhoto(Report report) => _repository.loadPhoto(report);

  Future<void> advance(Report report, {String note = ''}) =>
      _changeStatus(user: _user!, report: report, note: note);

  Future<void> discard(Report report) => _repository.discard(report);

  Future<int> sync() async {
    final user = _user;
    if (user == null || !_isOnline) return 0;
    return _repository.syncPending(user.id);
  }

  void _update(List<Report> reports) {
    _reports = reports;
    _criticalPoints = _findCriticalPoints(reports);
    _sectors = _computeSectorStats(reports);
  }

  @override
  void dispose() {
    unawaited(_connectivity?.cancel());
    unawaited(_reportsSubscription?.cancel());
    super.dispose();
  }
}
