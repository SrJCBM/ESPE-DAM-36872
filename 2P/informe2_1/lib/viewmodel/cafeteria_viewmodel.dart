import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../core/api.dart';
import '../core/push_service.dart';
import '../model/order.dart';
import '../model/product.dart';
import '../model/push_notice.dart';

class CafeteriaViewModel extends ChangeNotifier {
  CafeteriaViewModel(this._api);

  final Api _api;
  final _push = PushService();
  final _feedback = StreamController<String>.broadcast();
  final _subscriptions = <StreamSubscription<dynamic>>[];
  final _cart = <String, int>{};
  final _notices = <PushNotice>[];
  List<Product> _products = const [];
  List<Order> _orders = const [];
  String? _role;
  String? _deviceToken;
  String? _error;
  String _pushStatus = 'Firebase requiere configuración';
  int _tab = 0;
  bool _busy = false;
  bool _disposed = false;

  Stream<String> get feedback => _feedback.stream;
  List<Product> get products => _products;
  List<Order> get orders => _orders;
  List<PushNotice> get notices => List.unmodifiable(_notices);
  String? get role => _role;
  String? get error => _error;
  String get pushStatus => _pushStatus;
  int get tab => _tab;
  bool get staff => _role == 'staff';
  bool get busy => _busy;
  bool get pushRegistered => _deviceToken != null;

  int quantityFor(String id) => _cart[id] ?? 0;

  List<CartItem> get cartItems => [
    for (final product in _products)
      if (_cart[product.id] case final quantity?) CartItem(product, quantity),
  ];
  int get cartCount => _cart.values.fold(0, (sum, quantity) => sum + quantity);
  int get cartTotalCents =>
      cartItems.fold(0, (sum, item) => sum + item.subtotalCents);

  @override
  void dispose() {
    _disposed = true;
    unawaited(_cancelPushSubscriptions());
    unawaited(_feedback.close());
    _api.client.close(force: true);
    super.dispose();
  }

  Future<void> _cancelPushSubscriptions() async {
    final pending = [
      for (final subscription in _subscriptions) subscription.cancel(),
    ];
    _subscriptions.clear();
    await Future.wait(pending);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || _disposed) return;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
    } on ApiException catch (problem) {
      _error = problem.message;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> login(String username, String password) => _run(() async {
    final session = await _api.request('POST', '/login', {
      'username': username.trim(),
      'password': password,
    });
    if (_disposed) return;
    _api.token = session['token'] as String;
    final role = session['role'] as String;
    try {
      if (role == 'customer') {
        final data = await _api.request('GET', '/products');
        _products = List.unmodifiable(
          (data['products'] as List).cast<Json>().map(Product.fromJson),
        );
      }
      await _loadOrders();
    } on ApiException {
      _api.token = null;
      rethrow;
    }
    if (_disposed) return;
    _role = role;
    _tab = 0;
    if (!staff) unawaited(_connectPush());
  });

  Future<void> logout() => _run(() async {
    try {
      await _api.request('POST', '/logout', {'token': _deviceToken});
    } on ApiException catch (problem) {
      if (problem.status != HttpStatus.unauthorized) rethrow;
    }
    _api.token = null;
    _role = null;
    await _cancelPushSubscriptions();
    _deviceToken = null;
    _pushStatus = 'Firebase requiere configuración';
    _products = const [];
    _orders = const [];
    _cart.clear();
    _notices.clear();
  });

  void selectTab(int selection) {
    _tab = selection;
    if (selection == 2) {
      unawaited(refreshOrders());
    } else {
      notifyListeners();
    }
  }

  Future<void> refreshOrders() => _run(_loadOrders);

  Future<void> _loadOrders() async {
    final data = await _api.request('GET', '/orders');
    _orders = List.unmodifiable(
      (data['orders'] as List).cast<Json>().map(Order.fromJson),
    );
  }

  bool _activePushSession(String? session) =>
      !_disposed && session != null && _api.token == session;

  Future<void> _connectPush() async {
    if (!_push.supported) return;
    final session = _api.token;
    try {
      final permitted = await _push.authorize();
      if (!_activePushSession(session)) return;
      if (!permitted) {
        _pushStatus = 'Permiso de notificaciones denegado';
        notifyListeners();
        return;
      }
      _subscriptions.addAll([
        _push.foregroundMessages.listen(_receivePush),
        _push.openedMessages.listen(
          (notice) => _receivePush(notice, opened: true),
        ),
        _push.tokenChanges.listen(
          (token) => unawaited(_registerDevice(token, session)),
        ),
      ]);
      final token = await _push.getToken();
      if (token != null) await _registerDevice(token, session);
      final initial = await _push.initialNotice();
      if (initial != null && _activePushSession(session)) {
        _receivePush(initial, opened: true);
      }
    } on FirebaseException catch (problem) {
      if (!_activePushSession(session)) return;
      _pushStatus = problem.plugin == 'firebase_core'
          ? 'Firebase requiere configuración'
          : 'No se pudo activar Firebase en este dispositivo';
      notifyListeners();
    }
  }

  Future<void> _registerDevice(String token, String? session) async {
    if (!_activePushSession(session) || token == _deviceToken) return;
    try {
      await _api.request('PUT', '/devices', {
        'token': token,
        'previous': _deviceToken,
      });
      if (!_activePushSession(session)) return;
      _deviceToken = token;
      _pushStatus = 'Dispositivo registrado para notificaciones';
    } on ApiException {
      if (!_activePushSession(session)) return;
      _pushStatus = 'El servidor no pudo registrar el dispositivo';
    }
    notifyListeners();
  }

  void _receivePush(PushNotice notice, {bool opened = false}) {
    if (_disposed || _role != 'customer') return;
    if (notice.messageId != null &&
        _notices.any((item) => item.messageId == notice.messageId)) {
      return;
    }
    _notices.insert(0, notice);
    if (opened) {
      _tab = 3;
    } else if (notice.body ?? notice.title case final message?) {
      _feedback.add(message);
    }
    notifyListeners();
  }

  void _reportPush(Object? result, String message) {
    if (_disposed) return;
    final detail = switch (result) {
      'accepted' => 'Firebase aceptó el envío.',
      'partial' => 'Firebase aceptó parte de los envíos.',
      'failed' => 'No se pudo enviar el aviso.',
      'no_device' => 'El cliente aún no registró un dispositivo.',
      _ => 'FCM desactivado en el servidor.',
    };
    _feedback.add('$message $detail');
  }

  Future<void> confirm() => _run(() async {
    final data = await _api.request('POST', '/orders', {
      'items': Map.of(_cart),
    });
    _cart.clear();
    _tab = 2;
    _reportPush(data['push'], 'Pedido registrado.');
    await _loadOrders();
  });

  Future<void> advance(int id, int stage) => _run(() async {
    final data = await _api.request('PATCH', '/orders/$id/status', {
      'stage': stage,
    });
    _reportPush(data['push'], 'Pedido actualizado.');
    await _loadOrders();
  });

  void add(String id) {
    final quantity = quantityFor(id);
    if (quantity >= 20) return;
    _cart[id] = quantity + 1;
    notifyListeners();
  }

  void remove(String id) {
    final quantity = quantityFor(id);
    if (quantity == 0) return;
    if (quantity == 1) {
      _cart.remove(id);
    } else {
      _cart[id] = quantity - 1;
    }
    notifyListeners();
  }
}
