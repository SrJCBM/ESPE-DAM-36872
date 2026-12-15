package ec.espe.info_internacional_exc2;

import android.content.Context;
import android.widget.RemoteViews;
import android.widget.TextView;
import androidx.test.ext.junit.runners.AndroidJUnit4;
import androidx.test.platform.app.InstrumentationRegistry;
import org.junit.Test;
import org.junit.runner.RunWith;
import static org.junit.Assert.*;

@RunWith(AndroidJUnit4.class)
public class WeatherIntegrationTest {
    @Test public void selectedCitySurvivesNewRepository() {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        WeatherRepository repository = new WeatherRepository(context);
        City before = repository.selected();
        try {
            repository.select(new City(1850147, "JP", "Tokio", "Tokio", 35.6762, 139.6503, "Asia/Tokyo"));
            assertEquals("JP/1850147", new WeatherRepository(context).selected().key());
        } finally { repository.select(before); }
    }
    @Test public void widgetRemoteViewsInflateAndAcceptClockTimezone() {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        InstrumentationRegistry.getInstrumentation().runOnMainSync(() -> {
            RemoteViews views = new RemoteViews(context.getPackageName(), R.layout.widget_international);
            views.setTextViewText(R.id.widget_city, "Tokio");
            views.setString(R.id.widget_clock, "setTimeZone", "Asia/Tokyo");
            android.view.View rendered = views.apply(context, null);
            assertEquals("Tokio", ((TextView) rendered.findViewById(R.id.widget_city)).getText().toString());
        });
    }

    @Test public void legacyCacheRefreshesEvenWhenRecent() throws Exception {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        android.content.SharedPreferences prefs = context.getSharedPreferences("international_weather", Context.MODE_PRIVATE);
        City city = new City(999999999, "AU", "Ciudad de prueba", "", -31.9505, 115.8605, "Australia/Perth");
        String key = "weather:" + city.key();
        String before = prefs.getString(key, null);
        try {
            org.json.JSONObject json = new org.json.JSONObject();
            json.put("temperature", 12).put("code", 0).put("zone", city.zone)
                    .put("fetchedAt", System.currentTimeMillis()).put("isDay", true);
            prefs.edit().putString(key, json.toString()).commit();
            assertTrue(new WeatherRepository(context).needsRefresh(city));
            json.put("apparentTemperature", 11).put("humidity", 64).put("windSpeed", 3);
            prefs.edit().putString(key, json.toString()).commit();
            assertFalse(new WeatherRepository(context).needsRefresh(city));
        } finally {
            if (before == null) prefs.edit().remove(key).commit();
            else prefs.edit().putString(key, before).commit();
        }
    }

    @Test public void compactWidgetFitsAndKeepsUpdateTimeReadable() {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        InstrumentationRegistry.getInstrumentation().runOnMainSync(() -> {
            RemoteViews views = new RemoteViews(context.getPackageName(), R.layout.widget_international);
            views.setTextViewText(R.id.widget_city, "Quito");
            views.setTextViewText(R.id.widget_country, "Ecuador");
            views.setTextViewText(R.id.widget_temperature, "13.3 °C");
            views.setTextViewText(R.id.widget_condition, "Mayormente despejado");
            views.setTextViewText(R.id.widget_feels_like, "12°");
            views.setTextViewText(R.id.widget_humidity, "64 %");
            views.setTextViewText(R.id.widget_wind, "3 km/h");
            views.setTextViewText(R.id.widget_zone, "America/Guayaquil · UTC -05:00");
            views.setTextViewText(R.id.widget_status, "Act. 07:49");
            android.view.View rendered = views.apply(context, null);
            float density = context.getResources().getDisplayMetrics().density;
            int width = Math.round(250 * density);
            rendered.measure(android.view.View.MeasureSpec.makeMeasureSpec(width, android.view.View.MeasureSpec.EXACTLY),
                    android.view.View.MeasureSpec.makeMeasureSpec(0, android.view.View.MeasureSpec.UNSPECIFIED));
            rendered.layout(0, 0, width, rendered.getMeasuredHeight());
            assertTrue("La tarjeta no debe superar 170dp", rendered.findViewById(R.id.widget_card).getMeasuredHeight() <= 170 * density);
            TextView status = rendered.findViewById(R.id.widget_status);
            assertEquals("La hora de actualización debe verse completa", 0, status.getLayout().getEllipsisCount(0));
        });
    }

    private static final String GEOCODING_FIXTURE = "{\"results\":["
            + "{\"id\":3448439,\"name\":\"São Paulo\",\"country_code\":\"BR\",\"admin1\":\"Estado de São Paulo\",\"latitude\":-23.55,\"longitude\":-46.63,\"timezone\":\"America/Sao_Paulo\"},"
            + "{\"id\":3388241,\"name\":\"São Paulo\",\"country_code\":\"BR\",\"admin1\":\"Alagoas\",\"latitude\":-9.45,\"longitude\":-36.03,\"timezone\":\"America/Maceio\"},"
            + "{\"id\":111,\"name\":\"São Paulo\",\"country_code\":\"PT\",\"latitude\":38,\"longitude\":-9,\"timezone\":\"Europe/Lisbon\"}]}";

    @Test public void geocodingKeepsCountryAndDisambiguatesSameName() throws Exception {
        java.util.List<City> cities = CitySearchRepository.parseResponse(GEOCODING_FIXTURE, Country.byCode("BR"));
        assertEquals(2, cities.size());
        assertNotEquals(cities.get(0).key(), cities.get(1).key());
        assertNotEquals(cities.get(0).toString(), cities.get(1).toString());
        assertEquals("BR", cities.get(0).countryCode);
        assertTrue(CitySearchRepository.parseResponse("{}", Country.byCode("BR")).isEmpty());
    }

    @Test public void dynamicSelectionRestoresCoordinatesAndTimezone() {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        WeatherRepository repository = new WeatherRepository(context);
        City before = repository.selected();
        City brazil = new City(3448439, "BR", "São Paulo", "Estado de São Paulo", -23.55, -46.63, "America/Sao_Paulo");
        try {
            repository.select(brazil);
            City restored = new WeatherRepository(context).selected();
            assertEquals("BR/3448439", restored.key());
            assertEquals(-23.55, restored.latitude, 0.0001);
            assertEquals(-46.63, restored.longitude, 0.0001);
            assertEquals("America/Sao_Paulo", restored.zone);
            assertEquals("Estado de São Paulo", restored.region);
        } finally { repository.select(before); }
    }

    @Test public void legacySelectionAndWeatherMigrateWithoutLosingCache() throws Exception {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        android.content.SharedPreferences prefs = context.getSharedPreferences("international_weather", Context.MODE_PRIVATE);
        City lima = LegacySelection.restore("Perú/Lima");
        String[] keys = {"selected", "selected_city", "weather:Perú/Lima", "weather:" + lima.key(), "status:" + lima.key()};
        java.util.Map<String, String> before = new java.util.HashMap<>();
        for (String key : keys) before.put(key, prefs.getString(key, null));
        try {
            String weather = "{\"temperature\":22,\"code\":3,\"zone\":\"America/Lima\",\"fetchedAt\":123}";
            prefs.edit().remove("selected_city").putString("selected", "Perú/Lima")
                    .putString("weather:Perú/Lima", weather).commit();
            WeatherRepository repository = new WeatherRepository(context);
            City selected = repository.selected();
            assertEquals("Lima", selected.name);
            assertEquals("PE", selected.countryCode);
            assertEquals(22, repository.cached(selected).temperature, 0);
        } finally {
            android.content.SharedPreferences.Editor editor = prefs.edit();
            for (String key : keys) {
                if (before.get(key) == null) editor.remove(key); else editor.putString(key, before.get(key));
            }
            editor.commit();
        }
    }

    @Test public void citySearchCanReuseResultsWithoutNetwork() throws Exception {
        Context context = InstrumentationRegistry.getInstrumentation().getTargetContext();
        CitySearchRepository online = new CitySearchRepository(context, address -> GEOCODING_FIXTURE);
        Country brazil = Country.byCode("BR");
        assertEquals(2, online.search(brazil, "Sao Paulo").cities.size());
        CitySearchRepository offline = new CitySearchRepository(context, address -> { throw new java.io.IOException("Sin red"); });
        CitySearchRepository.Result restored = offline.search(brazil, "Sao Paulo");
        assertTrue(restored.offline);
        assertEquals(2, restored.cities.size());
    }

    @Test public void suggestionRowKeepsSelectionWhenResultsChange() throws Exception {
        android.app.Instrumentation instrumentation = InstrumentationRegistry.getInstrumentation();
        Context context = instrumentation.getTargetContext();
        WeatherRepository repository = new WeatherRepository(context);
        City before = repository.selected();
        java.util.List<City> cities = CitySearchRepository.parseResponse(GEOCODING_FIXTURE, Country.byCode("BR"));
        MainActivity activity = (MainActivity) instrumentation.startActivitySync(
                new android.content.Intent(context, MainActivity.class).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK));
        try {
            instrumentation.runOnMainSync(() -> {
                com.google.android.material.textfield.MaterialAutoCompleteTextView input = activity.findViewById(R.id.city_input);
                CitySuggestionsAdapter adapter = (CitySuggestionsAdapter) input.getAdapter();
                adapter.replace(cities);
                android.view.View selectedRow = adapter.getView(1, null, new android.widget.FrameLayout(activity));
                // AutoComplete cambia el texto antes de entregar onItemClick: reproducir ese orden.
                input.setText(cities.get(1).toString(), false);
                // Una respuesta pendiente puede cambiar la lista antes del toque: la fila conserva su ciudad.
                adapter.replace(java.util.Collections.emptyList());
                input.getOnItemClickListener().onItemClick(null, selectedRow, 1, 1);
            });
            assertEquals("BR/3388241", repository.selected().key());
        } finally {
            instrumentation.runOnMainSync(activity::finish);
            repository.select(before);
            InternationalWidget.renderAll(context);
        }
    }
}
