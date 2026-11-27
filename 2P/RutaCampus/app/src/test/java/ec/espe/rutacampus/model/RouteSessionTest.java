package ec.espe.rutacampus.model;

import org.junit.Test;

import static org.junit.Assert.*;

public class RouteSessionTest {
    private final RouteSession session = new RouteSession();
    private final Campus.Place library = new Campus.Place("Biblioteca", "", "", 0);
    private final Campus.Place labs = new Campus.Place("Laboratorios", "", "", 1);

    @Test public void startRequiresDestinationAndLocation() {
        assertFalse(session.start(true));
        session.select(library);
        assertFalse(session.start(false));
        assertTrue(session.start(true));
    }

    @Test public void onlyOneRouteCanBeActive() {
        session.select(library);
        session.start(true);
        assertFalse(session.start(true));
        assertFalse(session.select(labs));
        assertSame(library, session.destination());
    }

    @Test public void arrivalNeedsDistanceAndAccuracyThresholds() {
        session.select(library);
        session.start(true);
        session.locate(25.1, 8);
        session.locate(5, 20.1f);
        session.locate(5, 0);
        assertEquals(RouteSession.State.ACTIVE, session.state());
        session.locate(25, 20);
        assertEquals(RouteSession.State.ARRIVED, session.state());
    }

    @Test public void cancellationPreventsArrivalAndAllowsNewDestination() {
        session.select(library);
        session.start(true);
        session.cancel();
        session.locate(0, 5);
        assertEquals(RouteSession.State.CANCELED, session.state());
        assertTrue(session.select(labs));
        assertTrue(session.start(true));
    }
}
