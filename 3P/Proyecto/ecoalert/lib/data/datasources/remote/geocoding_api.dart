import 'package:dio/dio.dart';

import '../../../domain/entities/failure.dart';
import '../../../domain/entities/geo_location.dart';
import '../../../domain/entities/place.dart';

/// Cliente de la API REST de Nominatim (OpenStreetMap).
class GeocodingApi {
  GeocodingApi({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://nominatim.openstreetmap.org',
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
              headers: {
                'User-Agent': 'EcoAlert/1.0 (ec.edu.espe.ecoalert)',
                'Accept-Language': 'es',
              },
            ),
          );

  final Dio _dio;

  Future<Place> reverse(GeoLocation location) async {
    final data = await _get('/reverse', {
      'lat': location.latitude,
      'lon': location.longitude,
      'zoom': 18,
    });
    if (data is! Map<String, dynamic> || data['error'] != null) {
      return Place.unnamed(location);
    }
    return parse(data, location);
  }

  Future<Place?> search(String query) async {
    final data = await _get('/search', {
      'q': query,
      'limit': 1,
      'countrycodes': 'ec',
      'addressdetails': 1,
    });
    if (data is! List || data.isEmpty) return null;
    final first = data.first as Map<String, dynamic>;
    return parse(
      first,
      GeoLocation(
        latitude: double.parse(first['lat'] as String),
        longitude: double.parse(first['lon'] as String),
      ),
    );
  }

  /// Límites de las reglas de Firestore.
  static const _maxName = 200, _maxSector = 120;

  static String _clip(String value, int max) =>
      value.length > max ? value.substring(0, max) : value;

  static Place parse(Map<String, dynamic> data, GeoLocation location) {
    final address = data['address'] as Map<String, dynamic>? ?? const {};
    String? first(List<String> keys) {
      for (final key in keys) {
        final value = address[key] as String?;
        if (value != null && value.trim().isNotEmpty) return value.trim();
      }
      return null;
    }

    final fallback = Place.unnamed(location);
    final ownName = (data['name'] as String?)?.trim() ?? '';
    return Place(
      name: _clip(
        (ownName.isNotEmpty ? ownName : null) ??
            first(['amenity', 'leisure', 'road', 'pedestrian', 'footway']) ??
            fallback.name,
        _maxName,
      ),
      sector: _clip(
        first([
              'neighbourhood',
              'quarter',
              'suburb',
              'city_district',
              'village',
              'town',
              'city',
              'county',
            ]) ??
            fallback.sector,
        _maxSector,
      ),
      location: location,
    );
  }

  Future<Object?> _get(String path, Map<String, Object> query) async {
    try {
      final response = await _dio.get<Object?>(
        path,
        queryParameters: {...query, 'format': 'jsonv2'},
      );
      return response.data;
    } on DioException {
      throw const NetworkFailure(
        'No se pudo consultar la dirección. Revisa tu conexión.',
      );
    }
  }
}
