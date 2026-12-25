import 'geo_location.dart';

/// Lugar legible asociado a unas coordenadas.
class Place {
  const Place({
    required this.name,
    required this.sector,
    required this.location,
  });

  /// Lugar sin nombre: se usa cuando no hay red para la geocodificación.
  factory Place.unnamed(GeoLocation location) => Place(
    name: 'Ubicación ${location.formatted}',
    sector: unknownSector,
    location: location,
  );

  static const unknownSector = 'Sector por confirmar';

  final String name;
  final String sector;
  final GeoLocation location;
}
