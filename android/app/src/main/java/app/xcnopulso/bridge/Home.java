package app.xcnopulso.bridge;

import java.util.Map;

/**
 * The home field and the glide to it. XCSoar's scripts export neither, so the
 * field is where the glider waits before take-off (or where the pilot marks it,
 * or the task's start), and the arrival height is an estimate from a fixed glide
 * ratio and the wind: no polar, no terrain.
 */
public final class Home {
    private static final double STILL_MPS = 3;
    private static final double FLYING_MPS = 15;
    private static final long STILL_MS = 30000;
    private static final double CRUISE_MPS = 28; // 100 km/h, for the wind effect

    private double[] field; // latitude, longitude, elevation in metres
    private boolean flown;
    private long stillSince = -1;
    int glideRatio = 30;
    Polar polar;           // Of the chosen glider; null uses the glide ratio.
    Fields.Field chosen;   // Field picked by the pilot; null follows the take-off.

    public synchronized double[] field() {
        return field == null ? null : field.clone();
    }

    public synchronized void field(double latitude, double longitude, double elevation) {
        field = new double[] {latitude, longitude, elevation};
    }

    /** Follows the field while waiting on the ground; take-off fixes it. */
    public synchronized void watch(double latitude, double longitude, Double altitude,
                                   Double agl, Double speed, long now) {
        if (altitude == null || speed == null) { return; }
        if (speed > FLYING_MPS) {
            flown = true;
            stillSince = -1;
        } else if (!flown && speed < STILL_MPS && (agl == null || agl < 60)) {
            if (stillSince < 0) { stillSince = now; }
            if (now - stillSince >= STILL_MS) { field(latitude, longitude, altitude); }
        } else {
            stillSince = -1;
        }
    }

    /** Height above the safety height when reaching the field. */
    public double arrival(double altitude, double elevation, double safety, double distance,
                          double bearing, Double windFrom, Double windSpeed) {
        double headwind = windFrom == null || windSpeed == null ? 0
            : windSpeed * Math.cos(Math.toRadians(windFrom - bearing));
        double overGround = glideRatio * Math.max(0.2, (CRUISE_MPS - headwind) / CRUISE_MPS);
        return altitude - elevation - safety - distance / overGround;
    }

    private static double headwind(Double windFrom, Double windSpeed, double bearing) {
        return windFrom == null || windSpeed == null ? 0
            : windSpeed * Math.cos(Math.toRadians(windFrom - bearing));
    }

    /** Adds the field to a watch packet; `target` is used until one is known. */
    void describe(Map<String, Object> packet, double latitude, double longitude,
                  Double altitude, Double safety, Double windFrom, Double windSpeed,
                  double[] target, Double mc) {
        double[] home = chosen != null
            ? new double[] {chosen.latitude, chosen.longitude, chosen.elevation}
            : field() != null ? field() : target;
        if (home == null) { return; }
        double distance = Task.distance(latitude, longitude, home[0], home[1]);
        double bearing = Task.bearing(latitude, longitude, home[0], home[1]);
        packet.put("home_distance_m", (float) distance);
        packet.put("home_bearing_deg", (float) bearing);
        if (altitude == null) { return; }
        double reserve = safety == null ? 300 : safety;
        double arrival;
        if (polar == null) {
            arrival = arrival(altitude, home[2], reserve, distance, bearing, windFrom, windSpeed);
        } else {
            double wind = headwind(windFrom, windSpeed, bearing);
            double ready = mc == null ? 0 : mc;
            arrival = altitude - home[2] - reserve - polar.heightNeeded(distance, ready, wind);
            packet.put("stf_mps", (float) polar.speedToFly(ready, wind));
        }
        packet.put("home_arrival_m", (float) Math.max(-12000, arrival));
        packet.put("home_estimate", true);
    }
}
