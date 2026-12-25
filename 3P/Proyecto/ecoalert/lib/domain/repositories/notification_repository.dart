import '../entities/app_notification.dart';

abstract interface class NotificationRepository {
  Stream<List<AppNotification>> watch(String userId);

  /// Pide permiso, registra el dispositivo y empieza a recibir avisos.
  Future<void> register(String userId);

  /// Retira el dispositivo para que no reciba avisos de otra cuenta.
  Future<void> unregister(String userId);

  Future<void> markAsRead(String userId, String notificationId);

  /// Identificadores de los reportes cuyos avisos toca el usuario.
  Stream<String> get openedReports;
}
