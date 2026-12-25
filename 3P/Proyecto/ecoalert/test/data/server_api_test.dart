import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecoalert/data/datasources/remote/server_api.dart';
import 'package:ecoalert/domain/entities/failure.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.status, this.body);

  final int status;
  final List<int> body;
  RequestOptions? request;
  Uint8List? sent;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    request = options;
    final chunks = await stream?.toList() ?? const [];
    sent = Uint8List.fromList([for (final chunk in chunks) ...chunk]);
    return ResponseBody.fromBytes(body, status);
  }

  @override
  void close({bool force = false}) {}
}

(ServerApi, _Adapter) build(
  int status, {
  List<int> body = const [],
  Future<String?> Function()? token,
}) {
  final adapter = _Adapter(status, body);
  final dio = Dio(BaseOptions(baseUrl: 'https://servidor.test'))
    ..httpClientAdapter = adapter;
  return (ServerApi(token ?? () async => 'sesion', dio: dio), adapter);
}

void main() {
  final photo = Uint8List.fromList([0xff, 0xd8, 0xff, 1]);

  test('sube la foto con la sesión del autor', () async {
    final (api, adapter) = build(204);
    await api.uploadPhoto(buildReport(), photo);
    expect(adapter.request!.method, 'PUT');
    expect(adapter.request!.path, '/fotos/ana/r1');
    expect(adapter.request!.headers['Authorization'], 'Bearer sesion');
    expect(adapter.sent, photo);
  });

  test('distingue un rechazo de una falla pasajera', () async {
    for (final status in [400, 403, 413, 415]) {
      await expectLater(
        build(status).$1.uploadPhoto(buildReport(), photo),
        throwsA(allOf(isA<Failure>(), isNot(isA<NetworkFailure>()))),
        reason: '$status',
      );
    }
    for (final status in [401, 402, 429, 500, 503]) {
      await expectLater(
        build(status).$1.uploadPhoto(buildReport(), photo),
        throwsA(isA<NetworkFailure>()),
        reason: '$status',
      );
    }
  });

  test('descarga la foto, o null si no existe', () async {
    expect(await build(200, body: photo).$1.photo(buildReport()), photo);
    expect(await build(404).$1.photo(buildReport()), isNull);
  });

  test('sin poder renovar la sesión lo trata como falta de conexión', () {
    final (api, _) = build(200, token: () => Future.error(Exception('red')));
    expect(api.requestNotices(), throwsA(isA<NetworkFailure>()));
  });
}
