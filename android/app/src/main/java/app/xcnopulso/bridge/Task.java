package app.xcnopulso.bridge;

import java.io.ByteArrayInputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import javax.xml.parsers.DocumentBuilderFactory;
import org.w3c.dom.Document;
import org.w3c.dom.Element;
import org.w3c.dom.NodeList;

/**
 * The task XCSoar saves in tasks/Default.tsk, and where the pilot is in it.
 * XCSoar does not export the active point, so it is found from the point its
 * bearing and distance lead to.
 */
public final class Task {
    private static final double EARTH_M = 6371000;
    private static final int MAX_POINTS = 20; // the watch keeps no more

    static final class Point {
        final String name;
        final String type;
        final double latitude;
        final double longitude;
        final double radius;
        final double elevation;

        Point(String name, String type, double latitude, double longitude, double radius,
              double elevation) {
            this.elevation = elevation;
            this.name = name;
            this.type = type;
            this.latitude = latitude;
            this.longitude = longitude;
            this.radius = radius;
        }
    }

    final List<Point> points;
    private int active = -1;
    private boolean advanced;

    private Task(List<Point> points) {
        this.points = points;
    }

    /** Null when the text is not a task with at least two points. */
    public static Task parse(String xml) {
        try {
            DocumentBuilderFactory factory = DocumentBuilderFactory.newInstance();
            Document document = factory.newDocumentBuilder()
                .parse(new ByteArrayInputStream(xml.getBytes(StandardCharsets.UTF_8)));
            NodeList nodes = document.getElementsByTagName("Point");
            List<Point> points = new ArrayList<>();
            for (int i = 0; i < nodes.getLength() && points.size() < MAX_POINTS; i++) {
                Element point = (Element) nodes.item(i);
                Element waypoint = child(point, "Waypoint");
                Element location = child(waypoint, "Location");
                Element zone = child(point, "ObservationZone");
                double radius = 500;
                if (zone != null && zone.hasAttribute("radius")) {
                    radius = Double.parseDouble(zone.getAttribute("radius"));
                } else if (zone != null && zone.hasAttribute("length")) {
                    radius = Double.parseDouble(zone.getAttribute("length")) / 2;
                }
                points.add(new Point(waypoint.getAttribute("name"), point.getAttribute("type"),
                    Double.parseDouble(location.getAttribute("latitude")),
                    Double.parseDouble(location.getAttribute("longitude")), radius,
                    waypoint.hasAttribute("altitude")
                        ? Double.parseDouble(waypoint.getAttribute("altitude")) : 0));
            }
            return points.size() < 2 ? null : new Task(points);
        } catch (Exception e) {
            return null; // half written or not a task: keep what was read before
        }
    }

    private static Element child(Element parent, String tag) {
        if (parent == null) { return null; }
        NodeList nodes = parent.getElementsByTagName(tag);
        return nodes.getLength() == 0 ? null : (Element) nodes.item(0);
    }

    /** XCSoar reported that it moved to the next point. */
    void advanced() {
        advanced = true;
    }

    /**
     * Index of the point XCSoar is navigating to, or -1 when its bearing and
     * distance lead nowhere in this task (goto mode, or another task).
     */
    int locate(double latitude, double longitude, double bearing, double distance) {
        double[] target = destination(latitude, longitude, bearing, distance);
        int from = Math.max(0, advanced ? active + 1 : active);
        int found = -1;
        double nearest = Double.MAX_VALUE;
        // Forward from the current point first, so that a finish at the start's
        // place is not taken for the start; earlier points only if none fits.
        for (int step = 0; step < points.size(); step++) {
            int i = (from + step) % points.size();
            Point point = points.get(i);
            double off = distance(target[0], target[1], point.latitude, point.longitude);
            if (off <= point.radius + 500 && off < nearest - 50) {
                nearest = off;
                found = i;
            }
        }
        if (found >= 0) {
            active = found;
            advanced = false;
        }
        return found;
    }

    /** Adds the task to a watch packet. */
    void describe(Map<String, Object> packet, double latitude, double longitude,
                  Double bearing, Double distance) {
        Point start = points.get(0);
        Point first = points.get(1);
        packet.put("first_wpt", first.name);
        packet.put("first_bearing_deg",
            (float) bearing(start.latitude, start.longitude, first.latitude, first.longitude));
        packet.put("start_distance_m",
            (float) distance(latitude, longitude, start.latitude, start.longitude));
        packet.put("start_bearing_deg",
            (float) bearing(latitude, longitude, start.latitude, start.longitude));
        if (bearing == null || distance == null) { return; }
        int index = locate(latitude, longitude, bearing, distance);
        if (index < 0) { return; }
        Point here = points.get(index);
        packet.put("wpt", here.name);
        packet.put("wpt_type", "Area".equals(here.type) ? "area"
            : "Start".equals(here.type) ? "start" : "turnpoint");
        List<Object> list = new ArrayList<>();
        double total = distance;
        for (int i = 0; i < points.size(); i++) {
            if (i > index) {
                total += distance(points.get(i - 1).latitude, points.get(i - 1).longitude,
                    points.get(i).latitude, points.get(i).longitude);
            }
            // XCSoar gives the arrival height of the active point only.
            Object arrival = i == index ? packet.get("arrival_m") : null;
            list.add(Arrays.asList(points.get(i).name,
                i < index ? 0f : (float) total, arrival));
        }
        packet.put("task_points", list);
        packet.put("task_index", index);
    }

    static double distance(double lat1, double lon1, double lat2, double lon2) {
        double a = Math.toRadians(lat1);
        double b = Math.toRadians(lat2);
        double h = Math.pow(Math.sin((b - a) / 2), 2) + Math.cos(a) * Math.cos(b)
            * Math.pow(Math.sin(Math.toRadians(lon2 - lon1) / 2), 2);
        return 2 * EARTH_M * Math.asin(Math.min(1, Math.sqrt(h)));
    }

    static double bearing(double lat1, double lon1, double lat2, double lon2) {
        double a = Math.toRadians(lat1);
        double b = Math.toRadians(lat2);
        double d = Math.toRadians(lon2 - lon1);
        double degrees = Math.toDegrees(Math.atan2(Math.sin(d) * Math.cos(b),
            Math.cos(a) * Math.sin(b) - Math.sin(a) * Math.cos(b) * Math.cos(d)));
        return (degrees + 360) % 360;
    }

    static double[] destination(double latitude, double longitude, double bearing, double distance) {
        double a = Math.toRadians(latitude);
        double c = distance / EARTH_M;
        double t = Math.toRadians(bearing);
        double b = Math.asin(Math.sin(a) * Math.cos(c) + Math.cos(a) * Math.sin(c) * Math.cos(t));
        double d = Math.atan2(Math.sin(t) * Math.sin(c) * Math.cos(a),
            Math.cos(c) - Math.sin(a) * Math.sin(b));
        return new double[] {Math.toDegrees(b), longitude + Math.toDegrees(d)};
    }
}
