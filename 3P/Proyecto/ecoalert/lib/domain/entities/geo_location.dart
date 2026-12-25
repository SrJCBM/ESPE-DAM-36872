import 'dart:math' as math;

/// Coordenadas geográficas con la precisión informada por el GPS.
class GeoLocation {
  const GeoLocation({
    required this.latitude,
    required this.longitude,
    this.accuracy = 0,
  });

  final double latitude;
  final double longitude;

  /// Radio de precisión en metros.
  final double accuracy;

  /// Distancia en metros según la fórmula de haversine.
  double distanceTo(GeoLocation other) {
    const earthRadius = 6371000.0;
    double radians(double degrees) => degrees * math.pi / 180;
    final dLat = radians(other.latitude - latitude);
    final dLng = radians(other.longitude - longitude);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(radians(latitude)) *
            math.cos(radians(other.latitude)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * earthRadius * math.asin(math.min(1, math.sqrt(a)));
  }

  String get formatted =>
      '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';

  @override
  bool operator ==(Object other) =>
      other is GeoLocation &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);
}
