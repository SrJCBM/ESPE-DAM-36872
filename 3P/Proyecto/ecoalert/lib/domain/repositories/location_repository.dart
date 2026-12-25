import '../entities/geo_location.dart';
import '../entities/place.dart';

abstract interface class LocationRepository {
  Future<GeoLocation> currentLocation();

  /// Nombre y sector de unas coordenadas mediante la API REST de Nominatim.
  Future<Place> describe(GeoLocation location);

  Future<Place?> search(String query);

  Future<void> openSettings();
}
