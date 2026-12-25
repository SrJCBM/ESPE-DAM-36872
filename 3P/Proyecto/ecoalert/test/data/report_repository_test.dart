import 'dart:io';
import 'dart:typed_data';

import 'package:ecoalert/data/datasources/local/report_local_data_source.dart';
import 'package:ecoalert/data/datasources/remote/report_remote_data_source.dart';
import 'package:ecoalert/data/datasources/remote/server_api.dart';
import 'package:ecoalert/data/repositories/report_repository_impl.dart';
import 'package:ecoalert/domain/entities/failure.dart';
import 'package:ecoalert/domain/entities/place.dart';
import 'package:ecoalert/domain/entities/report.dart';
import 'package:ecoalert/domain/entities/report_status.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/fakes.dart';

/// Servidor que rechaza los envíos mientras [rejects] sea verdadero.
class _StrictRemote extends ReportRemoteDataSource {
  _StrictRemote(super._firestore);

  bool rejects = true;

  @override
  Future<void> create(Report report) => rejects
      ? Future.error(
          FirebaseException(plugin: 'firestore', code: 'permission-denied'),
        )
      : super.create(report);
}

/// Servidor de fotos y avisos en memoria.
class _FakeServer implements ServerApi {
  final photos = <String, Uint8List>{};
  Failure? failure;
  int notices = 0;
  int downloads = 0;

  @override
  Future<void> uploadPhoto(Report report, Uint8List photo) async {
    if (failure != null) throw failure!;
    photos['${report.userId}/${report.id}'] = photo;
  }

  @override
  Future<Uint8List?> photo(Report report) async {
    if (failure != null) throw failure!;
    downloads++;
    return photos['${report.userId}/${report.id}'];
  }

  @override
  Future<void> requestNotices() async {
    notices++;
    if (failure != null) throw failure!;
  }
}

void main() {
  late Directory directory;
  late FakeFirebaseFirestore firestore;
  late ReportLocalDataSource local;
  late _FakeServer server;
  late ReportRepositoryImpl repository;
  var online = true;

  Report draft(String id) {
    final photo = File('${directory.path}/$id-camara.jpg')
      ..writeAsBytesSync(img.encodeJpg(img.Image(width: 40, height: 30)));
    return buildReport(
      id: id,
      isSynced: false,
      localPhotoPath: photo.path,
      createdAt: DateTime(2026, 12, 20, 9, int.parse(id.substring(1))),
    );
  }

  setUpAll(sqfliteFfiInit);
  setUp(() async {
    online = true;
    directory = await Directory.systemTemp.createTemp('ecoalert');
    firestore = FakeFirebaseFirestore();
    server = _FakeServer();
    local = await ReportLocalDataSource.open(
      inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    repository = ReportRepositoryImpl(
      remote: ReportRemoteDataSource(firestore),
      server: server,
      local: local,
      photoCache: Directory('${directory.path}/fotos'),
      photoDirectory: Directory('${directory.path}/pendientes'),
      isOnline: () async => online,
      describePlace: (location) async => Place(
        name: 'Avenida de los Shyris',
        sector: 'La Carolina',
        location: location,
      ),
    );
  });
  tearDown(() async {
    await local.close();
    await directory.delete(recursive: true);
  });

  test('con conexión envía el reporte y su foto', () async {
    expect(await repository.submit(draft('r1')), isTrue);
    final saved = await firestore.doc('reports/r1').get();
    expect(saved['status'], 'pendiente');
    expect(server.photos.keys, ['ana/r1']);
    expect(server.notices, 1);
    expect(await local.pending(), isEmpty);
    expect(await repository.loadPhoto(buildReport()), isNotNull);
  });

  test('sin la foto en el servidor no publica el reporte', () async {
    server.failure = const NetworkFailure();
    expect(await repository.submit(draft('r1')), isFalse);
    expect((await firestore.doc('reports/r1').get()).exists, isFalse);
    expect(await local.pending(), hasLength(1));

    server.failure = null;
    expect(await repository.syncPending('ana'), 1);
    expect((await firestore.doc('reports/r1').get()).exists, isTrue);
  });

  test('una foto rechazada informa el error y no queda en cola', () async {
    server.failure = const Failure('La foto es demasiado grande.');
    await expectLater(repository.submit(draft('r1')), throwsA(isA<Failure>()));
    expect(await local.pending(), isEmpty);
  });

  test('descarga cada foto una vez y la conserva sin conexión', () async {
    server.photos['ana/r1'] = Uint8List.fromList([1, 2, 3]);
    expect(await repository.loadPhoto(buildReport()), [1, 2, 3]);

    // Otra apertura de la app, con la memoria vacía y sin red.
    server.failure = const NetworkFailure();
    final reopened = ReportRepositoryImpl(
      remote: ReportRemoteDataSource(firestore),
      server: server,
      local: local,
      photoDirectory: Directory('${directory.path}/pendientes'),
      photoCache: Directory('${directory.path}/fotos'),
    );
    expect(await reopened.loadPhoto(buildReport()), [1, 2, 3]);
    expect(await reopened.loadPhoto(buildReport(id: 'r2')), isNull);
    expect(server.downloads, 1);
  });

  test('un fallo al pedir los avisos no deshace el cambio', () async {
    await repository.submit(draft('r1'));
    server.failure = const NetworkFailure();
    await repository.changeStatus(
      report: buildReport(),
      status: ReportStatus.enAtencion,
      note: '',
    );
    await pumpEventQueue();
    expect(server.notices, 2);
    expect((await firestore.doc('reports/r1').get())['status'], 'enAtencion');
  });

  test('sin conexión guarda en SQLite y envía al recuperarla', () async {
    online = false;
    expect(await repository.submit(draft('r1')), isFalse);
    expect(await repository.submit(draft('r2')), isFalse);
    expect(await local.pending(), hasLength(2));
    expect(
      (await repository.watchReports('ana').first).first.isSynced,
      isFalse,
    );
    expect(await repository.syncPending('ana'), 0);

    online = true;
    expect(await repository.syncPending('otra'), 0);
    expect(await repository.syncPending('ana'), 2);
    expect(await repository.syncPending('ana'), 0);
    expect(await local.pending(), isEmpty);
    expect((await firestore.collection('reports').get()).docs, hasLength(2));
  });

  test('completa la dirección de un reporte creado sin conexión', () async {
    online = false;
    await repository.submit(
      draft('r1').copyWith(sector: Place.unknownSector, placeName: 'Ubicación'),
    );
    online = true;
    await repository.syncPending('ana');
    final saved = await firestore.doc('reports/r1').get();
    expect(saved['placeName'], 'Avenida de los Shyris');
    expect(saved['sector'], 'La Carolina');
  });

  test('conserva una copia local de los reportes remotos', () async {
    await repository.submit(draft('r1'));
    await repository
        .watchReports('ana')
        .firstWhere((items) => items.isNotEmpty);
    await pumpEventQueue();
    final cached = (await local.cached()).single;
    expect(cached.location, quito);
    expect(cached.categories, buildReport().categories);
    expect(cached.history.single.status, ReportStatus.pendiente);
  });

  test('el cambio de estado deja un aviso para el autor', () async {
    await repository.submit(draft('r1'));
    await repository.changeStatus(
      report: buildReport(),
      status: ReportStatus.enAtencion,
      note: 'Cuadrilla 4',
    );
    final report = await firestore.doc('reports/r1').get();
    expect(report['status'], 'enAtencion');
    expect(report['history'], hasLength(2));
    final notice = (await firestore.collection('users/ana/notifications').get())
        .docs
        .single;
    expect(notice['body'], 'Parque Central. Cuadrilla 4');
    expect(notice['reportId'], 'r1');
    expect(notice.data(), containsPair('pushedAt', null));
  });

  test('un reporte dañado no oculta los demás', () async {
    await repository.submit(draft('r1'));
    await firestore.doc('reports/roto').set({
      ...(await firestore.doc('reports/r1').get()).data()!,
      'updatedAt': 'ayer',
    });
    final reports = await repository
        .watchReports('ana')
        .firstWhere((items) => items.isNotEmpty);
    await pumpEventQueue();
    expect(reports.map((report) => report.id), ['r1']);
  });

  test('otra cuenta no ve los reportes por enviar', () async {
    online = false;
    await repository.submit(draft('r1'));
    expect(await repository.watchReports('ana').first, hasLength(1));
    expect(await repository.watchReports('otra').first, isEmpty);
  });

  group('Con un servidor que rechaza el reporte', () {
    late _StrictRemote remote;
    late Directory photos;

    setUp(() {
      remote = _StrictRemote(firestore);
      photos = Directory('${directory.path}/pendientes');
      repository = ReportRepositoryImpl(
        remote: remote,
        server: server,
        local: local,
        photoCache: Directory('${directory.path}/fotos'),
        photoDirectory: photos,
        isOnline: () async => online,
      );
    });

    test('al enviar informa el error y no lo deja en cola', () async {
      await expectLater(
        repository.submit(draft('r1')),
        throwsA(isA<Failure>()),
      );
      expect(await local.pending(), isEmpty);
      expect(photos.listSync(), isEmpty);
    });

    test('en la cola lo marca, y lo envía si después se acepta', () async {
      online = false;
      await repository.submit(draft('r1'));
      online = true;
      expect(await repository.syncPending('ana'), 0);
      expect((await local.pending()).single.isRejected, isTrue);

      remote.rejects = false;
      expect(await repository.syncPending('ana'), 1);
      expect(await local.pending(), isEmpty);
    });

    test('descartarlo borra el reporte y su foto', () async {
      online = false;
      await repository.submit(draft('r1'));
      await repository.discard((await local.pending()).single);
      expect(await local.pending(), isEmpty);
      expect(photos.listSync(), isEmpty);
    });
  });

  test('el cambio de estado exige conexión', () {
    online = false;
    expect(
      repository.changeStatus(
        report: buildReport(),
        status: ReportStatus.enAtencion,
        note: '',
      ),
      throwsA(isA<NetworkFailure>()),
    );
  });
}
