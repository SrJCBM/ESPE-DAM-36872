import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../model/push_notice.dart';

class PushService {
  Future<FirebaseMessaging>? _firebase;

  bool get supported => Platform.isAndroid;

  Future<FirebaseMessaging> _initialize() async {
    await Firebase.initializeApp();
    return FirebaseMessaging.instance;
  }

  Future<bool> authorize() async {
    try {
      final messaging = await (_firebase ??= _initialize());
      final permission = await messaging.requestPermission();
      return permission.authorizationStatus != AuthorizationStatus.denied;
    } on FirebaseException {
      _firebase = null;
      rethrow;
    }
  }

  Stream<PushNotice> get foregroundMessages =>
      FirebaseMessaging.onMessage.map(_notice);

  Stream<PushNotice> get openedMessages =>
      FirebaseMessaging.onMessageOpenedApp.map(_notice);

  // This server addresses messages to FCM registration tokens.
  // ignore: deprecated_member_use
  Stream<String> get tokenChanges => FirebaseMessaging.instance.onTokenRefresh;

  // ignore: deprecated_member_use
  Future<String?> getToken() => FirebaseMessaging.instance.getToken();

  Future<PushNotice?> initialNotice() async {
    final message = await FirebaseMessaging.instance.getInitialMessage();
    return message == null ? null : _notice(message);
  }

  PushNotice _notice(RemoteMessage message) => PushNotice(
    messageId: message.messageId,
    title: message.notification?.title,
    body: message.notification?.body,
    orderId: message.data['order_id']?.toString(),
  );
}
