package ec.espe.rutacampus.model;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.PriorityQueue;

public final class RoutePlanner {
    public static final int MAX_PATH_OFFSET_METERS = 65;
    private final Campus campus;
    private final List<List<Campus.Edge>> adjacency;

    public record Route(List<GeoPoint> points, double meters) {}
    private record Snap(Campus.Edge edge, GeoPoint point, double meters) {}
    private record Candidate(int node, double meters) implements Comparable<Candidate> {
        @Override public int compareTo(Candidate other) {
            return Double.compare(meters, other.meters);
        }
    }

    public RoutePlanner(Campus campus) {
        this.campus = campus;
        adjacency = new ArrayList<>();
        for (GeoPoint ignored : campus.nodes()) {
            adjacency.add(new ArrayList<>());
        }
        for (Campus.Edge edge : campus.edges()) {
            adjacency.get(edge.from()).add(edge);
            adjacency.get(edge.to()).add(edge);
        }
    }

    public Route plan(GeoPoint origin, Campus.Place destination) {
        Snap snap = closestSegment(origin);
        if (snap == null || snap.meters() > MAX_PATH_OFFSET_METERS) {
            return null;
        }

        double[] distances = new double[adjacency.size()];
        int[] previous = new int[adjacency.size()];
        Arrays.fill(distances, Double.POSITIVE_INFINITY);
        Arrays.fill(previous, -1);
        PriorityQueue<Candidate> queue = new PriorityQueue<>();
        for (int node : new int[]{snap.edge().from(), snap.edge().to()}) {
            distances[node] = snap.meters() + snap.point().distanceTo(point(node));
            queue.add(new Candidate(node, distances[node]));
        }

        while (!queue.isEmpty()) {
            Candidate current = queue.remove();
            if (current.meters() > distances[current.node()]) {
                continue;
            }
            if (current.node() == destination.node()) {
                List<GeoPoint> route = new ArrayList<>();
                for (int node = current.node(); node != -1; node = previous[node]) {
                    route.add(0, point(node));
                }
                route.add(0, snap.point());
                return new Route(route, current.meters());
            }
            for (Campus.Edge edge : adjacency.get(current.node())) {
                int next = edge.neighbor(current.node());
                double total = current.meters() + point(current.node()).distanceTo(point(next));
                if (total < distances[next]) {
                    previous[next] = current.node();
                    distances[next] = total;
                    queue.add(new Candidate(next, total));
                }
            }
        }
        return null;
    }

    private Snap closestSegment(GeoPoint origin) {
        Snap best = null;
        double lonScale = Math.cos(Math.toRadians(origin.latitude()));
        for (Campus.Edge edge : campus.edges()) {
            GeoPoint from = point(edge.from());
            GeoPoint to = point(edge.to());
            double x = (to.longitude() - from.longitude()) * lonScale;
            double y = to.latitude() - from.latitude();
            double lengthSquared = x * x + y * y;
            if (lengthSquared == 0) {
                continue;
            }
            double projection = ((origin.longitude() - from.longitude()) * lonScale * x
                    + (origin.latitude() - from.latitude()) * y) / lengthSquared;
            GeoPoint snapped = from.interpolate(to, Math.max(0, Math.min(1, projection)));
            double meters = origin.distanceTo(snapped);
            if (best == null || meters < best.meters()) {
                best = new Snap(edge, snapped, meters);
            }
        }
        return best;
    }

    private GeoPoint point(int node) {
        return campus.nodes().get(node);
    }
}
