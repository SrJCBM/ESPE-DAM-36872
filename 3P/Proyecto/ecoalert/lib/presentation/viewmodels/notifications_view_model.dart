import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../domain/repositories/preferences_repository.dart';

/// Bandeja de avisos y preferencia de notificaciones.
class NotificationsViewModel extends ChangeNotifier {
  NotificationsViewModel(this._repository, this._preferences);

  final NotificationRepository _repository;
  final PreferencesRepository _preferences;
  StreamSubscription<List<AppNotification>>? _subscription;

  String? _userId;
  List<AppNotification> _items = const [];
  String? _openedReport;

  List<AppNotification> get items => _items;
  int get unread => _items.where((item) => !item.isRead).length;
  bool get isEnabled => _preferences.notificationsEnabled;
  Stream<String> get openedReports => _repository.openedReports;

  void setUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    unawaited(_subscription?.cancel());
    _subscription = null;
    _items = const [];
    if (userId == null) return;
    _subscription = _repository.watch(userId).listen((items) {
      _items = items;
      _readOpened();
      notifyListeners();
    }, onError: (Object _) {});
    if (isEnabled) unawaited(_repository.register(userId));
  }

  Future<void> setEnabled(bool value) async {
    final userId = _userId;
    await _preferences.setNotificationsEnabled(value);
    notifyListeners();
    if (userId == null) return;
    await (value
        ? _repository.register(userId)
        : _repository.unregister(userId));
  }

  /// Se llama antes de cerrar la sesión, mientras aún hay permisos.
  Future<void> detachDevice() async {
    final userId = _userId;
    if (userId != null) await _repository.unregister(userId);
  }

  Future<void> markAsRead(AppNotification item) async {
    final userId = _userId;
    if (userId == null || item.isRead) return;
    await _repository.markAsRead(userId, item.id);
  }

  /// Marca los avisos de un reporte abierto desde la notificación del sistema.
  void openReport(String reportId) {
    _openedReport = reportId;
    _readOpened();
  }

  /// Los avisos pueden llegar después de abrir la app desde la notificación.
  void _readOpened() {
    final reportId = _openedReport;
    if (reportId == null) return;
    final opened = [
      for (final item in _items)
        if (item.reportId == reportId) item,
    ];
    if (opened.isEmpty) return;
    _openedReport = null;
    for (final item in opened) {
      unawaited(markAsRead(item));
    }
  }

  Future<void> markAllAsRead() =>
      Future.wait([for (final item in _items) markAsRead(item)]);

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
