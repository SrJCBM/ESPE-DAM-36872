package ec.espe.rutacampus.model;

public record GeoPoint(double latitude, double longitude) {
    public double distanceTo(GeoPoint other) {
        double lat = Math.toRadians(other.latitude - latitude);
        double lon = Math.toRadians(other.longitude - longitude);
        double a = Math.pow(Math.sin(lat / 2), 2)
                + Math.cos(Math.toRadians(latitude)) * Math.cos(Math.toRadians(other.latitude))
                * Math.pow(Math.sin(lon / 2), 2);
        return 12_742_000 * Math.asin(Math.sqrt(Math.min(1, a)));
    }

    public GeoPoint interpolate(GeoPoint other, double fraction) {
        return new GeoPoint(latitude + (other.latitude - latitude) * fraction,
                longitude + (other.longitude - longitude) * fraction);
    }
}
