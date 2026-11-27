package ec.espe.rutacampus.view;

import android.Manifest;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.location.Location;
import android.net.Uri;
import android.os.Bundle;
import android.provider.Settings;
import android.view.View;
import android.widget.LinearLayout;
import android.widget.TextView;

import androidx.activity.EdgeToEdge;
import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.lifecycle.ViewModelProvider;

import com.google.android.material.bottomnavigation.BottomNavigationView;
import com.google.android.material.button.MaterialButton;
import com.google.android.material.snackbar.Snackbar;

import ec.espe.rutacampus.R;
import ec.espe.rutacampus.data.GpsTracker;
import ec.espe.rutacampus.model.Campus;
import ec.espe.rutacampus.model.GeoPoint;
import ec.espe.rutacampus.viewmodel.RouteViewModel;
import ec.espe.rutacampus.viewmodel.RouteViewModel.GpsAccess;
import ec.espe.rutacampus.viewmodel.RouteViewModel.UiState;

import java.util.Locale;

public final class MainActivity extends AppCompatActivity implements GpsTracker.Events {
    private final ActivityResultLauncher<String[]> permissions =
            registerForActivityResult(new ActivityResultContracts.RequestMultiplePermissions(), result -> {
                if (this.resumed) {
                    connectGps();
                }
            });

    private RouteViewModel viewModel;
    private GpsTracker gps;
    private boolean resumed;
    private boolean gpsListening;
    private BottomNavigationView navigation;
    private CampusMapView map;
    private TextView status, destination, distance, position, placesHint;
    private MaterialButton routeAction, locationAction;

    @Override protected void onCreate(Bundle savedState) {
        super.onCreate(savedState);
        EdgeToEdge.enable(this);
        setContentView(R.layout.activity_main);
        View root = findViewById(R.id.root);
        ViewCompat.setOnApplyWindowInsetsListener(root, (view, window) -> {
            Insets insets = window.getInsets(WindowInsetsCompat.Type.systemBars()
                    | WindowInsetsCompat.Type.displayCutout());
            view.setPadding(insets.left, insets.top, insets.right, insets.bottom);
            return WindowInsetsCompat.CONSUMED;
        });

        navigation = findViewById(R.id.navigation);
        map = findViewById(R.id.campus_map);
        status = findViewById(R.id.map_status);
        destination = findViewById(R.id.destination);
        distance = findViewById(R.id.distance);
        position = findViewById(R.id.position);
        placesHint = findViewById(R.id.places_hint);
        routeAction = findViewById(R.id.route_action);
        locationAction = findViewById(R.id.location_action);
        viewModel = new ViewModelProvider(this).get(RouteViewModel.class);
        gps = new GpsTracker(this, this);
        navigation.setOnItemSelectedListener(item -> showPage(item.getItemId()));
        findViewById(R.id.open_places).setOnClickListener(view -> open(R.id.nav_places));
        routeAction.setOnClickListener(view -> viewModel.startOrCancelRoute());
        locationAction.setOnClickListener(view -> fixLocationAccess());

        Campus campus = viewModel.campus();
        if (campus != null) {
            ((CampusMapView) findViewById(R.id.home_map)).setCampus(campus);
            map.setCampus(campus);
            createPlaceRows(campus);
        }
        open(savedState == null ? R.id.nav_home : savedState.getInt("tab", R.id.nav_home));
        viewModel.uiState().observe(this, this::render);
    }

    @Override protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        out.putInt("tab", navigation.getSelectedItemId());
    }

    @Override protected void onResume() {
        super.onResume();
        resumed = true;
        connectGps();
    }

    @Override protected void onPause() {
        resumed = false;
        gps.stop();
        gpsListening = false;
        viewModel.invalidateFix();
        super.onPause();
    }

    private void connectGps() {
        if (hasPrecisePermission()) {
            gpsListening = gps.start();
        } else {
            gps.stop();
            gpsListening = false;
        }
        viewModel.updateGpsAccess(gpsAccess());
    }

    private GpsAccess gpsAccess() {
        if (!gps.available()) {
            return GpsAccess.UNAVAILABLE;
        }
        if (!hasPrecisePermission()) {
            return GpsAccess.PERMISSION_REQUIRED;
        }
        if (!gps.enabled()) {
            return GpsAccess.DISABLED;
        }
        return gpsListening ? GpsAccess.READY : GpsAccess.ERROR;
    }

    @Override public void onProviderChanged() {
        if (resumed) {
            viewModel.updateGpsAccess(gpsAccess());
        }
    }

    @Override public void onFix(Location fix) {
        if (resumed && gpsAccess() == GpsAccess.READY) {
            viewModel.onFix(new GeoPoint(fix.getLatitude(), fix.getLongitude()),
                    fix.hasAccuracy() ? fix.getAccuracy() : 0, fix.getElapsedRealtimeNanos());
        }
    }

    private void createPlaceRows(Campus campus) {
        LinearLayout rows = findViewById(R.id.place_list);
        for (Campus.Place place : campus.places()) {
            View row = getLayoutInflater().inflate(R.layout.place_row, rows, false);
            ((TextView) row.findViewById(R.id.place_name)).setText(place.name());
            ((TextView) row.findViewById(R.id.place_detail)).setText(place.detail());
            row.setOnClickListener(view -> {
                if (!viewModel.selectDestination(place)) {
                    Snackbar.make(navigation, "Cancela la ruta activa para cambiar el destino.",
                            Snackbar.LENGTH_SHORT).setAnchorView(navigation).show();
                    return;
                }
                open(R.id.nav_map);
            });
            rows.addView(row);
        }
    }

    private void open(int tab) {
        navigation.setSelectedItemId(tab);
        showPage(tab);
    }

    private boolean showPage(int tab) {
        findViewById(R.id.page_home).setVisibility(tab == R.id.nav_home ? View.VISIBLE : View.GONE);
        findViewById(R.id.page_map).setVisibility(tab == R.id.nav_map ? View.VISIBLE : View.GONE);
        findViewById(R.id.page_places).setVisibility(tab == R.id.nav_places ? View.VISIBLE : View.GONE);
        return true;
    }

    private void fixLocationAccess() {
        if (!hasPrecisePermission()) {
            boolean requested = getSharedPreferences("controller.MainActivity", MODE_PRIVATE).getBoolean("requested_location", false);
            if (requested && !shouldShowRequestPermissionRationale(Manifest.permission.ACCESS_FINE_LOCATION)
                    && checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION)
                        != PackageManager.PERMISSION_GRANTED) {
                startActivity(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.fromParts("package", getPackageName(), null)));
                return;
            }
            if (checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION)
                    == PackageManager.PERMISSION_GRANTED) {
                startActivity(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.fromParts("package", getPackageName(), null)));
                return;
            }
            getSharedPreferences("controller.MainActivity", MODE_PRIVATE).edit().putBoolean("requested_location", true).apply();
            permissions.launch(new String[]{Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION});
        } else if (!gps.enabled()) {
            startActivity(new Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS));
        } else {
            connectGps();
        }
    }

    private boolean hasPrecisePermission() {
        return checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED;
    }

    private void render(UiState state) {
        boolean active = state.active();
        Campus.Place place = state.destination();
        GeoPoint current = state.position();
        float accuracy = state.accuracy();
        map.update(current, accuracy, place, active ? state.route() : null);
        destination.setText(place == null ? "Sin destino seleccionado" : place.name());
        if (state.status() == RouteViewModel.Status.ARRIVED) {
            distance.setText(R.string.map_zero_distance);
        } else if (state.route() != null) {
            distance.setText(String.format(Locale.US, "Distancia por senderos: %d m",
                    Math.round(state.route().meters())));
        } else if (state.straightLineMeters() != null) {
            distance.setText(String.format(Locale.US, "Distancia en línea recta: %d m",
                    Math.round(state.straightLineMeters())));
        } else {
            distance.setText(R.string.map_no_distance);
        }
        position.setText(current == null ? "Ubicación actual: —"
                : String.format(Locale.US, "Ubicación actual: %.5f, %.5f · %s", current.latitude(),
                        current.longitude(), accuracy > 0
                                ? String.format(Locale.US, "±%.0f m", accuracy) : "sin precisión"));
        routeAction.setText(active ? "Cancelar ruta" : "Iniciar ruta");
        routeAction.setEnabled(active || state.canStart());
        placesHint.setText(active ? "Hay una ruta activa. Cancélala en Mapa para cambiar el destino."
                : "Elige un destino del campus.");
        renderStatus(state);
    }

    private void renderStatus(UiState state) {
        String message = switch (state.status()) {
            case MAP_UNAVAILABLE -> "El plano del campus no está disponible.";
            case ARRIVED -> "Destino alcanzado";
            case NO_GPS -> "Este equipo no dispone de GPS.";
            case PERMISSION_REQUIRED -> "Se necesita acceso a ubicación precisa.";
            case GPS_DISABLED -> "GPS desactivado. Activa la ubicación del teléfono.";
            case GPS_ERROR -> "No se pudo acceder al GPS.";
            case SEARCHING -> "Buscando señal GPS. Espera al aire libre.";
            case LOW_ACCURACY -> "Señal GPS imprecisa. Espera una precisión de 20 m o mejor.";
            case SELECT_DESTINATION -> "Ubicación disponible. Elige un destino en Lugares.";
            case OUTSIDE_COVERAGE -> "Fuera de los senderos registrados. Acércate a un sendero del plano.";
            case ACTIVE -> "Ruta activa. Sigue la línea verde.";
            case CANCELED -> "Ruta cancelada";
            case READY -> "Listo para iniciar la ruta.";
        };
        String action = switch (state.status()) {
            case PERMISSION_REQUIRED -> "Permitir ubicación";
            case GPS_DISABLED -> "Abrir ajustes de ubicación";
            case GPS_ERROR -> "Reintentar ubicación";
            default -> null;
        };
        status.setText(state.active() && state.route() == null ? "Ruta en pausa. " + message : message);
        locationAction.setVisibility(action == null ? View.GONE : View.VISIBLE);
        locationAction.setText(action);
    }
}
