package app.xcnopulso.bridge;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.junit.Test;

public class ProtocolTest {
    private static Map<String, String> query(String text) {
        return Protocol.parseRequest("GET /x?" + text + " HTTP/1.1");
    }

    private static Map<String, Object> command(String cmd, int id, String sid) {
        Map<String, Object> message = new HashMap<>();
        message.put("v", 1);
        message.put("type", "command");
        message.put("cmd", cmd);
        message.put("cmd_id", id);
        message.put("sid", sid);
        return message;
    }

    @Test public void packetHasTheTypesTheWatchChecks() {
        Protocol protocol = new Protocol("s1");
        Map<String, Object> first = protocol.packet(query("alt=1261&vario=1.40&dist=3400"), 0);
        Map<String, Object> second = protocol.packet(query("alt=1262"), 1000);
        assertEquals(1, first.get("v"));
        assertEquals("xcsoar", first.get("origin"));
        assertEquals(0, first.get("seq"));
        assertEquals(1, second.get("seq"));
        assertEquals(1.4f, first.get("vario_mps"));
        assertEquals(3400f, first.get("distance_m"));
        assertFalse(first.containsKey("armed"));
    }

    @Test public void absurdOrMissingValuesAreLeftOut() {
        Map<String, Object> packet = new Protocol("s")
            .packet(query("alt=99999&vario=nan&gs=abc&wspd="), 0);
        assertNull(packet.get("alt_m"));
        assertNull(packet.get("vario_mps"));
        assertNull(packet.get("speed_mps"));
        assertNull(packet.get("wind_mps"));
    }

    @Test public void circlingNeedsASustainedTurnAndSurvivesNorth() {
        Protocol protocol = new Protocol("s");
        boolean circling = false;
        for (int second = 0; second < 8; second++) {
            int track = (320 + second * 18) % 360;
            circling = (Boolean) protocol.packet(query("gs=25&trk=" + track), second * 1000L)
                .get("circling");
        }
        assertTrue(circling);
        for (int second = 8; second < 30; second++) {
            circling = (Boolean) protocol.packet(query("gs=25&trk=86"), second * 1000L)
                .get("circling");
        }
        assertFalse(circling);
    }

    @Test public void commandIsHandedOverOnceAndExpires() {
        Protocol protocol = new Protocol("s");
        assertTrue(protocol.watchMessage(command("arm", 1, "s"), 0));
        assertEquals("arm", protocol.takeCommand(1000));
        assertEquals("", protocol.takeCommand(2000));
        assertFalse(protocol.watchMessage(command("arm", 1, "s"), 3000));
        assertTrue(protocol.watchMessage(command("disarm", 2, "s"), 3000));
        assertEquals("", protocol.takeCommand(20000));
    }

    @Test public void commandFromAnotherSessionIsIgnored() {
        Protocol protocol = new Protocol("new");
        assertFalse(protocol.watchMessage(command("arm", 1, "old"), 0));
        assertEquals("", protocol.takeCommand(0));
    }

    @Test public void executedCommandAndTaskEventsAreAnnounced() {
        Protocol protocol = new Protocol("s");
        protocol.executed("arm");
        Map<String, Object> packet = protocol.packet(query("alt=1"), 0);
        assertEquals("ARMAR ENVIADO", packet.get("event"));
        assertEquals(1, packet.get("event_id"));
        assertEquals(2, protocol.packet(query("ev=next"), 1000).get("event_id"));
    }

    private static String point(String type, String name, double lat, double lon) {
        return "<Point type=\"" + type + "\"><Waypoint name=\"" + name + "\"><Location latitude=\""
            + lat + "\" longitude=\"" + lon + "\"/></Waypoint>"
            + "<ObservationZone radius=\"3000\" type=\"Cylinder\"/></Point>";
    }

    private static final String TASK = "<Task type=\"AAT\">"
        + point("Start", "Base", -27.90, -53.33) + point("Area", "Boa Vista", -27.69, -53.31)
        + point("Turn", "Beck", -28.07, -53.54) + point("Finish", "Base", -27.90, -53.33) + "</Task>";

    /** XCSoar's reading from a place, pointing at another. */
    private static Map<String, String> toward(double lat, double lon, double toLat, double toLon,
                                              String extra) {
        return query("lat=" + lat + "&lon=" + lon
            + "&brg=" + Task.bearing(lat, lon, toLat, toLon)
            + "&dist=" + Task.distance(lat, lon, toLat, toLon) + "&arr=250" + extra);
    }

    @Test public void activePointIsFoundAndTheFinishIsNotTakenForTheStart() {
        Protocol protocol = new Protocol("s");
        protocol.task(TASK);
        assertEquals(4, protocol.taskSize());
        Map<String, Object> packet = protocol.packet(toward(-27.95, -53.33, -27.90, -53.33, ""), 0);
        assertEquals(0, packet.get("task_index"));
        assertEquals("Boa Vista", packet.get("first_wpt"));
        packet = protocol.packet(toward(-27.90, -53.33, -27.69, -53.31, "&ev=next"), 1000);
        assertEquals(1, packet.get("task_index"));
        assertEquals("area", packet.get("wpt_type"));
        packet = protocol.packet(toward(-27.70, -53.32, -28.07, -53.54, "&ev=next"), 2000);
        assertEquals(2, packet.get("task_index"));
        packet = protocol.packet(toward(-28.06, -53.53, -27.90, -53.33, "&ev=next"), 3000);
        assertEquals(3, packet.get("task_index"));
    }

    @Test public void listHasDistancesAheadAndTheActiveArrivalOnly() {
        Protocol protocol = new Protocol("s");
        protocol.task(TASK);
        Map<String, Object> packet = protocol.packet(toward(-27.90, -53.33, -27.69, -53.31, ""), 0);
        List<?> list = (List<?>) packet.get("task_points");
        List<?> second = (List<?>) list.get(1);
        List<?> third = (List<?>) list.get(2);
        assertEquals("Boa Vista", second.get(0));
        assertEquals(250f, second.get(2));
        assertNull(third.get(2));
        assertTrue((Float) third.get(1) > (Float) second.get(1) + 40000);
    }

    @Test public void garminSdkCanPackAFullPacket() throws Exception {
        Protocol protocol = new Protocol("s");
        protocol.task(TASK);
        byte[] bytes = com.garmin.monkeybrains.serialization.Serializer.serialize(
            protocol.packet(toward(-27.90, -53.33, -27.69, -53.31, ""), 0));
        assertTrue(bytes.length > 100);
        assertTrue(bytes.length < 4000);
    }

    @Test public void targetOutsideTheTaskSendsNoList() {
        Protocol protocol = new Protocol("s");
        protocol.task(TASK);
        Map<String, Object> packet = protocol.packet(toward(-27.90, -53.33, -26.0, -50.0, ""), 0);
        assertFalse(packet.containsKey("task_points"));
        assertFalse(packet.containsKey("wpt"));
        protocol.task("<Task type=\"RT\"/>");
        assertEquals(0, protocol.taskSize());
    }

    @Test public void fieldIsWhereTheGliderWaitedAndTakeOffFixesIt() {
        Protocol protocol = new Protocol("s");
        String ground = "lat=-25.5189&lon=-49.682&alt=1020&agl=0&gs=0";
        protocol.packet(query(ground), 0);
        protocol.packet(query(ground), 31000);
        protocol.packet(query("lat=-25.52&lon=-49.68&alt=1100&agl=80&gs=30"), 40000);
        // Stopped somewhere else afterwards (outlanding): the field stays.
        protocol.packet(query("lat=-25.70&lon=-49.90&alt=900&agl=0&gs=0"), 50000);
        Map<String, Object> packet =
            protocol.packet(query("lat=-25.70&lon=-49.90&alt=900&agl=0&gs=0"), 90000);
        assertEquals(-25.5189, protocol.home.field()[0], 1e-6);
        assertTrue((Float) packet.get("home_distance_m") > 20000);
        assertEquals(true, packet.get("home_estimate"));
    }

    @Test public void arrivalAllowsForSafetyHeightAndHeadwind() {
        Home home = new Home();
        double calm = home.arrival(2000, 1000, 350, 9000, 0, null, null);
        assertEquals(350, calm, 0.01);
        assertTrue(home.arrival(2000, 1000, 350, 9000, 0, 0.0, 8.0) < calm);
        assertTrue(home.arrival(2000, 1000, 350, 9000, 0, 180.0, 8.0) > calm);
    }

    @Test public void onlyTheExpectedRequestIsRead() {
        assertNull(Protocol.parseRequest("POST /x HTTP/1.1"));
        assertNull(Protocol.parseRequest("GET /other HTTP/1.1"));
        assertNull(Protocol.parseRequest(null));
    }
}
