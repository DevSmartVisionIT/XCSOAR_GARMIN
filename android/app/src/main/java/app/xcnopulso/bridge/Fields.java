package app.xcnopulso.bridge;

import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Airfields from XCSoar's waypoint files (SeeYou .cup). */
public final class Fields {
    public static final class Field {
        public final String name;
        final double latitude;
        final double longitude;
        final double elevation;

        Field(String name, double latitude, double longitude, double elevation) {
            this.name = name;
            this.latitude = latitude;
            this.longitude = longitude;
            this.elevation = elevation;
        }
    }

    private Fields() { }

    /** Adds the airfields of one file: styles 2 (grass), 4 (gliding), 5 (solid). */
    public static void read(String cup, Map<String, Field> into) {
        read(cup, into, true);
    }

    /** With airfieldsOnly false, every waypoint of the file. */
    static void read(String cup, Map<String, Field> into, boolean airfieldsOnly) {
        for (String line : cup.split("\\r?\\n")) {
            if (line.startsWith("-----")) { return; } // Tasks follow.
            List<String> cells = cells(line);
            if (cells.size() < 7) { continue; }
            String style = cells.get(6).trim();
            if (airfieldsOnly && !(style.equals("2") || style.equals("4") || style.equals("5"))) { continue; }
            Double latitude = angle(cells.get(3).trim(), 2);
            Double longitude = angle(cells.get(4).trim(), 3);
            String name = cells.get(0).trim();
            if (latitude == null || longitude == null || name.isEmpty()) { continue; }
            into.put(name, new Field(name, latitude, longitude, metres(cells.get(5).trim())));
        }
    }

    /** The closest first, at most {@code count}. */
    public static List<Field> nearest(Map<String, Field> fields, double latitude, double longitude,
                                      int count) {
        List<Field> list = new ArrayList<>(fields.values());
        Collections.sort(list, (x, y) -> Double.compare(
            Task.distance(latitude, longitude, x.latitude, x.longitude),
            Task.distance(latitude, longitude, y.latitude, y.longitude)));
        return list.subList(0, Math.min(count, list.size()));
    }

    public static Map<String, Field> empty() {
        return new LinkedHashMap<>();
    }

    private static List<String> cells(String line) {
        List<String> cells = new ArrayList<>();
        StringBuilder cell = new StringBuilder();
        boolean quoted = false;
        for (int i = 0; i < line.length(); i++) {
            char ch = line.charAt(i);
            if (ch == '"') { quoted = !quoted; }
            else if (ch == ',' && !quoted) {
                cells.add(cell.toString());
                cell.setLength(0);
            } else { cell.append(ch); }
        }
        cells.add(cell.toString());
        return cells;
    }

    /** "2531.133S" or "04940.917W". */
    private static Double angle(String text, int degreeDigits) {
        if (text.length() < degreeDigits + 3) { return null; }
        try {
            double degrees = Integer.parseInt(text.substring(0, degreeDigits));
            double minutes = Double.parseDouble(text.substring(degreeDigits, text.length() - 1));
            double value = degrees + minutes / 60;
            char side = text.charAt(text.length() - 1);
            return side == 'S' || side == 'W' ? -value : value;
        } catch (NumberFormatException e) {
            return null;
        }
    }

    private static double metres(String text) {
        try {
            if (text.endsWith("ft")) {
                return Double.parseDouble(text.substring(0, text.length() - 2)) * 0.3048;
            }
            return Double.parseDouble(text.replace("m", ""));
        } catch (NumberFormatException e) {
            return 0;
        }
    }
}
