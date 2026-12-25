import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/config/server_config.dart';
import '../../../domain/entities/failure.dart';
import '../../../domain/entities/report.dart';

/// Cliente del servidor de EcoAlert: fotografías y entrega de avisos.
///
/// Un rechazo definitivo lanza [Failure]; una falla pasajera, [NetworkFailure].
class ServerApi {
  ServerApi(this._token, {Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: ServerConfig.baseUrl,
              connectTimeout: const Duration(seconds: 10),
              sendTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(seconds: 20),
            ),
          );

  /// Entrega el token de la sesión de Firebase, que el servidor verifica.
  final Future<String?> Function() _token;
  final Dio _dio;

  static const _rejected = {400, 403, 413, 415};

  static String _path(Report report) => '/fotos/${report.userId}/${report.id}';

  Future<void> uploadPhoto(Report report, Uint8List photo) =>
      _send('PUT', _path(report), body: photo);

  /// Devuelve `null` si el servidor no tiene la foto.
  Future<Uint8List?> photo(Report report) async {
    final response = await _send('GET', _path(report));
    final bytes = response.data;
    return response.statusCode == 404 || bytes == null
        ? null
        : Uint8List.fromList(bytes);
  }

  /// Pide al servidor que entregue los avisos pendientes.
  Future<void> requestNotices() => _send('POST', '/avisos');

  Future<Response<List<int>>> _send(
    String method,
    String path, {
    Uint8List? body,
  }) async {
    final String? token;
    try {
      token = await _token();
    } on Exception {
      throw const NetworkFailure();
    }
    try {
      return await _dio.request<List<int>>(
        path,
        data: body == null ? null : Stream.value(body),
        options: Options(
          method: method,
          responseType: ResponseType.bytes,
          contentType: body == null ? null : 'image/jpeg',
          headers: {
            'Authorization': 'Bearer $token',
            if (body != null) Headers.contentLengthHeader: body.length,
          },
          validateStatus: (status) =>
              status != null &&
              (status < 300 || (method == 'GET' && status == 404)),
        ),
      );
    } on DioException catch (error) {
      if (_rejected.contains(error.response?.statusCode)) {
        throw const Failure('El servidor rechazó la foto del reporte.');
      }
      throw const NetworkFailure();
    }
  }
}
