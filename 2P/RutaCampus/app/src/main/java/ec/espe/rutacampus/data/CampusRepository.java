package ec.espe.rutacampus.data;

import android.content.Context;

import ec.espe.rutacampus.model.Campus;
import ec.espe.rutacampus.model.GeoPoint;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;

public final class CampusRepository {
    private CampusRepository() {}

    public static Campus load(Context context) throws IOException, JSONException {
        try (InputStream input = context.getAssets().open("campus.json");
             ByteArrayOutputStream output = new ByteArrayOutputStream()) {
            byte[] buffer = new byte[4096];
            int count;
            while ((count = input.read(buffer)) != -1) {
                output.write(buffer, 0, count);
            }
            return parse(new JSONObject(output.toString(StandardCharsets.UTF_8.name())));
        }
    }

    private static Campus parse(JSONObject source) throws JSONException {
        List<Campus.Edge> edges = new ArrayList<>();
        JSONArray edgeData = source.getJSONArray("edges");
        for (int i = 0; i < edgeData.length(); i++) {
            JSONArray edge = edgeData.getJSONArray(i);
            edges.add(new Campus.Edge(edge.getInt(0), edge.getInt(1)));
        }

        List<Campus.Place> places = new ArrayList<>();
        JSONArray placeData = source.getJSONArray("places");
        for (int i = 0; i < placeData.length(); i++) {
            JSONObject place = placeData.getJSONObject(i);
            places.add(new Campus.Place(place.getString("name"), place.getString("detail"),
                    place.getString("label"), place.getInt("node")));
        }

        List<Campus.Shape> shapes = new ArrayList<>();
        JSONArray shapeData = source.getJSONArray("shapes");
        for (int i = 0; i < shapeData.length(); i++) {
            JSONObject shape = shapeData.getJSONObject(i);
            shapes.add(new Campus.Shape(shape.getString("type"), points(shape.getJSONArray("points"))));
        }
        return new Campus(points(source.getJSONArray("nodes")), edges, places, shapes);
    }

    private static List<GeoPoint> points(JSONArray data) throws JSONException {
        List<GeoPoint> points = new ArrayList<>();
        for (int i = 0; i < data.length(); i++) {
            JSONArray point = data.getJSONArray(i);
            points.add(new GeoPoint(point.getDouble(0), point.getDouble(1)));
        }
        return points;
    }
}
