import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'package:path/path.dart' as p;

import '../../domain/entities/failure.dart';
import '../../domain/entities/geo_location.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/report.dart';
import '../../domain/entities/report_status.dart';
import '../../domain/repositories/report_repository.dart';
import '../datasources/device/photo_compressor.dart';
import '../datasources/local/report_local_data_source.dart';
import '../datasources/remote/report_remote_data_source.dart';
import '../datasources/remote/server_api.dart';

/// Coordina Firestore y el servidor de fotos con la cola de envíos de SQLite.
class ReportRepositoryImpl implements ReportRepository {
  ReportRepositoryImpl({
    required this._remote,
    required this._server,
    required this._local,
    required this.photoDirectory,
    required this.photoCache,
    this.compressor = const PhotoCompressor(),
    Future<bool> Function()? isOnline,
    this.describePlace,
    this.timeout = const Duration(seconds: 20),
  }) : _isOnline = isOnline ?? _alwaysOnline;

  final ReportRemoteDataSource _remote;
  final ServerApi _server;
  final ReportLocalDataSource _local;

  /// Fotos de los reportes por enviar.
  final Directory photoDirectory;

  /// Fotos descargadas. El sistema puede vaciarla.
  final Directory photoCache;
  final PhotoCompressor compressor;
  final Duration timeout;
  final Future<bool> Function() _isOnline;

  /// Busca la dirección de los reportes que se crearon sin conexión.
  final Future<Place> Function(GeoLocation location)? describePlace;

  final _queueChanges = StreamController<void>.broadcast();
  final _photos = <String, Uint8List>{};
  final _deliveries = <String, Future<bool>>{};
  Future<int>? _syncing;

  static Future<bool> _alwaysOnline() async => true;

  @override
  String newId() => _remote.newId();

  @override
  Stream<List<Report>> watchReports(String userId) {
    late final StreamController<List<Report>> controller;
    StreamSubscription<List<Report>>? remote;
    StreamSubscription<void>? queue;
    var latest = const <Report>[];

    Future<void> emit() async {
      final pending = await _local.pending(userId: userId);
      if (controller.isClosed) return;
      final waiting = {for (final report in pending) report.id};
      controller.add([
        ...pending,
        ...latest.where((report) => !waiting.contains(report.id)),
      ]);
    }

    controller = StreamController<List<Report>>(
      onListen: () async {
        latest = await _local.cached();
        await emit();
        if (controller.isClosed) return;
        queue = _queueChanges.stream.listen((_) => emit());
        remote = _remote.watch().listen(
          (reports) async {
            latest = reports;
            await emit();
            await _local.replaceCache(reports);
          },
          onError: (Object _) {
            controller.addError(
              const Failure('No se pudieron actualizar los reportes.'),
            );
          },
        );
      },
      onCancel: () async {
        await remote?.cancel();
        await queue?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }

  @override
  Future<bool> submit(Report report) async {
    // La cámara escribe en una carpeta temporal que el sistema puede vaciar.
    final photo = await compressor.compress(report.localPhotoPath!);
    await photoDirectory.create(recursive: true);
    final file = File(p.join(photoDirectory.path, '${report.id}.jpg'));
    await file.writeAsBytes(photo, flush: true);
    final stored = Report(
      id: report.id,
      userId: report.userId,
      placeName: report.placeName,
      sector: report.sector,
      location: report.location,
      level: report.level,
      categories: report.categories,
      status: report.status,
      createdAt: report.createdAt,
      updatedAt: report.updatedAt,
      description: report.description,
      localPhotoPath: file.path,
      confidence: report.confidence,
      history: report.history,
      isSynced: false,
    );
    await _local.enqueue(stored);
    _queueChanges.add(null);
    try {
      return await _deliver(stored);
    } on Failure {
      // El formulario conserva los datos para corregirlos y enviar de nuevo.
      await _remove(stored);
      rethrow;
    }
  }

  @override
  Future<int> syncPending(String userId) =>
      _syncing ??= _sync(userId).whenComplete(() => _syncing = null);

  Future<int> _sync(String userId) async {
    var delivered = 0;
    for (final report in await _local.pending(userId: userId)) {
      try {
        if (!await _deliver(report)) break;
        delivered++;
      } on Failure {
        // Un reporte rechazado no detiene a los demás.
        if (report.isRejected) continue;
        await _local.markRejected(report);
        _queueChanges.add(null);
      }
    }
    return delivered;
  }

  @override
  Future<void> discard(Report report) async {
    // Un envío en curso termina antes, para no dejarlo a medias.
    try {
      await _deliveries[report.id];
    } on Failure {
      // Se descarta de todos modos.
    }
    await _remove(report);
  }

  Future<void> _remove(Report report) async {
    await _local.dequeue(report.id);
    _queueChanges.add(null);
    final file = File(report.localPhotoPath!);
    if (await file.exists()) await file.delete();
  }

  /// Envía un reporte de la cola. Repetir el envío no lo duplica.
  Future<bool> _deliver(Report report) =>
      _deliveries[report.id] ??= _send(report).whenComplete(() {
        // Sin llaves devolvería el propio futuro y se esperaría a sí mismo.
        _deliveries.remove(report.id);
      });

  Future<bool> _send(Report report) async {
    if (!await _isOnline()) return false;
    try {
      if (!await _remote.exists(report.id).timeout(timeout)) {
        final photo = await File(report.localPhotoPath!).readAsBytes();
        // La foto va primero: un reporte publicado siempre tiene la suya.
        await _server.uploadPhoto(report, photo);
        await _remote.create(await _located(report)).timeout(timeout);
        await _keepPhoto(report.id, photo);
      }
    } on TimeoutException {
      return false;
    } on NetworkFailure {
      return false;
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        throw const Failure('El servidor rechazó el reporte.');
      }
      return false;
    } on FileSystemException {
      throw const Failure('La foto del reporte ya no está en el teléfono.');
    }
    await _remove(report);
    unawaited(_requestNotices());
    return true;
  }

  /// Si falla, el servidor atiende los avisos en su revisión periódica.
  Future<void> _requestNotices() async {
    try {
      await _server.requestNotices();
    } on Failure {
      // El reporte o el cambio ya están guardados.
    }
  }

  Future<Report> _located(Report report) async {
    final describe = describePlace;
    if (describe == null || report.sector != Place.unknownSector) return report;
    final place = await describe(report.location);
    return report.copyWith(placeName: place.name, sector: place.sector);
  }

  @override
  Future<Uint8List?> loadPhoto(Report report) async {
    final known = _photos[report.id];
    if (known != null) return known;
    if (!report.isSynced && report.localPhotoPath != null) {
      final file = File(report.localPhotoPath!);
      if (await file.exists()) return file.readAsBytes();
    }
    final saved = _cached(report.id);
    if (await saved.exists()) {
      return _remember(report.id, await saved.readAsBytes());
    }
    try {
      final photo = await _server.photo(report);
      if (photo != null) await _keepPhoto(report.id, photo);
      return photo;
    } on Failure {
      return null;
    }
  }

  File _cached(String id) => File(p.join(photoCache.path, '$id.jpg'));

  Uint8List _remember(String id, Uint8List photo) {
    if (_photos.length >= 40) _photos.remove(_photos.keys.first);
    return _photos[id] = photo;
  }

  /// Las fotos no cambian: se descargan una sola vez.
  Future<void> _keepPhoto(String id, Uint8List photo) async {
    _remember(id, photo);
    try {
      await photoCache.create(recursive: true);
      // El cambio de nombre evita dejar una foto a medias.
      final part = File('${_cached(id).path}.tmp');
      await part.writeAsBytes(photo, flush: true);
      await part.rename(_cached(id).path);
    } on FileSystemException {
      // Sin espacio, la foto se descarga otra vez cuando haga falta.
    }
  }

  @override
  Future<void> changeStatus({
    required Report report,
    required ReportStatus status,
    required String note,
  }) async {
    if (!await _isOnline()) throw const NetworkFailure();
    final change = StatusChange(status: status, at: DateTime.now(), note: note);
    try {
      await _remote.changeStatus(report, change).timeout(timeout);
      unawaited(_requestNotices());
    } on TimeoutException {
      throw const NetworkFailure();
    } on FirebaseException catch (error) {
      throw Failure(
        error.code == 'permission-denied'
            ? 'Tu cuenta no puede cambiar este reporte.'
            : 'No se pudo cambiar el estado. Intenta de nuevo.',
      );
    }
  }
}
