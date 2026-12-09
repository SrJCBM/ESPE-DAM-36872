import 'dart:async';
import 'dart:convert';
import 'dart:io';

typedef Json = Map<String, dynamic>;

class Api {
  static const base = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8765',
  );
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  String? token;

  Future<Json> request(String method, String path, [Json? body]) async {
    try {
      final request = await client.openUrl(method, Uri.parse('$base$path'));
      if (token case final value?) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $value');
      }
      if (body != null) {
        final payload = utf8.encode(jsonEncode(body));
        request.headers.contentType = ContentType.json;
        request.contentLength = payload.length;
        request.add(payload);
      }
      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );
      final text = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 5));
      final data = jsonDecode(text) as Json;
      if (response.statusCode >= 400) {
        throw ApiException(
          data['error'] as String,
          status: response.statusCode,
        );
      }
      return data;
    } on IOException {
      throw const ApiException('No se pudo conectar con el servidor.');
    } on TimeoutException {
      throw const ApiException(
        'El servidor tardó en responder. Actualiza los pedidos.',
      );
    } on FormatException {
      throw const ApiException('El servidor devolvió una respuesta inválida.');
    }
  }
}

class ApiException implements Exception {
  const ApiException(this.message, {this.status});
  final String message;
  final int? status;
}
