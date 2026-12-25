import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:geolocator/geolocator.dart';

import '../../domain/entities/failure.dart';
import '../../domain/entities/geo_location.dart';
import '../../domain/entities/place.dart';
import '../../domain/repositories/location_repository.dart';
import '../datasources/remote/geocoding_api.dart';

class DeviceLocationRepository implements LocationRepository {
  DeviceLocationRepository(this._api);

  final GeocodingApi _api;

  /// Dos pantallas pueden pedir la posición a la vez; comparten la lectura.
  Future<GeoLocation>? _current;

  @override
  Future<GeoLocation> currentLocation() =>
      _current ??= _read().whenComplete(() => _current = null);

  @override
  Future<Place> describe(GeoLocation location) async {
    try {
      return await _api.reverse(location);
    } on NetworkFailure {
      return Place.unnamed(location);
    }
  }

  @override
  Future<Place?> search(String query) => _api.search(query);

  @override
  Future<void> openSettings() => Geolocator.openAppSettings();

  static const _disabled = PermissionFailure(
    'Activa la ubicación del dispositivo.',
  );
  static const _denied = PermissionFailure(
    'EcoAlert necesita tu ubicación para situar el reporte.',
  );

  Future<GeoLocation> _read() async {
    if (!await Geolocator.isLocationServiceEnabled()) throw _disabled;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const PermissionFailure(
        'Permite la ubicación desde los ajustes de la aplicación.',
        openSettings: true,
      );
    }
    if (permission == LocationPermission.denied) throw _denied;
    try {
      return _map(
        await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 15),
          ),
        ),
      );
    } on TimeoutException {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return _map(last);
      throw const Failure('El GPS no respondió. Elige el punto en el mapa.');
    } on LocationServiceDisabledException {
      throw _disabled;
    } on PermissionDeniedException {
      throw _denied;
    } on PlatformException {
      throw const Failure('El GPS falló. Elige el punto en el mapa.');
    }
  }

  GeoLocation _map(Position position) => GeoLocation(
    latitude: position.latitude,
    longitude: position.longitude,
    accuracy: position.accuracy,
  );
}
