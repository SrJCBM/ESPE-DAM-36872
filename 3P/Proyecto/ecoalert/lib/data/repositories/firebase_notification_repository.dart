import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';

/// Bandeja de avisos en Firestore, con FCM y notificaciones locales.
///
/// Con la app abierta, cada aviso nuevo de Firestore genera una notificación
/// local. Con la app en segundo plano, la notificación llega por FCM.
class FirebaseNotificationRepository implements NotificationRepository {
  FirebaseNotificationRepository({
    required this._firestore,
    required this._messaging,
    required this._local,
  });

  static const _channel = AndroidNotificationChannel(
    'reportes',
    'Estado de los reportes',
    description: 'Avisos cuando un reporte cambia de estado.',
    importance: Importance.high,
  );

  static const _inboxSize = 50;

  final FirebaseFirestore _firestore;
  final FirebaseMessaging _messaging;
  final FlutterLocalNotificationsPlugin _local;

  final _opened = StreamController<String>.broadcast();
  final _subscriptions = <StreamSubscription<Object?>>[];
  String? _deviceId;

  /// Toque que abrió la app, a la espera de que alguien lo escuche.
  String? _launchReport;

  CollectionReference<Map<String, dynamic>> _user(String id, String name) =>
      _firestore.collection('users').doc(id).collection(name);

  Future<void> initialize() async {
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
      onDidReceiveNotificationResponse: (response) => _open(response.payload),
    );
    await _android?.createNotificationChannel(_channel);
    FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => _open(message.data['reportId'] as String?),
    );
    final launch = await _local.getNotificationAppLaunchDetails();
    final remote = await _messaging.getInitialMessage();
    _launchReport = launch?.didNotificationLaunchApp ?? false
        ? launch?.notificationResponse?.payload
        : remote?.data['reportId'] as String?;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _local
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Stream<String> get openedReports async* {
    final launch = _launchReport;
    _launchReport = null;
    if (launch != null && launch.isNotEmpty) yield launch;
    yield* _opened.stream;
  }

  @override
  Stream<List<AppNotification>> watch(String userId) =>
      _user(userId, 'notifications')
          .orderBy('createdAt', descending: true)
          .limit(_inboxSize)
          .snapshots()
          .map((snapshot) => [for (final doc in snapshot.docs) _map(doc)]);

  @override
  Future<void> register(String userId) async {
    await _cancel();
    await _android?.requestNotificationsPermission();
    _subscriptions
      ..add(
        _messaging.onRegistered.listen((deviceId) async {
          _deviceId = deviceId;
          await _user(userId, 'devices').doc(deviceId).set({
            'platform': 'android',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }, onError: (Object _) {}),
      )
      ..add(_showNewNotifications(userId));
    try {
      await _messaging.register();
    } on Exception {
      // Sin servicios de Google la bandeja de la app sigue disponible.
    }
  }

  @override
  Future<void> unregister(String userId) async {
    await _cancel();
    final deviceId = _deviceId;
    _deviceId = null;
    if (deviceId == null) return;
    try {
      await _user(
        userId,
        'devices',
      ).doc(deviceId).delete().timeout(const Duration(seconds: 5));
      await _messaging.unregister();
    } on Exception {
      // El servidor retira el dispositivo cuando FCM lo declara inválido.
    }
  }

  @override
  Future<void> markAsRead(String userId, String notificationId) =>
      _user(userId, 'notifications').doc(notificationId).update({'read': true});

  /// Avisos que llegan después de los que ya existían al empezar.
  static Stream<AppNotification> arrivals(
    Query<Map<String, dynamic>> notifications,
  ) {
    Set<String>? known;
    return notifications
        .orderBy('createdAt', descending: true)
        .limit(_inboxSize)
        // Avisa cuando la copia del teléfono ya coincide con el servidor.
        .snapshots(includeMetadataChanges: true)
        .expand((snapshot) {
          final seen = known;
          if (seen == null) {
            if (!snapshot.metadata.isFromCache) {
              known = {for (final doc in snapshot.docs) doc.id};
            }
            return const [];
          }
          return [
            for (final doc in snapshot.docs)
              if (seen.add(doc.id)) _map(doc),
          ];
        });
  }

  StreamSubscription<Object?> _showNewNotifications(String userId) =>
      arrivals(_user(userId, 'notifications')).listen(
        (notification) => _local.show(
          // Con el mismo id y etiqueta que FCM, Android no repite el aviso.
          id: 0,
          title: notification.title,
          body: notification.body,
          payload: notification.reportId,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              _channel.id,
              _channel.name,
              channelDescription: _channel.description,
              importance: Importance.high,
              priority: Priority.high,
              tag: notification.id,
            ),
          ),
        ),
        onError: (Object _) {},
      );

  void _open(String? reportId) {
    if (reportId != null && reportId.isNotEmpty) _opened.add(reportId);
  }

  Future<void> _cancel() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
  }

  static AppNotification _map(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return AppNotification(
      id: doc.id,
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reportId: data['reportId'] as String?,
      isRead: data['read'] as bool? ?? false,
    );
  }
}
