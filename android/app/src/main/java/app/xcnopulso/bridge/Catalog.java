package app.xcnopulso.bridge;

import java.util.LinkedHashMap;
import java.util.Map;

/** The gliders XCSoar ships with, from assets/polars.tsv, as plane file texts. */
public final class Catalog {
    private Catalog() { }

    public static Map<String, String> parse(String table) {
        Map<String, String> gliders = new LinkedHashMap<>();
        for (String line : table.split("\\r?\\n")) {
            String[] cells = line.split("\t");
            if (line.startsWith("#") || cells.length != 3) { continue; }
            String text = "PolarInformation=\"" + cells[1] + "\"\n";
            if (!cells[2].startsWith("0")) { text += "MaxSpeed=\"" + cells[2] + "\"\n"; }
            gliders.put(cells[0], text);
        }
        return gliders;
    }
}
