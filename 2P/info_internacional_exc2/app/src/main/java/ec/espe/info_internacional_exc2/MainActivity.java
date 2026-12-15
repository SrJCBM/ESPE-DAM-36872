package ec.espe.info_internacional_exc2;

import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.content.SharedPreferences;
import android.os.Bundle;
import android.view.View;
import android.widget.*;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import com.google.android.material.button.MaterialButton;
import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.snackbar.Snackbar;
import com.google.android.material.textfield.MaterialAutoCompleteTextView;
import java.io.IOException;
import java.util.*;

public class MainActivity extends AppCompatActivity {
    private WeatherRepository repository;
    private MaterialAutoCompleteTextView country, city;
    private boolean loading;
    private final SharedPreferences.OnSharedPreferenceChangeListener listener = (prefs, key) -> render();

    @Override protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);
        ViewCompat.setOnApplyWindowInsetsListener(findViewById(R.id.main), (view, insets) -> {
            Insets bars = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            view.setPadding(bars.left, bars.top, bars.right, bars.bottom);
            return insets;
        });
        repository = new WeatherRepository(this);
        country = findViewById(R.id.country_input);
        city = findViewById(R.id.city_input);
        LinkedHashSet<String> countries = new LinkedHashSet<>();
        for (City item : City.ALL) countries.add(item.country);
        country.setAdapter(adapter(new ArrayList<>(countries)));
        country.setText(repository.selected().country, false);
        populateCities(repository.selected().country);
        country.setOnItemClickListener((parent, view, position, id) -> {
            String selectedCountry = (String) parent.getItemAtPosition(position);
            populateCities(selectedCountry);
            selectCity((City) city.getAdapter().getItem(0));
        });
        city.setOnItemClickListener((parent, view, position, id) ->
                selectCity((City) parent.getItemAtPosition(position)));
        // El texto escrito sirve para buscar; solo una opción del catálogo se guarda.
        country.setOnFocusChangeListener((view, focused) -> {
            if (!focused) country.setText(repository.selected().country, false);
        });
        city.setOnFocusChangeListener((view, focused) -> {
            if (!focused) city.setText(repository.selected().name, false);
        });
        findViewById(R.id.refresh_button).setOnClickListener(view -> refresh());
        findViewById(R.id.pin_button).setOnClickListener(view -> {
            AppWidgetManager manager = AppWidgetManager.getInstance(this);
            if (android.os.Build.VERSION.SDK_INT >= 26 && manager.isRequestPinAppWidgetSupported()) {
                manager.requestPinAppWidget(new ComponentName(this, InternationalWidget.class), null, null);
            } else {
                new MaterialAlertDialogBuilder(this)
                        .setTitle(R.string.pin_dialog_title)
                        .setMessage(R.string.pin_help)
                        .setPositiveButton(R.string.pin_dialog_ok, null)
                        .show();
            }
        });
        findViewById(R.id.main).requestFocus();
        render();
        if (repository.needsRefresh(repository.selected())) refresh();
    }

    private <T> ArrayAdapter<T> adapter(List<T> values) {
        return new ArrayAdapter<>(this, R.layout.dropdown_item, values);
    }

    private void populateCities(String selectedCountry) {
        ArrayList<City> cities = new ArrayList<>();
        City selected = null;
        for (City item : City.ALL) if (item.country.equals(selectedCountry)) {
            cities.add(item);
            if (item.key().equals(repository.selected().key())) selected = item;
        }
        city.setAdapter(adapter(cities));
        city.setText((selected == null ? cities.get(0) : selected).name, false);
    }

    private void selectCity(City selected) {
        boolean changed = !selected.key().equals(repository.selected().key());
        repository.select(selected);
        country.setText(selected.country, false);
        city.setText(selected.name, false);
        country.clearFocus();
        city.clearFocus();
        findViewById(R.id.main).requestFocus();
        android.view.inputmethod.InputMethodManager keyboard =
                (android.view.inputmethod.InputMethodManager) getSystemService(INPUT_METHOD_SERVICE);
        if (keyboard != null) keyboard.hideSoftInputFromWindow(city.getWindowToken(), 0);
        render();
        // Req. 7–8: la selección se refleja al instante, antes de terminar la petición REST.
        InternationalWidget.renderAll(this);
        if (changed || repository.needsRefresh(selected)) refresh();
    }

    private void refresh() {
        if (loading) return;
        City selected = repository.selected();
        loading = true;
        render();
        WeatherRepository.EXECUTOR.execute(() -> {
            String errorMessage = null;
            try { repository.fetch(selected); }
            catch (IOException error) {
                errorMessage = error.getMessage();
                repository.setStatus(selected, errorMessage);
            }
            InternationalWidget.renderAll(getApplicationContext());
            final String finalError = errorMessage;
            runOnUiThread(() -> {
                if (isDestroyed()) return;
                loading = false;
                render();
                if (finalError != null && selected.key().equals(repository.selected().key())) {
                    Snackbar.make(findViewById(R.id.main), finalError, Snackbar.LENGTH_LONG)
                            .setBackgroundTint(0xFF703D24)
                            .setTextColor(0xFFFFF5EB)
                            .setActionTextColor(0xFFFFD28A)
                            .setAction(R.string.retry, v -> refresh())
                            .show();
                }
                if (!selected.key().equals(repository.selected().key())) refresh();
            });
        });
    }
    private void render() {
        if (repository == null || isDestroyed()) return;
        City selected = repository.selected();
        WeatherData data = repository.cached(selected);
        findViewById(R.id.weather_card).setBackgroundResource(
                data != null && !data.isDay ? R.drawable.weather_background_night : R.drawable.weather_background);
        text(R.id.place_country, selected.country);
        text(R.id.place_city, selected.name);
        text(R.id.temperature, data == null ? "— °C" : data.temperatureText());
        text(R.id.condition, data == null ? getString(R.string.no_weather) : WeatherData.description(data.code));
        text(R.id.feels_like, data == null ? "—" : data.apparentTempText());
        text(R.id.humidity, data == null ? "—" : data.humidityText());
        text(R.id.wind, data == null ? "—" : data.windSpeedText());
        ((ImageView) findViewById(R.id.weather_icon)).setImageResource(WeatherIcons.forWeather(data));
        String zone = data == null ? selected.zone : data.zone;
        ((TextClock) findViewById(R.id.local_clock)).setTimeZone(zone);
        ((TextClock) findViewById(R.id.local_date)).setTimeZone(zone);
        text(R.id.timezone, zone);
        text(R.id.utc_offset, WeatherData.utcOffsetText(zone));
        String status = repository.status(selected);
        boolean querying = loading || status.equals(getString(R.string.loading));
        if (querying) status = getString(R.string.loading);
        else if (!status.isEmpty() && data != null) status += " " + getString(R.string.cached_notice);
        else if (status.isEmpty()) status = data == null ? getString(R.string.tap_refresh) : getString(R.string.updated,
                data.updatedAtText());
        text(R.id.status, status);
        findViewById(R.id.status).setAccessibilityLiveRegion(View.ACCESSIBILITY_LIVE_REGION_POLITE);
        MaterialButton refreshButton = findViewById(R.id.refresh_button);
        refreshButton.setEnabled(!querying);
        refreshButton.setText(querying ? R.string.refreshing_weather : R.string.refresh_weather);
        findViewById(R.id.progress).setVisibility(querying ? View.VISIBLE : View.GONE);
    }
    private void text(int id, String value) { ((TextView) findViewById(id)).setText(value); }
    @Override protected void onStart() {
        super.onStart();
        getSharedPreferences("international_weather", MODE_PRIVATE).registerOnSharedPreferenceChangeListener(listener);
        render();
    }
    @Override protected void onStop() {
        getSharedPreferences("international_weather", MODE_PRIVATE).unregisterOnSharedPreferenceChangeListener(listener);
        super.onStop();
    }
}
