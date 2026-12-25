import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecoalert/data/datasources/remote/geocoding_api.dart';
import 'package:ecoalert/domain/entities/failure.dart';
import 'package:ecoalert/domain/entities/place.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.status, this.body);

  final int status;
  final Object body;
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    request = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

(GeocodingApi, _Adapter) build(int status, Object body) {
  final adapter = _Adapter(status, body);
  final dio = Dio(BaseOptions(baseUrl: 'https://ejemplo.test'))
    ..httpClientAdapter = adapter;
  return (GeocodingApi(dio: dio), adapter);
}

void main() {
  test('obtiene la vía y el sector de unas coordenadas', () async {
    final (api, adapter) = build(200, {
      'name': '',
      'address': {'road': 'Av. General Rumiñahui', 'suburb': 'San Rafael'},
    });
    final place = await api.reverse(quito);
    expect(place.name, 'Av. General Rumiñahui');
    expect(place.sector, 'San Rafael');
    expect(adapter.request!.path, '/reverse');
    expect(adapter.request!.queryParameters['lat'], quito.latitude);
  });

  test('recorta los nombres que el servidor no aceptaría', () async {
    final (api, _) = build(200, {
      'name': 'n' * 300,
      'address': {'suburb': 's' * 300},
    });
    final place = await api.reverse(quito);
    expect(place.name, hasLength(200));
    expect(place.sector, hasLength(120));
  });

  test('usa las coordenadas cuando no hay dirección', () async {
    final (api, _) = build(200, {'error': 'Unable to geocode'});
    final place = await api.reverse(quito);
    expect(place.name, contains('-0.1807'));
    expect(place.sector, Place.unknownSector);
  });

  test('traduce los errores del servicio', () {
    final (api, _) = build(500, {});
    expect(api.reverse(quito), throwsA(isA<NetworkFailure>()));
  });

  test('la búsqueda sin resultados devuelve null', () async {
    final (api, _) = build(200, <Object>[]);
    expect(await api.search('Nada'), isNull);
  });
}
