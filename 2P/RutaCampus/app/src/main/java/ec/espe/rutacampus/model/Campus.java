package ec.espe.rutacampus.model;

import java.util.List;

public record Campus(List<GeoPoint> nodes, List<Edge> edges,
                     List<Place> places, List<Shape> shapes) {
    public record Place(String name, String detail, String label, int node) {}
    public record Shape(String type, List<GeoPoint> points) {}
    public record Edge(int from, int to) {
        public int neighbor(int node) {
            return from == node ? to : from;
        }
    }
}
