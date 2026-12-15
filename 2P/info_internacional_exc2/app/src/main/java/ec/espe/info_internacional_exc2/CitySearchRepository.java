package ec.espe.info_internacional_exc2;

import android.content.Context;
import android.content.SharedPreferences;
import android.net.ConnectivityManager;
import android.net.NetworkCapabilities;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLEncoder;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;

/** Geocodificación de ciudades por país y caché de búsquedas recientes. */
public final class CitySearchRepository {
    public static final class Result {
        public final List<City> cities;
        public final boolean offline;
        Result(List<City> cities, boolean offline) { this.cities = cities; this.offline = offline; }
    }
    interface Request { String get(String address) throws IOException; }
    private final Request fetcher;
    private final Context context;
    private final SharedPreferences preferences;

    public CitySearchRepository(Context context) { this(context, null, "city_search"); }

    /** Cliente y preferencias aislados para pruebas deterministas de la caché. */
    CitySearchRepository(Context context, Request fetcher) { this(context, fetcher, "city_search_tests"); }

    private CitySearchRepository(Context context, Request fetcher, String storageName) {
        this.fetcher = fetcher == null ? this::request : fetcher;
        this.context = context.getApplicationContext();
        preferences = this.context.getSharedPreferences(storageName, Context.MODE_PRIVATE);
    }

    public void remember(City city) {
        ArrayList<City> recent = new ArrayList<>();
        recent.add(city);
        for (City item : decode(preferences.getString("recent", "[]"))) {
            if (!item.key().equals(city.key()) && recent.size() < 20) recent.add(item);
        }
        preferences.edit().putString("recent", encode(recent)).apply();
    }

    public List<City> recent(String countryCode) {
        ArrayList<City> found = new ArrayList<>();
        for (City item : decode(preferences.getString("recent", "[]"))) {
            if (item.countryCode.equals(countryCode)) found.add(item);
        }
        return found;
    }

    public Result search(Country country, String text) throws IOException {
        String query = text.trim();
        if (query.length() < 3) return new Result(Collections.emptyList(), false);
        String cacheKey = "query:" + country.code + ":" + SearchText.normalize(query);
        try {
            String json = fetcher.get("https://geocoding-api.open-meteo.com/v1/search?name="
                    + URLEncoder.encode(query, "UTF-8") + "&countryCode=" + country.code
                    + "&count=10&language=es&format=json");
            List<City> found = parseResponse(json, country);
            // Límite de 20 consultas guardadas para no acumular cada prefijo escrito.
            JSONArray order = new JSONArray(preferences.getString("query_order", "[]"));
            ArrayList<String> keys = new ArrayList<>();
            keys.add(cacheKey);
            for (int i = 0; i < order.length(); i++) if (!cacheKey.equals(order.getString(i))) keys.add(order.getString(i));
            SharedPreferences.Editor editor = preferences.edit().putString(cacheKey, encode(found));
            while (keys.size() > 20) editor.remove(keys.remove(keys.size() - 1));
            editor.putString("query_order", new JSONArray(keys).toString()).apply();
            return new Result(found, false);
        } catch (IOException | JSONException error) {
            LinkedHashMap<String, City> cached = new LinkedHashMap<>();
            for (City item : decode(preferences.getString(cacheKey, "[]"))) cached.put(item.key(), item);
            for (City item : recent(country.code)) {
                if (SearchText.normalize(item.name).startsWith(SearchText.normalize(query))) cached.put(item.key(), item);
            }
            if (!cached.isEmpty()) return new Result(new ArrayList<>(cached.values()), true);
            throw new IOException("No se pudieron buscar ciudades. Revisa tu conexión e inténtalo de nuevo.", error);
        }
    }

    static List<City> parseResponse(String body, Country country) throws JSONException {
        JSONArray results = new JSONObject(body).optJSONArray("results");
        LinkedHashMap<String, City> found = new LinkedHashMap<>();
        if (results == null) return new ArrayList<>();
        for (int i = 0; i < results.length(); i++) {
            JSONObject item = results.getJSONObject(i);
            if (!country.code.equalsIgnoreCase(item.optString("country_code"))) continue;
            String feature = item.optString("feature_code", "PPL");
            if (!feature.startsWith("PPL")) continue;
            try {
                City city = new City(item.optLong("id", 0), country.code, item.getString("name"),
                        item.optString("admin1", ""), item.getDouble("latitude"), item.getDouble("longitude"),
                        item.getString("timezone"));
                found.put(city.key(), city);
            } catch (JSONException | IllegalArgumentException ignored) { /* Omitir ubicaciones incompletas. */ }
        }
        return new ArrayList<>(found.values());
    }

    private String request(String address) throws IOException {
        ConnectivityManager manager = (ConnectivityManager) context.getSystemService(Context.CONNECTIVITY_SERVICE);
        NetworkCapabilities network = manager == null ? null : manager.getNetworkCapabilities(manager.getActiveNetwork());
        if (network == null || !network.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)) {
            throw new IOException("Sin conexión a internet");
        }
        HttpURLConnection connection = (HttpURLConnection) new URL(address).openConnection();
        try {
            connection.setConnectTimeout(3500);
            connection.setReadTimeout(3500);
            connection.setRequestProperty("Accept", "application/json");
            if (connection.getResponseCode() != 200) throw new IOException("El buscador de ciudades no está disponible");
            try (InputStream input = connection.getInputStream(); ByteArrayOutputStream output = new ByteArrayOutputStream()) {
                byte[] buffer = new byte[4096];
                int count;
                while ((count = input.read(buffer)) != -1) {
                    output.write(buffer, 0, count);
                    if (output.size() > 1048576) throw new IOException("Respuesta de búsqueda demasiado grande");
                }
                return output.toString("UTF-8");
            }
        } finally { connection.disconnect(); }
    }

    private static String encode(List<City> cities) {
        JSONArray array = new JSONArray();
        for (City city : cities) {
            try { array.put(city.toJson()); }
            catch (JSONException error) { throw new IllegalArgumentException(error); }
        }
        return array.toString();
    }
    private static List<City> decode(String text) {
        ArrayList<City> cities = new ArrayList<>();
        try {
            JSONArray array = new JSONArray(text);
            for (int i = 0; i < array.length(); i++) {
                try { cities.add(City.fromJson(array.getJSONObject(i))); }
                catch (JSONException | IllegalArgumentException ignored) { /* Caché dañada parcial. */ }
            }
        } catch (JSONException ignored) { /* Caché vacía. */ }
        return cities;
    }
}
