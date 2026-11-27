package ec.espe.rutacampus.model;

import org.junit.Test;

import java.util.List;

import static org.junit.Assert.*;

public class RoutePlannerTest {
    private final GeoPoint west = new GeoPoint(0, 0);
    private final GeoPoint corner = new GeoPoint(0, 0.001);
    private final GeoPoint north = new GeoPoint(0.001, 0.001);
    private final Campus.Place destination = new Campus.Place("Biblioteca", "", "", 2);
    private final Campus campus = new Campus(List.of(west, corner, north),
            List.of(new Campus.Edge(0, 1), new Campus.Edge(1, 2)), List.of(destination), List.of());
    private final RoutePlanner planner = new RoutePlanner(campus);

    @Test public void followsConnectedPathsAndStartsAtProjectedPosition() {
        GeoPoint mid = new GeoPoint(0, 0.0005);
        RoutePlanner.Route route = planner.plan(mid, destination);
        assertEquals(List.of(mid, corner, north), route.points());
        assertEquals(167, route.meters(), 1);
    }

    @Test public void updatesRemainingDistanceAsPositionMoves() {
        RoutePlanner.Route initial = planner.plan(west, destination);
        RoutePlanner.Route later = planner.plan(new GeoPoint(0.00075, 0.001),
                destination);
        assertTrue(initial.meters() > later.meters());
        assertEquals(28, later.meters(), 1);
    }

    @Test public void rejectsPositionsFarFromNetwork() {
        assertNull(planner.plan(new GeoPoint(-0.001, 0), destination));
    }

    @Test public void rejectsDisconnectedDestination() {
        Campus disconnected = new Campus(campus.nodes(), List.of(new Campus.Edge(0, 1)),
                campus.places(), campus.shapes());
        assertNull(new RoutePlanner(disconnected).plan(west, destination));
    }
}
