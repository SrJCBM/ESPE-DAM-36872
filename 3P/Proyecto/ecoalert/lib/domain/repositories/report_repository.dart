import 'dart:typed_data';

import '../entities/report.dart';
import '../entities/report_status.dart';

abstract interface class ReportRepository {
  /// Reportes remotos junto con los que [userId] tiene por enviar.
  Stream<List<Report>> watchReports(String userId);

  String newId();

  /// Fotografía del reporte, o `null` si no está disponible.
  Future<Uint8List?> loadPhoto(Report report);

  /// Guarda el reporte y lo envía si hay conexión.
  ///
  /// Devuelve `true` si llegó al servidor y `false` si quedó en cola.
  Future<bool> submit(Report report);

  /// Envía los reportes en cola y devuelve cuántos se entregaron.
  Future<int> syncPending(String userId);

  /// Retira del dispositivo un reporte que no se ha enviado.
  Future<void> discard(Report report);

  Future<void> changeStatus({
    required Report report,
    required ReportStatus status,
    required String note,
  });
}
