package ec.espe.rutacampus.viewmodel;

import android.app.Application;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.util.Log;

import androidx.lifecycle.AndroidViewModel;
import androidx.lifecycle.LiveData;
import androidx.lifecycle.MutableLiveData;
import androidx.lifecycle.SavedStateHandle;

import ec.espe.rutacampus.data.CampusRepository;
import ec.espe.rutacampus.model.Campus;
import ec.espe.rutacampus.model.GeoPoint;
import ec.espe.rutacampus.model.RoutePlanner;
import ec.espe.rutacampus.model.RouteSession;

import org.json.JSONException;

import java.io.IOException;

public final class RouteViewModel extends AndroidViewModel {
    private static final long MAX_FIX_AGE_MS = 25_000;
    private static final String DESTINATION = "destination";
    private static final String SESSION_STATE = "route";

    public enum GpsAccess { UNAVAILABLE, PERMISSION_REQUIRED, DISABLED, ERROR, READY }
    public enum Status {
        MAP_UNAVAILABLE, ARRIVED, NO_GPS, PERMISSION_REQUIRED, GPS_DISABLED, GPS_ERROR,
        SEARCHING, LOW_ACCURACY, SELECT_DESTINATION, OUTSIDE_COVERAGE, ACTIVE, CANCELED, READY
    }

    public record UiState(Campus.Place destination, GeoPoint position, float accuracy,
                          RoutePlanner.Route route, Double straightLineMeters,
                          boolean active, boolean canStart, Status status) {}

    private final SavedStateHandle savedState;
    private final Campus campus;
    private final RoutePlanner planner;
    private final RouteSession session = new RouteSession();
    private final MutableLiveData<UiState> uiState = new MutableLiveData<>();
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final Runnable expireFix = this::invalidateFix;

    private GpsAccess gpsAccess = GpsAccess.PERMISSION_REQUIRED;
    private GeoPoint position;
    private float accuracy;
    private RoutePlanner.Route candidate;

    public RouteViewModel(Application application, SavedStateHandle savedState) {
        super(application);
        this.savedState = savedState;
        campus = loadCampus(application);
        planner = campus == null ? null : new RoutePlanner(campus);

        Integer index = savedState.get(DESTINATION);
        String state = savedState.get(SESSION_STATE);
        if (campus != null && index != null && index >= 0 && index < campus.places().size()) {
            session.restore(campus.places().get(index),
                    state == null ? RouteSession.State.READY : RouteSession.State.valueOf(state));
        }
        publish();
    }

    public LiveData<UiState> uiState() { return uiState; }
    public Campus campus() { return campus; }

    public boolean selectDestination(Campus.Place place) {
        if (!session.select(place)) {
            return false;
        }
        saveSession();
        publish();
        return true;
    }

    public void startOrCancelRoute() {
        if (session.state() == RouteSession.State.ACTIVE) {
            session.cancel();
        } else if (!session.start(candidate != null)) {
            return;
        } else {
            checkArrival();
        }
        saveSession();
        publish();
    }

    public void updateGpsAccess(GpsAccess access) {
        gpsAccess = access;
        if (access == GpsAccess.READY) {
            publish();
        } else {
            invalidateFix();
        }
    }

    public void onFix(GeoPoint point, float accuracyMeters, long fixElapsedRealtimeNanos) {
        if (gpsAccess != GpsAccess.READY) {
            return;
        }
        long age = (SystemClock.elapsedRealtimeNanos() - fixElapsedRealtimeNanos) / 1_000_000;
        if (age < 0 || age >= MAX_FIX_AGE_MS) {
            return;
        }
        position = point;
        accuracy = accuracyMeters;
        handler.removeCallbacks(expireFix);
        handler.postDelayed(expireFix, MAX_FIX_AGE_MS - age);
        checkArrival();
        publish();
    }

    public void invalidateFix() {
        handler.removeCallbacks(expireFix);
        position = null;
        accuracy = 0;
        publish();
    }

    @Override protected void onCleared() {
        handler.removeCallbacks(expireFix);
        super.onCleared();
    }

    private void checkArrival() {
        if (session.state() == RouteSession.State.ACTIVE) {
            session.locate(position.distanceTo(destinationPoint()), accuracy);
            if (session.state() == RouteSession.State.ARRIVED) {
                saveSession();
            }
        }
    }

    private GeoPoint destinationPoint() {
        return campus.nodes().get(session.destination().node());
    }

    private boolean goodFix() {
        return position != null && accuracy > 0 && accuracy <= RouteSession.MAX_ACCURACY_METERS;
    }

    private void saveSession() {
        savedState.set(DESTINATION, campus.places().indexOf(session.destination()));
        savedState.set(SESSION_STATE, session.state().name());
    }

    private void publish() {
        Campus.Place place = session.destination();
        boolean active = session.state() == RouteSession.State.ACTIVE;
        candidate = planner != null && place != null && goodFix() && gpsAccess == GpsAccess.READY
                ? planner.plan(position, place) : null;
        Double straightLine = position == null || place == null
                ? null : position.distanceTo(destinationPoint());
        uiState.setValue(new UiState(place, position, accuracy, candidate, straightLine,
                active, !active && candidate != null, status(active)));
    }

    private Status status(boolean active) {
        if (campus == null) {
            return Status.MAP_UNAVAILABLE;
        }
        if (session.state() == RouteSession.State.ARRIVED) {
            return Status.ARRIVED;
        }
        switch (gpsAccess) {
            case UNAVAILABLE: return Status.NO_GPS;
            case PERMISSION_REQUIRED: return Status.PERMISSION_REQUIRED;
            case DISABLED: return Status.GPS_DISABLED;
            case ERROR: return Status.GPS_ERROR;
            case READY: break;
        }
        if (position == null) {
            return Status.SEARCHING;
        }
        if (!goodFix()) {
            return Status.LOW_ACCURACY;
        }
        if (session.destination() == null) {
            return Status.SELECT_DESTINATION;
        }
        if (candidate == null) {
            return Status.OUTSIDE_COVERAGE;
        }
        if (active) {
            return Status.ACTIVE;
        }
        return session.state() == RouteSession.State.CANCELED ? Status.CANCELED : Status.READY;
    }

    private static Campus loadCampus(Application application) {
        try {
            return CampusRepository.load(application);
        } catch (IOException | JSONException error) {
            Log.e("RutaCampus", "No se pudo cargar el plano local", error);
            return null;
        }
    }
}
