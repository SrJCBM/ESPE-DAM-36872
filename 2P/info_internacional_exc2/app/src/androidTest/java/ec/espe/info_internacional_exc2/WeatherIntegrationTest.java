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
            repository.select(City.ALL[18]);
            assertEquals("Japón/Tokio", new WeatherRepository(context).selected().key());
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
        City city = City.ALL[21];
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
}
