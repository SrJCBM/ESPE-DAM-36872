package ec.espe.info_internacional_exc2;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.os.Handler;
import android.os.Looper;
import android.widget.RemoteViews;
import android.widget.Toast;
import java.io.IOException;

/** Todos los widgets reflejan la selección global guardada. */
public class InternationalWidget extends AppWidgetProvider {
    public static final String REFRESH = "ec.espe.info_internacional_exc2.REFRESH";
    private static final java.util.concurrent.atomic.AtomicBoolean UPDATING = new java.util.concurrent.atomic.AtomicBoolean();

    @Override public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        if (REFRESH.equals(action) || AppWidgetManager.ACTION_APPWIDGET_UPDATE.equals(action)) {
            renderAll(context);
            if (!UPDATING.compareAndSet(false, true)) return;
            PendingResult result = goAsync();
            Context app = context.getApplicationContext();
            new Thread(() -> {
                WeatherRepository repository = new WeatherRepository(app);
                City city = repository.selected();
                try {
                    repository.setStatus(city, app.getString(R.string.loading));
                    renderAll(app);
                    repository.fetch(city);
                } catch (IOException error) {
                    repository.setStatus(city, error.getMessage());
                    if (REFRESH.equals(action)) {
                        new Handler(Looper.getMainLooper()).post(() ->
                                Toast.makeText(app, error.getMessage(), Toast.LENGTH_LONG).show());
                    }
                } finally {
                    renderAll(app);
                    UPDATING.set(false);
                    result.finish();
                }
            }, "widget-weather").start();
        } else super.onReceive(context, intent);
    }
    @Override public void onUpdate(Context context, AppWidgetManager manager, int[] ids) { renderAll(context); }

    @Override public void onAppWidgetOptionsChanged(Context context, AppWidgetManager manager,
            int appWidgetId, android.os.Bundle options) {
        renderAll(context);
    }

    public static void renderAll(Context context) {
        AppWidgetManager manager = AppWidgetManager.getInstance(context);
        int[] ids = manager.getAppWidgetIds(new ComponentName(context, InternationalWidget.class));
        WeatherRepository repository = new WeatherRepository(context);
        City city = repository.selected();
        WeatherData data = repository.cached(city);
        for (int id : ids) {
            RemoteViews views = new RemoteViews(context.getPackageName(), R.layout.widget_international);
            views.setInt(R.id.widget_card, "setBackgroundResource",
                    data != null && !data.isDay ? R.drawable.widget_background_night : R.drawable.widget_background);
            views.setImageViewResource(R.id.widget_icon, WeatherIcons.forWeather(data));
            views.setTextViewText(R.id.widget_country, city.country);
            views.setTextViewText(R.id.widget_city, city.name);
            views.setTextViewText(R.id.widget_temperature, data == null ? "— °C" : data.temperatureText());
            views.setTextViewText(R.id.widget_condition, data == null ? context.getString(R.string.no_weather) : WeatherData.description(data.code));
            String zone = data == null ? city.zone : data.zone;
            views.setString(R.id.widget_clock, "setTimeZone", zone);
            views.setTextViewText(R.id.widget_zone, zone + " · " + WeatherData.utcOffsetText(zone));
            views.setTextViewText(R.id.widget_feels_like, context.getString(R.string.widget_feels_like,
                    data == null ? "—" : data.compactApparentTempText()));
            views.setTextViewText(R.id.widget_humidity, context.getString(R.string.widget_humidity,
                    data == null ? "—" : data.humidityText()));
            views.setTextViewText(R.id.widget_wind, context.getString(R.string.widget_wind,
                    data == null ? "—" : data.windSpeedText()));
            views.setContentDescription(R.id.widget_feels_like, context.getString(R.string.feels_like_label)
                    + ": " + (data == null ? "—" : data.apparentTempText()));
            views.setContentDescription(R.id.widget_humidity, context.getString(R.string.humidity_label)
                    + ": " + (data == null ? "—" : data.humidityText()));
            views.setContentDescription(R.id.widget_wind, context.getString(R.string.wind_label)
                    + ": " + (data == null ? "—" : data.windSpeedText()));
            String status = repository.status(city);
            String shortStatus;
            if (status.equals(context.getString(R.string.loading))) {
                shortStatus = context.getString(R.string.widget_loading);
            } else if (!status.isEmpty()) {
                boolean offline = status.toLowerCase(java.util.Locale.ROOT).contains("conexión");
                shortStatus = context.getString(offline
                        ? (data == null ? R.string.widget_offline : R.string.widget_offline_cached)
                        : (data == null ? R.string.widget_error : R.string.widget_error_cached));
            } else {
                shortStatus = data == null ? context.getString(R.string.widget_updated_placeholder)
                        : context.getString(R.string.widget_updated, data.updatedTimeText());
            }
            views.setTextViewText(R.id.widget_status, shortStatus);
            views.setContentDescription(R.id.widget_status, status.isEmpty() && data != null
                    ? context.getString(R.string.updated, data.updatedAtText()) : status);
            int flags = PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE;
            Intent refresh = new Intent(context, InternationalWidget.class).setAction(REFRESH);
            views.setOnClickPendingIntent(R.id.widget_refresh, PendingIntent.getBroadcast(context, id, refresh, flags));
            Intent open = new Intent(context, MainActivity.class).setFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
            PendingIntent openIntent = PendingIntent.getActivity(context, id, open, flags);
            views.setOnClickPendingIntent(R.id.widget_open, openIntent);
            views.setOnClickPendingIntent(R.id.widget_card, openIntent);
            manager.updateAppWidget(id, views);
        }
    }
}
