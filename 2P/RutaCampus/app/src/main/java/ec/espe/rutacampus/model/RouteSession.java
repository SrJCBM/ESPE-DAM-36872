package ec.espe.rutacampus.model;

public final class RouteSession {
    public static final int ARRIVAL_METERS = 25;
    public static final int MAX_ACCURACY_METERS = 20;

    public enum State { READY, ACTIVE, ARRIVED, CANCELED }

    private Campus.Place destination;
    private State state = State.READY;

    public Campus.Place destination() { return destination; }
    public State state() { return state; }

    public boolean select(Campus.Place place) {
        if (state == State.ACTIVE) {
            return false;
        }
        destination = place;
        state = State.READY;
        return true;
    }

    public boolean start(boolean canNavigate) {
        if (destination == null || state == State.ACTIVE || !canNavigate) {
            return false;
        }
        state = State.ACTIVE;
        return true;
    }

    public void locate(double meters, float accuracy) {
        if (state == State.ACTIVE && accuracy > 0 && accuracy <= MAX_ACCURACY_METERS
                && meters <= ARRIVAL_METERS) {
            state = State.ARRIVED;
        }
    }

    public void cancel() {
        if (state == State.ACTIVE) {
            state = State.CANCELED;
        }
    }

    public void restore(Campus.Place place, State savedState) {
        destination = place;
        state = place == null ? State.READY : savedState;
    }
}
