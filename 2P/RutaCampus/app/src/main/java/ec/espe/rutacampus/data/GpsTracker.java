package ec.espe.rutacampus.data;

import android.annotation.SuppressLint;
import android.content.Context;
import android.location.Location;
import android.location.LocationListener;
import android.location.LocationManager;
import android.os.Bundle;
import android.os.Looper;

public final class GpsTracker implements LocationListener {
    public interface Events {
        void onFix(Location fix);
        void onProviderChanged();
    }

    private final LocationManager manager;
    private final Events events;
    private boolean listening;

    public GpsTracker(Context context, Events events) {
        manager = context.getSystemService(LocationManager.class);
        this.events = events;
    }

    public boolean available() {
        return manager != null && manager.getAllProviders().contains(LocationManager.GPS_PROVIDER);
    }

    public boolean enabled() {
        return available() && manager.isProviderEnabled(LocationManager.GPS_PROVIDER);
    }

    @SuppressLint("MissingPermission")
    public boolean start() {
        if (listening) {
            return true;
        }
        if (!available()) {
            return false;
        }
        try {
            manager.requestLocationUpdates(LocationManager.GPS_PROVIDER, 2000, 0,
                    this, Looper.getMainLooper());
            listening = true;
            return true;
        } catch (SecurityException | IllegalArgumentException ignored) {
            return false;
        }
    }

    public void stop() {
        if (listening) {
            manager.removeUpdates(this);
            listening = false;
        }
    }

    @Override public void onLocationChanged(Location location) {
        if (listening) {
            events.onFix(location);
        }
    }

    @Override public void onProviderEnabled(String provider) { events.onProviderChanged(); }
    @Override public void onProviderDisabled(String provider) { events.onProviderChanged(); }
    @Override public void onStatusChanged(String provider, int status, Bundle extras) {}
}
