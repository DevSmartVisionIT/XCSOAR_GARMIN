package app.xcnopulso.bridge;

/**
 * A glider's polar from an XCSoar plane file (planes/*.xcp): three points of
 * speed (km/h) and sink (m/s, negative), fitted as sink = a*v*v + b*v + c with
 * v in m/s and sink positive. Mass, ballast and bugs are not corrected for.
 */
public final class Polar {
    private final double a;
    private final double b;
    private final double c;
    private final double slowest;
    private final double fastest;

    private Polar(double a, double b, double c, double slowest, double fastest) {
        this.a = a;
        this.b = b;
        this.c = c;
        this.slowest = slowest;
        this.fastest = fastest;
    }

    /** Null if the file has no usable polar. */
    public static Polar parse(String xcp) {
        String points = value(xcp, "PolarInformation");
        if (points == null) { return null; }
        String[] parts = points.split(",");
        if (parts.length != 6) { return null; }
        try {
            double[] v = new double[3];
            double[] s = new double[3];
            for (int i = 0; i < 3; i++) {
                v[i] = Double.parseDouble(parts[2 * i].trim()) / 3.6;
                s[i] = -Double.parseDouble(parts[2 * i + 1].trim());
            }
            double d = (v[0] - v[1]) * (v[0] - v[2]) * (v[1] - v[2]);
            if (d == 0) { return null; }
            double a = (v[2] * (s[1] - s[0]) + v[1] * (s[0] - s[2]) + v[0] * (s[2] - s[1])) / d;
            double b = (v[2] * v[2] * (s[0] - s[1]) + v[1] * v[1] * (s[2] - s[0])
                + v[0] * v[0] * (s[1] - s[2])) / d;
            double c = s[0] - a * v[0] * v[0] - b * v[0];
            if (!(a > 0) || !(c > 0)) { return null; }
            String max = value(xcp, "MaxSpeed");
            double fastest = max == null ? 55 : Double.parseDouble(max);
            return new Polar(a, b, c, v[0], Math.max(fastest, v[2]));
        } catch (NumberFormatException e) {
            return null;
        }
    }

    private static String value(String text, String key) {
        for (String line : text.split("\\r?\\n")) {
            if (line.startsWith(key + "=")) {
                return line.substring(key.length() + 1).replace("\"", "").trim();
            }
        }
        return null;
    }

    public double sink(double speed) {
        return a * speed * speed + b * speed + c;
    }

    /** MacCready speed to fly (m/s) towards a target against this headwind. */
    public double speedToFly(double mc, double headwind) {
        double root = headwind * headwind + (b * headwind + c + Math.max(0, mc)) / a;
        double speed = headwind + Math.sqrt(Math.max(0, root));
        return Math.max(slowest, Math.min(fastest, speed));
    }

    /** Height needed to cover the distance at that speed, or infinite. */
    public double heightNeeded(double distance, double mc, double headwind) {
        double speed = speedToFly(mc, headwind);
        double ground = speed - headwind;
        return ground <= 1 ? Double.POSITIVE_INFINITY : distance * sink(speed) / ground;
    }
}
