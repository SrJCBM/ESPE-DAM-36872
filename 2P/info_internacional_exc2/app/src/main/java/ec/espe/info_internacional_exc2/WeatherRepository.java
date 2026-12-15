package ec.espe.info_internacional_exc2;

import android.content.Context;
import android.content.SharedPreferences;
import android.net.ConnectivityManager;
import android.net.NetworkCapabilities;
import org.json.JSONObject;
import org.json.JSONException;
import java.io.IOException;
import java.io.InputStream;
import java.io.ByteArrayOutputStream;
import java.net.URL;
import java.net.HttpURLConnection;
import java.net.SocketTimeoutException;
import java.util.TimeZone;
import java.util.Arrays;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public final class WeatherRepository {
    public static final ExecutorService EXECUTOR = Executors.newSingleThreadExecutor();
    private final Context context;
    private final SharedPreferences preferences;

    public WeatherRepository(Context context) {
        this.context = context.getApplicationContext();
        preferences = this.context.getSharedPreferences("international_weather", Context.MODE_PRIVATE);
    }

    public City selected() {
        String stored = preferences.getString("selected_city", null);
        if (stored != null) {
            try { return City.fromJson(new JSONObject(stored)); }
            catch (JSONException | IllegalArgumentException ignored) { /* Recuperar selección anterior. */ }
        }
        String oldKey = preferences.getString("selected", "Ecuador/Quito");
        City migrated = LegacySelection.restore(oldKey);
        SharedPreferences.Editor editor = preferences.edit();
        String oldWeather = preferences.getString("weather:" + oldKey, null);
        String oldStatus = preferences.getString("status:" + oldKey, null);
        if (oldWeather != null) editor.putString("weather:" + migrated.key(), oldWeather);
        if (oldStatus != null) editor.putString("status:" + migrated.key(), oldStatus);
        try { editor.putString("selected_city", migrated.toJson().toString()).putString("selected", migrated.key()).apply(); }
        catch (JSONException error) { throw new IllegalStateException(error); }
        return migrated;
    }

    public void select(City city) {
        try {
            preferences.edit().putString("selected_city", city.toJson().toString())
                    .putString("selected", city.key()).apply();
        } catch (JSONException error) { throw new IllegalArgumentException("Ciudad inválida", error); }
    }

    public WeatherData cached(City city) {
        String json = preferences.getString("weather:" + city.key(), null);
        if (json == null) return null;
        try {
            JSONObject value = new JSONObject(json);
            return new WeatherData(
                    value.getDouble("temperature"),
                    value.optDouble("apparentTemperature", Double.NaN),
                    value.optInt("humidity", -1),
                    value.optDouble("windSpeed", Double.NaN),
                    value.getInt("code"),
                    value.getString("zone"),
                    value.getLong("fetchedAt"),
                    value.optBoolean("isDay", true)
            );
        } catch (JSONException e) { return null; }
    }

    public boolean needsRefresh(City city) {
        WeatherData data = cached(city);
        return data == null || !data.hasCompleteMetrics()
                || System.currentTimeMillis() - data.fetchedAt >= 1800000;
    }

    public String status(City city) { return preferences.getString("status:" + city.key(), ""); }
    public void setStatus(City city, String status) {
        preferences.edit().putString("status:" + city.key(), status).apply();
    }

    /** Ejecutar fuera del hilo principal. Timeouts acotados para goAsync del widget. */
    public WeatherData fetch(City city) throws IOException {
        ConnectivityManager manager = (ConnectivityManager) context.getSystemService(Context.CONNECTIVITY_SERVICE);
        NetworkCapabilities caps = manager == null ? null : manager.getNetworkCapabilities(manager.getActiveNetwork());
        if (caps == null || !caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)) {
            throw new IOException("Sin conexión a internet. Activa Wi-Fi o datos y vuelve a actualizar.");
        }
        HttpURLConnection connection = null;
        try {
            URL url = new URL("https://api.open-meteo.com/v1/forecast?latitude=" + city.latitude
                    + "&longitude=" + city.longitude
                    + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day&timezone=auto&forecast_days=1");
            connection = (HttpURLConnection) url.openConnection();
            connection.setConnectTimeout(3500);
            connection.setReadTimeout(3500);
            connection.setRequestProperty("Accept", "application/json");
            if (connection.getResponseCode() != HttpURLConnection.HTTP_OK) {
                throw new IOException("El servicio meteorológico no está disponible. Inténtalo de nuevo.");
            }
            String body;
            try (InputStream input = connection.getInputStream(); ByteArrayOutputStream output = new ByteArrayOutputStream()) {
                byte[] buffer = new byte[4096];
                int length;
                while ((length = input.read(buffer)) != -1) output.write(buffer, 0, length);
                body = output.toString("UTF-8");
            }
            JSONObject root = new JSONObject(body);
            JSONObject current = root.getJSONObject("current");
            String zone = root.getString("timezone");
            if (!Arrays.asList(TimeZone.getAvailableIDs()).contains(zone)) zone = city.zone;
            WeatherData data = new WeatherData(
                    current.getDouble("temperature_2m"),
                    current.optDouble("apparent_temperature", Double.NaN),
                    current.optInt("relative_humidity_2m", -1),
                    current.optDouble("wind_speed_10m", Double.NaN),
                    current.getInt("weather_code"),
                    zone,
                    System.currentTimeMillis(),
                    current.getInt("is_day") == 1
            );
            if (!Double.isFinite(data.temperature)) throw new JSONException("Invalid temperature");
            JSONObject saved = new JSONObject();
            saved.put("temperature", data.temperature)
                    .put("code", data.code)
                    .put("zone", data.zone)
                    .put("fetchedAt", data.fetchedAt)
                    .put("isDay", data.isDay);
            if (Double.isFinite(data.apparentTemperature)) saved.put("apparentTemperature", data.apparentTemperature);
            if (data.humidity >= 0) saved.put("humidity", data.humidity);
            if (Double.isFinite(data.windSpeed)) saved.put("windSpeed", data.windSpeed);
            preferences.edit().putString("weather:" + city.key(), saved.toString())
                    .putString("status:" + city.key(), "").apply();
            return data;
        } catch (SocketTimeoutException e) {
            throw new IOException("La conexión tardó demasiado. Vuelve a actualizar.", e);
        } catch (JSONException e) {
            throw new IOException("El servicio devolvió datos incompletos. Inténtalo de nuevo.", e);
        } catch (IOException e) {
            if (e.getMessage() != null && e.getMessage().startsWith("El servicio")) throw e;
            throw new IOException("No se pudo consultar el clima. Revisa tu conexión e inténtalo de nuevo.", e);
        } finally {
            if (connection != null) connection.disconnect();
        }
    }
}
