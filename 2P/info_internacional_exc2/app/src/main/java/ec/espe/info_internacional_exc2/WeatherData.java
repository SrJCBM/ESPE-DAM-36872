package ec.espe.info_internacional_exc2;

import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;
import java.util.TimeZone;

public final class WeatherData {
    public final double temperature;
    public final double apparentTemperature;
    public final int humidity;
    public final double windSpeed;
    public final int code;
    public final String zone;
    public final long fetchedAt;
    public final boolean isDay;

    WeatherData(double temperature, int code, String zone, long fetchedAt) {
        this(temperature, Double.NaN, -1, Double.NaN, code, zone, fetchedAt, true);
    }

    WeatherData(double temperature, int code, String zone, long fetchedAt, boolean isDay) {
        this(temperature, Double.NaN, -1, Double.NaN, code, zone, fetchedAt, isDay);
    }

    WeatherData(double temperature, double apparentTemperature, int humidity, double windSpeed,
                int code, String zone, long fetchedAt, boolean isDay) {
        this.temperature = temperature;
        this.apparentTemperature = apparentTemperature;
        this.humidity = humidity;
        this.windSpeed = windSpeed;
        this.code = code;
        this.zone = zone;
        this.fetchedAt = fetchedAt;
        this.isDay = isDay;
    }

    public String temperatureText() { return String.format(Locale.getDefault(), "%.1f °C", temperature); }

    public String apparentTempText() {
        return Double.isNaN(apparentTemperature)
                ? "—"
                : String.format(Locale.getDefault(), "%.1f °C", apparentTemperature);
    }

    public String humidityText() {
        return humidity < 0 ? "—" : String.format(Locale.getDefault(), "%d %%", humidity);
    }

    public String windSpeedText() {
        return Double.isNaN(windSpeed)
                ? "—"
                : String.format(Locale.getDefault(), "%.0f km/h", windSpeed);
    }

    /** La caché antigua puede tener temperatura sin las métricas añadidas después. */
    public boolean hasCompleteMetrics() {
        return Double.isFinite(apparentTemperature) && humidity >= 0 && humidity <= 100
                && Double.isFinite(windSpeed) && windSpeed >= 0;
    }

    public String updatedTimeText() {
        SimpleDateFormat format = new SimpleDateFormat("HH:mm", Locale.getDefault());
        format.setTimeZone(TimeZone.getTimeZone(zone));
        return format.format(new Date(fetchedAt));
    }

    public String compactApparentTempText() {
        return Double.isFinite(apparentTemperature)
                ? String.format(Locale.getDefault(), "%.0f°", apparentTemperature) : "—";
    }

    public String updatedAtText() {
        SimpleDateFormat format = new SimpleDateFormat("dd/MM HH:mm", Locale.getDefault());
        format.setTimeZone(TimeZone.getTimeZone(zone));
        return format.format(new Date(fetchedAt));
    }

    public static String utcOffsetText(String zone) {
        SimpleDateFormat offset = new SimpleDateFormat("'UTC' XXX", Locale.getDefault());
        offset.setTimeZone(TimeZone.getTimeZone(zone));
        return offset.format(new Date());
    }

    public static String description(int code) {
        switch (code) {
            case 0: return "Cielo despejado";
            case 1: return "Mayormente despejado";
            case 2: return "Parcialmente nublado";
            case 3: return "Cielo cubierto";
            case 45: case 48: return "Niebla";
            case 51: case 53: case 55: return "Llovizna";
            case 56: case 57: return "Llovizna helada";
            case 61: return "Lluvia ligera";
            case 63: return "Lluvia moderada";
            case 65: return "Lluvia intensa";
            case 66: case 67: return "Lluvia helada";
            case 71: case 73: case 75: case 77: return "Nieve";
            case 80: case 81: case 82: return "Chubascos";
            case 85: case 86: return "Chubascos de nieve";
            case 95: case 97: return "Tormenta eléctrica";
            case 96: case 99: return "Tormenta con granizo";
            default: return "Condición no disponible";
        }
    }
}
