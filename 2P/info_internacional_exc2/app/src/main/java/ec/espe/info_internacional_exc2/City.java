package ec.espe.info_internacional_exc2;

import org.json.JSONException;
import org.json.JSONObject;
import java.util.Arrays;
import java.util.TimeZone;

/** Ciudad obtenida de geocodificación; se persiste completa para el widget y el modo sin red. */
public final class City {
    public final long id;
    public final String countryCode, country, name, region, zone;
    public final double latitude, longitude;

    City(long id, String countryCode, String name, String region,
         double latitude, double longitude, String zone) {
        if (name.trim().isEmpty() || !Double.isFinite(latitude) || !Double.isFinite(longitude)
                || latitude < -90 || latitude > 90 || longitude < -180 || longitude > 180
                || !Arrays.asList(TimeZone.getAvailableIDs()).contains(zone)) {
            throw new IllegalArgumentException("Ubicación incompleta o inválida");
        }
        this.id = id;
        this.countryCode = Country.byCode(countryCode).code;
        this.country = Country.byCode(countryCode).name;
        this.name = name;
        this.region = region;
        this.latitude = latitude;
        this.longitude = longitude;
        this.zone = zone;
    }

    public String key() {
        return countryCode + "/" + (id > 0 ? Long.toString(id) : name + "@" + latitude + "," + longitude);
    }
    @Override public String toString() {
        return region.isEmpty() || region.equals(name) ? name : name + " · " + region;
    }

    public JSONObject toJson() throws JSONException {
        return new JSONObject().put("id", id).put("countryCode", countryCode).put("name", name)
                .put("region", region).put("latitude", latitude).put("longitude", longitude).put("zone", zone);
    }

    public static City fromJson(JSONObject json) throws JSONException {
        return new City(json.optLong("id", 0), json.getString("countryCode"), json.getString("name"),
                json.optString("region", ""), json.getDouble("latitude"), json.getDouble("longitude"),
                json.getString("zone"));
    }

    public static City initial() {
        return new City(0, "EC", "Quito", "", -0.1807, -78.4678, "America/Guayaquil");
    }
}
