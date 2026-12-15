package ec.espe.info_internacional_exc2;

/** Iconografía vectorial compartida por la actividad y RemoteViews. */
public final class WeatherIcons {
    private WeatherIcons() { }

    public static int forWeather(WeatherData data) {
        if (data == null) return R.drawable.weather_unknown;
        switch (data.code) {
            case 0: case 1:
                return data.isDay ? R.drawable.weather_sun : R.drawable.weather_moon;
            case 2:
                return data.isDay ? R.drawable.weather_partly : R.drawable.weather_partly_night;
            case 3: return R.drawable.weather_cloud;
            case 45: case 48: return R.drawable.weather_fog;
            case 51: case 53: case 55: case 56: case 57:
            case 61: case 63: case 65: case 66: case 67:
            case 80: case 81: case 82: return R.drawable.weather_rain;
            case 71: case 73: case 75: case 77:
            case 85: case 86: return R.drawable.weather_snow;
            case 95: case 96: case 97: case 99: return R.drawable.weather_storm;
            default: return R.drawable.weather_unknown;
        }
    }
}
