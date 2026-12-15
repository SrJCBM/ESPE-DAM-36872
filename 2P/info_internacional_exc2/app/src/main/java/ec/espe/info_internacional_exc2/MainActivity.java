package ec.espe.info_internacional_exc2;

import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.content.SharedPreferences;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.text.Editable;
import android.text.TextWatcher;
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
    private Country browsingCountry;
    private CitySearchRepository citySearch;
    private CitySuggestionsAdapter citySuggestions;
    private boolean settingCityText;
    private volatile int searchGeneration;
    private final Handler searchHandler = new Handler(Looper.getMainLooper());
    private final java.util.concurrent.ExecutorService searchExecutor = java.util.concurrent.Executors.newSingleThreadExecutor();
    private Runnable pendingSearch;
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
        citySearch = new CitySearchRepository(this);
        citySearch.remember(repository.selected());
        country.setAdapter(new CountryAdapter(this));
        country.setSelectAllOnFocus(true);
        city.setSelectAllOnFocus(true);
        citySuggestions = new CitySuggestionsAdapter(this);
        city.setAdapter(citySuggestions);
        city.post(() -> {
            int margin = Math.round(16 * getResources().getDisplayMetrics().density);
            int[] location = new int[2];
            city.getLocationOnScreen(location);
            city.setDropDownWidth(getResources().getDisplayMetrics().widthPixels - 2 * margin);
            city.setDropDownHorizontalOffset(margin - location[0]);
        });
        chooseCountry(Country.byCode(repository.selected().countryCode));
        country.setOnItemClickListener((parent, view, position, id) -> {
            chooseCountry((Country) parent.getItemAtPosition(position));
            city.requestFocus();
        });
        city.setOnItemClickListener((parent, view, position, id) -> {
            City selected = view != null && view.getTag() instanceof City ? (City) view.getTag()
                    : position >= 0 && position < citySuggestions.getCount() ? citySuggestions.getItem(position) : null;
            if (selected != null) selectCity(selected);
        });
        country.setOnFocusChangeListener((view, focused) -> {
            if (!focused) country.setText(browsingCountry.name, false);
        });
        city.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence value, int start, int count, int after) { }
            @Override public void onTextChanged(CharSequence value, int start, int before, int count) { }
            @Override public void afterTextChanged(Editable value) {
                if (!settingCityText && !city.isPerformingCompletion()) scheduleCitySearch();
            }
        });
        findViewById(R.id.city_search_status).setOnClickListener(view -> scheduleCitySearch());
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
        if (savedInstanceState != null) {
            try {
                chooseCountry(Country.byCode(savedInstanceState.getString("browse_country", repository.selected().countryCode)));
                String query = savedInstanceState.getString("city_query", repository.selected().name);
                setCityText(query);
                if (query.length() >= 3 && !query.equals(repository.selected().name)) scheduleCitySearch();
            } catch (IllegalArgumentException ignored) { /* Mantener la última selección válida. */ }
        }
        findViewById(R.id.main).requestFocus();
        render();
        if (repository.needsRefresh(repository.selected())) refresh();
    }

    private void setCityText(String value) {
        settingCityText = true;
        city.setText(value, false);
        settingCityText = false;
    }

    private void chooseCountry(Country selectedCountry) {
        cancelCitySearch();
        browsingCountry = selectedCountry;
        country.setText(selectedCountry.name, false);
        City saved = repository.selected();
        setCityText(saved.countryCode.equals(selectedCountry.code) ? saved.name : "");
        citySuggestions.replace(citySearch.recent(selectedCountry.code));
        searchStatus(getString(R.string.city_search_hint), false);
        render();
    }

    private void cancelCitySearch() {
        searchGeneration++;
        if (pendingSearch != null) searchHandler.removeCallbacks(pendingSearch);
    }

    /** Esperar 350 ms evita una petición por cada letra. Respuestas antiguas se descartan. */
    private void scheduleCitySearch() {
        cancelCitySearch();
        String query = city.getText().toString().trim();
        citySuggestions.replace(Collections.emptyList());
        if (query.length() < 3) {
            searchStatus(getString(R.string.city_search_hint), false);
            return;
        }
        int generation = searchGeneration;
        Country selectedCountry = browsingCountry;
        searchStatus(getString(R.string.city_search_loading), false);
        pendingSearch = () -> searchExecutor.execute(() -> {
            if (isDestroyed() || generation != searchGeneration) return;
            try {
                CitySearchRepository.Result result = citySearch.search(selectedCountry, query);
                runOnUiThread(() -> {
                    if (isDestroyed() || generation != searchGeneration) return;
                    citySuggestions.replace(result.cities);
                    searchStatus(result.offline ? getString(R.string.city_search_cached)
                            : result.cities.isEmpty() ? getString(R.string.city_search_empty)
                            : getResources().getQuantityString(R.plurals.city_search_results, result.cities.size(), result.cities.size()), result.offline);
                    if (city.hasFocus() && !result.cities.isEmpty()) city.showDropDown();
                });
            } catch (IOException error) {
                runOnUiThread(() -> {
                    if (isDestroyed() || generation != searchGeneration) return;
                    searchStatus(getString(R.string.city_search_error), true);
                    Snackbar.make(findViewById(R.id.main), error.getMessage(), Snackbar.LENGTH_LONG)
                            .setAction(R.string.retry, view -> scheduleCitySearch()).show();
                });
            }
        });
        searchHandler.postDelayed(pendingSearch, 350);
    }

    private void searchStatus(String message, boolean warning) {
        TextView status = findViewById(R.id.city_search_status);
        status.setText(message);
        status.setTextColor(warning ? 0xFF895023 : 0xFF52667B);
    }

    private void selectCity(City selected) {
        cancelCitySearch();
        boolean changed = !selected.key().equals(repository.selected().key());
        repository.select(selected);
        citySearch.remember(selected);
        browsingCountry = Country.byCode(selected.countryCode);
        country.setText(selected.country, false);
        setCityText(selected.name);
        country.setSelection(0);
        city.setSelection(0);
        city.clearFocus();
        findViewById(R.id.main).requestFocus();
        android.view.inputmethod.InputMethodManager keyboard =
                (android.view.inputmethod.InputMethodManager) getSystemService(INPUT_METHOD_SERVICE);
        if (keyboard != null) keyboard.hideSoftInputFromWindow(city.getWindowToken(), 0);
        searchStatus(getString(R.string.city_selected, selected.toString()), false);
        render();
        InternationalWidget.renderAll(this);
        if (changed || repository.needsRefresh(selected)) refresh();
    }

    private void refresh() {
        if (loading) return;
        City selected = repository.selected();
        if (!selected.countryCode.equals(browsingCountry.code)) return;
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
        boolean pendingDestination = browsingCountry != null && !selected.countryCode.equals(browsingCountry.code);
        findViewById(R.id.weather_card).setVisibility(pendingDestination ? View.GONE : View.VISIBLE);
        findViewById(R.id.status).setVisibility(pendingDestination ? View.GONE : View.VISIBLE);
        findViewById(R.id.pin_button).setEnabled(!pendingDestination);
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
        refreshButton.setEnabled(!querying && !pendingDestination);
        refreshButton.setText(pendingDestination ? R.string.choose_city : querying ? R.string.refreshing_weather : R.string.refresh_weather);
        findViewById(R.id.progress).setVisibility(querying && !pendingDestination ? View.VISIBLE : View.GONE);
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
    @Override protected void onSaveInstanceState(Bundle state) {
        state.putString("browse_country", browsingCountry.code);
        state.putString("city_query", city.getText().toString());
        super.onSaveInstanceState(state);
    }

    @Override protected void onDestroy() {
        cancelCitySearch();
        searchExecutor.shutdownNow();
        super.onDestroy();
    }
}
