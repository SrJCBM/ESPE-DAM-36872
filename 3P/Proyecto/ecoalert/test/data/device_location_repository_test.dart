import 'package:dio/dio.dart';
import 'package:ecoalert/data/datasources/remote/geocoding_api.dart';
import 'package:ecoalert/data/repositories/device_location_repository.dart';
import 'package:ecoalert/domain/entities/failure.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

class _Gps extends GeolocatorPlatform {
  _Gps(this.error);

  final Object error;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) =>
      Future.error(error);
}

void main() {
  test('explica los fallos del GPS durante la lectura', () async {
    for (final error in [
      const LocationServiceDisabledException(),
      const PermissionDeniedException('denegado'),
      PlatformException(code: 'ERROR'),
    ]) {
      GeolocatorPlatform.instance = _Gps(error);
      final repository = DeviceLocationRepository(GeocodingApi(dio: Dio()));
      await expectLater(
        repository.currentLocation(),
        throwsA(isA<Failure>()),
        reason: '$error',
      );
    }
  });
}
