package ec.espe.rutacampus.view;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.DashPathEffect;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.Typeface;
import android.util.AttributeSet;
import android.view.View;

import ec.espe.rutacampus.model.Campus;
import ec.espe.rutacampus.model.GeoPoint;
import ec.espe.rutacampus.model.RoutePlanner;

import java.util.List;

public final class CampusMapView extends View {
    private static final int ROUTE = 0xFF146044;
    private static final int INK = 0xFF18362B;
    private static final int BLUE = 0xFF245BC8;
    private static final String[] SHAPE_LAYERS = {"green", "water", "road", "building"};
    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Path drawingPath = new Path();
    private final DashPathEffect connectorDashes;
    private final float dp;
    private Campus campus;
    private Campus.Place selected;
    private GeoPoint current;
    private RoutePlanner.Route route;
    private float accuracy;
    private double minLat, maxLat, minLon, maxLon;
    private float centerX, centerY, zoom;

    public CampusMapView(Context context, AttributeSet attrs) {
        super(context, attrs);
        dp = getResources().getDisplayMetrics().density;
        setClipToOutline(true);
        connectorDashes = new DashPathEffect(new float[]{4 * dp, 4 * dp}, 0);
    }

    public void setCampus(Campus campus) {
        this.campus = campus;
        minLat = minLon = Double.POSITIVE_INFINITY;
        maxLat = maxLon = Double.NEGATIVE_INFINITY;
        for (GeoPoint node : campus.nodes()) {
            minLat = Math.min(minLat, node.latitude());
            maxLat = Math.max(maxLat, node.latitude());
            minLon = Math.min(minLon, node.longitude());
            maxLon = Math.max(maxLon, node.longitude());
        }
        invalidate();
    }

    public void update(GeoPoint current, float accuracy, Campus.Place selected, RoutePlanner.Route route) {
        this.current = current;
        this.accuracy = accuracy;
        this.selected = selected;
        this.route = route;
        setContentDescription("Plano del campus. " + (current == null
                ? "Sin posición visible. " : "Punto azul: ubicación actual. ")
                + (selected == null ? "" : "Destino: " + selected.name() + ". ")
                + (route == null ? "" : "Línea verde: ruta peatonal."));
        invalidate();
    }

    @Override protected void onDraw(Canvas canvas) {
        super.onDraw(canvas);
        if (campus == null) {
            return;
        }
        centerX = getWidth() / 2f;
        centerY = getHeight() / 2f - 3 * dp;
        zoom = (float) Math.max(1, Math.min((getWidth() - 42 * dp) / (maxLon - minLon),
                (getHeight() - 66 * dp) / (maxLat - minLat)));

        canvas.drawColor(0xFFEDF2E7);
        for (String type : SHAPE_LAYERS) {
            for (Campus.Shape shape : campus.shapes()) {
                if (shape.type().equals(type)) {
                    drawShape(canvas, shape);
                }
            }
        }
        stroke(0xFFBCCBBB, 2.2f);
        for (Campus.Edge edge : campus.edges()) {
            GeoPoint a = campus.nodes().get(edge.from());
            GeoPoint b = campus.nodes().get(edge.to());
            canvas.drawLine(x(a), y(a), x(b), y(b), paint);
        }
        if (route != null) {
            Path line = path(route.points());
            stroke(0xFFFFFFFF, 7);
            canvas.drawPath(line, paint);
            stroke(ROUTE, 4);
            canvas.drawPath(line, paint);
            GeoPoint snap = route.points().get(0);
            stroke(BLUE, 2);
            paint.setPathEffect(connectorDashes);
            canvas.drawLine(x(current), y(current), x(snap), y(snap), paint);
            paint.setPathEffect(null);
        }
        for (Campus.Place place : campus.places()) {
            drawPlace(canvas, place);
        }
        if (current != null && x(current) >= 0 && x(current) <= getWidth()
                && y(current) >= 0 && y(current) <= getHeight()) {
            fill(0x33245BC8);
            canvas.drawCircle(x(current), y(current), accuracy * zoom / 111195f, paint);
            fill(0xFFFFFFFF);
            canvas.drawCircle(x(current), y(current), 6.5f * dp, paint);
            fill(BLUE);
            canvas.drawCircle(x(current), y(current), 4.8f * dp, paint);
        }
        text(canvas, "↑ N", 13 * dp, 20 * dp, 12, INK);
        float right = getWidth() - 13 * dp;
        float scale = 50 * zoom / 111195f;
        stroke(INK, 1.3f);
        canvas.drawLine(right - scale, 15 * dp, right, 15 * dp, paint);
        canvas.drawLine(right - scale, 12 * dp, right - scale, 15 * dp, paint);
        canvas.drawLine(right, 12 * dp, right, 15 * dp, paint);
        text(canvas, "50 m", right - 25 * dp, 27 * dp, 10, INK);
        text(canvas, "© OpenStreetMap contributors", 13 * dp, getHeight() - 10 * dp, 10, INK);
    }

    private void drawShape(Canvas canvas, Campus.Shape shape) {
        Path outline = path(shape.points());
        switch (shape.type()) {
            case "green" -> fill(0xFFD9E7CC);
            case "water" -> fill(0xFFB5D4D8);
            case "building" -> fill(0xFFCEDACF);
            case "road" -> stroke(0xFFE0DDCD, 5);
            default -> { return; }
        }
        canvas.drawPath(outline, paint);
    }

    private void drawPlace(Canvas canvas, Campus.Place place) {
        GeoPoint point = campus.nodes().get(place.node());
        boolean highlighted = place.equals(selected);
        float px = x(point), py = y(point);
        fill(0xFFFFFFFF);
        canvas.drawCircle(px, py, (highlighted ? 8 : 5.5f) * dp, paint);
        fill(highlighted ? 0xFF8E461C : ROUTE);
        canvas.drawCircle(px, py, (highlighted ? 6 : 3.8f) * dp, paint);
        float size = highlighted ? 12 : 11;
        setText(size);
        float width = paint.measureText(place.label());
        float anchor = px < centerX - 12 * dp ? px - 8 * dp - width : px + 8 * dp;
        float labelX = Math.max(7 * dp, Math.min(anchor, getWidth() - width - 7 * dp));
        stroke(0xFFF6F7EF, 2.8f);
        canvas.drawText(place.label(), labelX, py - 5 * dp, paint);
        text(canvas, place.label(), labelX, py - 5 * dp, size, INK);
    }

    private float x(GeoPoint point) {
        return centerX + (float) ((point.longitude() - (minLon + maxLon) / 2) * zoom);
    }

    private float y(GeoPoint point) {
        return centerY - (float) ((point.latitude() - (minLat + maxLat) / 2) * zoom);
    }

    private Path path(List<GeoPoint> points) {
        Path path = drawingPath;
        path.rewind();
        GeoPoint start = points.get(0);
        path.moveTo(x(start), y(start));
        for (int i = 1; i < points.size(); i++) {
            GeoPoint point = points.get(i);
            path.lineTo(x(point), y(point));
        }
        return path;
    }

    private void text(Canvas canvas, String value, float x, float y, float size, int color) {
        fill(color);
        setText(size);
        canvas.drawText(value, x, y, paint);
    }

    private void setText(float size) {
        paint.setTextSize(size * dp);
        paint.setTypeface(Typeface.create("sans-serif-medium", Typeface.NORMAL));
    }

    private void fill(int color) {
        paint.setStyle(Paint.Style.FILL);
        paint.setColor(color);
    }

    private void stroke(int color, float width) {
        paint.setStyle(Paint.Style.STROKE);
        paint.setStrokeWidth(width * dp);
        paint.setStrokeCap(Paint.Cap.ROUND);
        paint.setStrokeJoin(Paint.Join.ROUND);
        paint.setColor(color);
    }
}
