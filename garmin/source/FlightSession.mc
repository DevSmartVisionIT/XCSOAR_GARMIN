import Toybox.Activity;
import Toybox.Application.Storage;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.Sensor;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Single session shared by all pages; changing a page does not restart GPS.
// Phone telemetry is intentionally not treated as an IGC record.
class FlightSession {
    const FIX_TIMEOUT_MS = 5000;
    const PACKET_TIMEOUT_MS = 5000;

    var mode = 2; // 0 Garmin, 1 XCSoar, 2 Hibrido
    var autoThermal = true;
    var imperial = false;
    var demo = false; // Screen review only. Never saved, off at every start.
    var packetCount = 0;
    var rejectedPackets = 0;
    var gpsEvents = 0;
    var gpsQuality = Position.QUALITY_NOT_AVAILABLE;
    var lastSequence = -1;
    var sessionId = null;

    private var _running = false;
    private var _timer;
    private var _gps = null;
    private var _lastGpsAt = 0;
    private var _garminAltitude = null;
    private var _ambientPressure = null;
    private var _seaLevelPressure = null;
    private var _localVario = null;
    private var _priorAltitude = null;
    private var _priorAltitudeAt = 0;
    private var _remote = null;
    private var _lastPacketAt = 0;
    private var _thermalHits = 0;
    private var _thermalActive = false;
    private var _lastCirclingAt = 0;
    private var _startAt = 0;

    function initialize() {
        _timer = new Timer.Timer();
        var saved = Storage.getValue("source_mode_v2");
        if (saved == 0 || saved == 1 || saved == 2) {
            mode = saved;
        }
        var auto = Storage.getValue("auto_thermal_v2");
        if (auto == false) {
            autoThermal = false;
        }
        if (Storage.getValue("imperial_v1") == true) {
            imperial = true;
        }
    }

    function setMode(nextMode) as Void {
        if (nextMode < 0 || nextMode > 2) { return; }
        mode = nextMode;
        Storage.setValue("source_mode_v2", mode);
        WatchUi.requestUpdate();
    }

    function toggleAutoThermal() as Void {
        autoThermal = !autoThermal;
        Storage.setValue("auto_thermal_v2", autoThermal);
        WatchUi.requestUpdate();
    }

    function toggleUnits() as Void {
        imperial = !imperial;
        Storage.setValue("imperial_v1", imperial);
        WatchUi.requestUpdate();
    }

    function toggleDemo() as Void {
        demo = !demo;
        WatchUi.requestUpdate();
    }

    function start() as Void {
        if (_running) { return; }
        _running = true;
        if (_startAt == 0) { _startAt = System.getTimer(); }
        Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPosition));
        Communications.registerForPhoneAppMessages(method(:onPhoneMessage));
        _timer.start(method(:onTick), 1000, true);
        onTick();
    }

    function stop() as Void {
        if (!_running) { return; }
        _running = false;
        _timer.stop();
        Position.enableLocationEvents(Position.LOCATION_DISABLE, null);
        Communications.registerForPhoneAppMessages(null);
        _gps = null;
        _remote = null;
        _thermalActive = false;
    }

    function onPosition(info as Position.Info) as Void {
        gpsEvents += 1;
        gpsQuality = info.accuracy;
        if ((info.accuracy == Position.QUALITY_GOOD ||
             info.accuracy == Position.QUALITY_USABLE) && info.position != null) {
            _gps = info;
            _lastGpsAt = System.getTimer();
        } else {
            _gps = null;
        }
        WatchUi.requestUpdate();
    }

    // Runtime type/ordering validation is performed before accepting packets.
    // The mobile companion is not yet delivered; normally this remains at RX 0.
    function onPhoneMessage(message as Communications.PhoneAppMessage) as Void {
        var data = message.data;
        if (!(data instanceof Dictionary)) { rejectedPackets += 1; return; }
        if (!data.hasKey("v") || data["v"] != 1 ||
            !data.hasKey("type") || !"telemetry".equals(data["type"]) ||
            !data.hasKey("origin") || !"xcsoar".equals(data["origin"]) ||
            !data.hasKey("sid") || !(data["sid"] instanceof String) ||
            !data.hasKey("seq") || !(data["seq"] instanceof Number)) {
            rejectedPackets += 1;
            return;
        }
        var sid = data["sid"];
        var seq = data["seq"];
        if (sid.length() == 0 || seq < 0) { rejectedPackets += 1; return; }
        if (!sid.equals(sessionId)) {
            sessionId = sid;
            lastSequence = -1;
            _thermalHits = 0;
            _thermalActive = false;
        }
        if (seq <= lastSequence) { rejectedPackets += 1; return; }
        lastSequence = seq;
        _remote = data;
        _lastPacketAt = System.getTimer();
        packetCount += 1;

        var turning = data.hasKey("circling") && data["circling"] == true;
        var vertical = validRemoteNumber("vario_mps", -30, 30);
        if (turning && vertical != null && vertical > 0.5) {
            _thermalHits += 1;
            _lastCirclingAt = _lastPacketAt;
            if (_thermalHits >= 3) { _thermalActive = true; }
        } else if (!turning) {
            _thermalHits = 0;
        }
        WatchUi.requestUpdate();
    }

    function onTick() as Void {
        var now = System.getTimer();
        if (_gps != null && (now < _lastGpsAt || now - _lastGpsAt > FIX_TIMEOUT_MS)) {
            _gps = null;
        }
        if (_remote != null && (now < _lastPacketAt || now - _lastPacketAt > PACKET_TIMEOUT_MS)) {
            _remote = null;
            _thermalHits = 0;
            _thermalActive = false;
        }
        if (_thermalActive && (now < _lastCirclingAt || now - _lastCirclingAt > 10000)) {
            _thermalActive = false;
            _thermalHits = 0;
        }

        var activity = Activity.getActivityInfo();
        _garminAltitude = null;
        _ambientPressure = null;
        if (activity != null) {
            _garminAltitude = activity.altitude;
            var pressure = activity.ambientPressure;
            if (pressure != null && pressure > 0) {
                _ambientPressure = pressure;
            }
        }
        var sensors = Sensor.getInfo();
        _seaLevelPressure = null;
        if (sensors != null) { _seaLevelPressure = sensors.pressure; }

        // Indicative vertical speed from device altitude, not a certified variometer.
        // Reset if consecutive samples are invalid or the time gap is too large.
        _localVario = null;
        if (_garminAltitude != null && _priorAltitude != null) {
            var dt = now - _priorAltitudeAt;
            if (dt >= 500 && dt <= 2500) {
                var rate = (_garminAltitude - _priorAltitude) * 1000.0 / dt;
                if (rate > -25 && rate < 25) { _localVario = rate; }
            }
        }
        _priorAltitude = _garminAltitude;
        _priorAltitudeAt = now;
        WatchUi.requestUpdate();
    }

    function hasGps() { return _gps != null; }
    function gpsAltitude() { return _gps != null ? _gps.altitude : null; }
    function garminAltitude() { return _garminAltitude; }
    function ambientPressure() { return _ambientPressure; }
    function seaLevelPressure() { return _seaLevelPressure; }

    function packetAgeSeconds() {
        if (_remote == null) { return null; }
        return (System.getTimer() - _lastPacketAt) / 1000;
    }
    function hasRemote() { return _remote != null; }
    function thermalActive() { return _thermalActive && mode != 0 && hasRemote(); }
    function elapsedMinutes() {
        if (_startAt == 0) { return 0; }
        var elapsed = System.getTimer() - _startAt;
        return elapsed >= 0 ? elapsed / 60000.0 : 0;
    }

    // Sample values from the design preview, used only while demo is on.
    private function packet() {
        if (!demo) { return _remote; }
        return {
            "alt_m" => 1482, "agl_m" => 648, "speed_mps" => 17.8, "heading_deg" => 118,
            "vario_mps" => 2.4, "wind_from_deg" => 315, "wind_mps" => 3.33,
            "bearing_deg" => 146, "distance_m" => 3400, "wpt" => "Ponto 02",
            "delta_s" => 260, "flight_s" => 5306, "task_s" => 3472, "ballast_s" => 145,
            "task_speed_mps" => 21.7, "thermal_bearing_deg" => 60, "thermal_avg_mps" => 1.8
        };
    }

    function validRemoteNumber(key, low, high) {
        var data = packet();
        if (data == null) { return null; }
        var n = (data as Dictionary)[key];
        if (!(n instanceof Number) && !(n instanceof Float) && !(n instanceof Double)) {
            return null;
        }
        if (n < low || n > high) { return null; }
        return n;
    }

    function waypointName() {
        var data = packet();
        if (data == null) { return null; }
        var name = (data as Dictionary)["wpt"];
        return name instanceof String ? name : null;
    }

    function remoteValue(key as String) {
        if (key.equals("alt")) { return validRemoteNumber("alt_m", -500, 12000); }
        if (key.equals("speed")) { return validRemoteNumber("speed_mps", 0, 150); }
        if (key.equals("heading")) { return validRemoteNumber("heading_deg", 0, 360); }
        if (key.equals("vario")) { return validRemoteNumber("vario_mps", -30, 30); }
        return null;
    }

    // XCSoar-only fields: hidden in Garmin mode.
    function xcValue(key, low, high) {
        if (mode == 0 && !demo) { return null; }
        return validRemoteNumber(key, low, high);
    }

    function localValue(key as String) {
        if (key.equals("alt")) { return _garminAltitude; }
        if (key.equals("vario")) { return _localVario; }
        if (_gps == null) { return null; }
        if (key.equals("speed")) { return _gps.speed; }
        if (key.equals("heading") && _gps.heading != null &&
            _gps.speed != null && _gps.speed >= 1.0) {
            var degrees = Math.toDegrees(_gps.heading);
            return degrees < 0 ? degrees + 360 : degrees;
        }
        return null;
    }

    function value(key as String) {
        if (demo) { return remoteValue(key); }
        if (mode == 0) { return localValue(key); }
        var remote = remoteValue(key);
        if (mode == 1) { return remote; }
        return remote != null ? remote : localValue(key);
    }

    function valueOrigin(key as String) {
        if (demo) { return "D"; }
        if (mode == 0) { return "G"; }
        if (mode == 1) { return "X"; }
        return remoteValue(key) != null ? "X" : "G";
    }
}
