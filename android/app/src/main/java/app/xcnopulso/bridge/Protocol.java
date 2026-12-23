package app.xcnopulso.bridge;

import java.util.ArrayDeque;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * XCSoar readings in, watch packets out (garmin/PROTOCOLO-ANDROID.md).
 * No Android types here, so it can be tested on the computer.
 */
public final class Protocol {
    private static final long COMMAND_LIFE_MS = 8000;
    private static final long TURN_WINDOW_MS = 12000;

    /** Query name from the Lua script, packet key, lowest, highest. */
    private static final Object[][] FIELDS = {
        {"alt", "alt_m", -500.0, 12000.0},
        {"agl", "agl_m", -500.0, 12000.0},
        {"gs", "speed_mps", 0.0, 150.0},
        {"trk", "heading_deg", 0.0, 360.0},
        {"vario", "vario_mps", -30.0, 30.0},
        {"wdir", "wind_from_deg", 0.0, 360.0},
        {"wspd", "wind_mps", 0.0, 100.0},
        {"brg", "bearing_deg", 0.0, 360.0},
        {"dist", "distance_m", 0.0, 3.0e6},
        {"arr", "arrival_m", -20000.0, 20000.0},
        {"farr", "task_arrival_m", -20000.0, 20000.0},
        {"mc", "mc_mps", 0.0, 10.0},
        {"tspd", "task_speed_mps", 0.0, 150.0},
        {"aat", "delta_s", -86400.0, 86400.0},
    };

    private final String session;
    private int sequence;
    private int eventId;
    private String event;

    private String command;
    private int commandId = -1;
    private long commandAt;

    private final ArrayDeque<double[]> turns = new ArrayDeque<>();
    private Double lastTrack;
    private boolean circling;
    private Task task;
    private String taskText;
    final Home home = new Home();
    private Double[] last; // latitude, longitude, altitude of the latest reading

    public Protocol(String session) {
        this.session = session;
    }

    /** The task file as last read; an unchanged or unreadable one changes nothing. */
    public synchronized void task(String xml) {
        if (xml == null || xml.equals(taskText)) { return; }
        Task parsed = Task.parse(xml);
        // A file with no points is an emptied task; a broken one is ignored.
        if (parsed == null && !xml.trim().endsWith(">")) { return; }
        taskText = xml;
        task = parsed;
    }

    /** The pilot says the field is where the phone is now. False without GPS. */
    public synchronized boolean markHome() {
        if (last == null || last[2] == null) { return false; }
        home.field(last[0], last[1], last[2]);
        return true;
    }

    public synchronized int taskSize() {
        return task == null ? 0 : task.points.size();
    }

    /** One reading from XCSoar. Values that are missing or absurd are left out. */
    public synchronized Map<String, Object> packet(Map<String, String> query, long now) {
        Map<String, Object> packet = new LinkedHashMap<>();
        packet.put("v", 1);
        packet.put("type", "telemetry");
        packet.put("origin", "xcsoar");
        packet.put("sid", session);
        packet.put("seq", sequence++);
        for (Object[] field : FIELDS) {
            Double value = number(query.get((String) field[0]));
            if (value != null && value >= (Double) field[2] && value <= (Double) field[3]) {
                packet.put((String) field[1], value.floatValue());
            }
        }
        packet.put("circling", updateCircling(number(query.get("trk")), number(query.get("gs")), now));
        String reached = query.get("ev");
        if ("next".equals(reached)) {
            announce("PONTO AVANCOU");
            if (task != null) { task.advanced(); }
        }
        if ("start".equals(reached)) { announce("PROVA INICIADA"); }
        Double latitude = number(query.get("lat"));
        Double longitude = number(query.get("lon"));
        if (latitude != null && longitude != null) {
            Double altitude = number(query.get("alt"));
            last = new Double[] {latitude, longitude, altitude};
            home.watch(latitude, longitude, altitude, number(query.get("agl")),
                number(query.get("gs")), now);
            double[] start = null;
            if (task != null) {
                task.describe(packet, latitude, longitude,
                    number(query.get("brg")), number(query.get("dist")));
                Task.Point first = task.points.get(0);
                start = new double[] {first.latitude, first.longitude, first.elevation};
            }
            home.describe(packet, latitude, longitude, altitude, number(query.get("safe")),
                number(query.get("wdir")), number(query.get("wspd")), start);
        }
        if (event != null) {
            packet.put("event", event);
            packet.put("event_id", eventId);
        }
        return packet;
    }

    private void announce(String text) {
        event = text;
        eventId++;
    }

    /** XCSoar does not export its circling flag: a quarter turn in 12 s starts it. */
    private boolean updateCircling(Double track, Double speed, long now) {
        if (track == null || speed == null || speed < 10) {
            turns.clear();
            lastTrack = null;
            circling = false;
            return false;
        }
        if (lastTrack != null) {
            double step = ((track - lastTrack + 540) % 360) - 180;
            turns.add(new double[] {now, step});
        }
        lastTrack = track;
        while (!turns.isEmpty() && now - turns.peek()[0] > TURN_WINDOW_MS) { turns.remove(); }
        double total = 0;
        for (double[] turn : turns) { total += turn[1]; }
        if (Math.abs(total) >= 90) { circling = true; }
        else if (Math.abs(total) < 45) { circling = false; }
        return circling;
    }

    /** A message from the watch. Returns false if it is not an arm command. */
    public synchronized boolean watchMessage(Object message, long now) {
        if (!(message instanceof Map)) { return false; }
        Map<?, ?> map = (Map<?, ?>) message;
        if (!"command".equals(map.get("type"))) { return false; }
        Object cmd = map.get("cmd");
        Object id = map.get("cmd_id");
        if (!("arm".equals(cmd) || "disarm".equals(cmd)) || !(id instanceof Number)) { return false; }
        // A command made for an earlier run of the bridge must not reach XCSoar now.
        if (!session.equals(map.get("sid"))) { return false; }
        if (((Number) id).intValue() == commandId) { return false; }
        commandId = ((Number) id).intValue();
        command = (String) cmd;
        commandAt = now;
        return true;
    }

    /** The reply to XCSoar: a command is handed over once, and not if it is old. */
    public synchronized String takeCommand(long now) {
        String result = command != null && now - commandAt <= COMMAND_LIFE_MS ? command : "";
        command = null;
        return result;
    }

    /** XCSoar ran the command. It cannot report the arm state, so none is claimed. */
    public synchronized void executed(String done) {
        if ("arm".equals(done)) { announce("ARMAR ENVIADO"); }
        if ("disarm".equals(done)) { announce("DESARMAR ENVIADO"); }
    }

    private static Double number(String text) {
        if (text == null || text.isEmpty()) { return null; }
        try {
            double value = Double.parseDouble(text);
            return Double.isNaN(value) || Double.isInfinite(value) ? null : value;
        } catch (NumberFormatException e) {
            return null;
        }
    }

    /** "GET /x?a=1&b=2 HTTP/1.1" to its parameters, or null for anything else. */
    public static Map<String, String> parseRequest(String line) {
        if (line == null || !line.startsWith("GET /x")) { return null; }
        int end = line.indexOf(' ', 4);
        String target = end < 0 ? line.substring(4) : line.substring(4, end);
        Map<String, String> query = new HashMap<>();
        int start = target.indexOf('?');
        if (start < 0) { return query; }
        for (String pair : target.substring(start + 1).split("&")) {
            int equals = pair.indexOf('=');
            if (equals > 0) { query.put(pair.substring(0, equals), pair.substring(equals + 1)); }
        }
        return query;
    }
}
