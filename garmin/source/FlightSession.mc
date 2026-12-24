import Toybox.Activity;
import Toybox.Application.Storage;
import Toybox.Attention;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.Sensor;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

// Reports whether a command left the watch; XCSoar still has to confirm it.
class CommandListener extends Communications.ConnectionListener {
    private var _session;

    function initialize(session) {
        ConnectionListener.initialize();
        _session = session;
    }

    function onComplete() as Void { _session.commandDone(true); }
    function onError() as Void { _session.commandDone(false); }
}

// Single session shared by all pages; changing a page does not restart GPS.
// Phone telemetry is intentionally not treated as an IGC record.
class FlightSession {
    const FIX_TIMEOUT_MS = 5000;
    const PACKET_TIMEOUT_MS = 5000;
    const BAND_M = 400; // Altitude band for the flight statistics.

    // Arm command progress.
    const CMD_IDLE = 0;
    const CMD_CONFIRM = 1;
    const CMD_SENDING = 2;
    const CMD_SENT = 3;
    const CMD_FAILED = 4;
    const CMD_UNCONFIRMED = 5;

    var mode = 2; // 0 Garmin, 1 XCSoar, 2 Hibrido
    var autoThermal = true;
    var sound = true;                    // Vario beeps.
    var pitch = 1;                       // Beeps: 0 low, 1 middle, 2 high.
    var screen = 60;                     // Brightness held in flight, %; 0 = off.
    private var _varioSound;
    var recorder;                        // Garmin activity of the flight.
    private var _circling;
    var imperial = false;
    var demo = false; // Screen review only. Never saved, off at every start.
    var home as Array<Numeric>? = null;  // Take-off point [lat, lon, GPS altitude], kept between starts.
    var packetCount = 0;
    var rejectedPackets = 0;
    var gpsEvents = 0;
    var gpsQuality = Position.QUALITY_NOT_AVAILABLE;
    var lastSequence = -1;
    var sessionId = null;
    var log;                             // Pilot logbook.
    var ballast;                         // Water ballast countdown.
    var gate;                            // Start gate clock.
    private var _gateLeft = null;        // Last value, to warn once.
    private var _ballastLeft = null;     // Last value, to warn once.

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
    private var _ground as Array<Numeric>? = null;    // Candidate take-off point while standing still.
    private var _groundSince = 0;
    private var _tookOff = false;
    private var _climb as Dictionary = {}; // band => [vario sum, samples]
    private var _wind as Dictionary = {};  // band => [from deg, m/s], latest
    private var _legs as Array = [];
    private var _legMeters as Array = [];
    private var _thermals as Array = []; // [right turn?, average climb, seconds]
    private var _airSeconds = 0;         // This flight, and how much of it
    private var _circlingSeconds = 0;    // was spent turning in lift.
    private var _lastVarios as Array = []; // One per second, newest last.
    private var _turnDegrees = 0;        // Climb being flown: signed turn,
    private var _turnClimb = 0.0;        // vario sum and number of samples.
    private var _turnSamples = 0;
    private var _turnHeading = null;
    private var _climbStart = null;
    private var _climbLast = 0;
    private var _average = 0.0;
    var command = 0;
    private var _commandAt = 0;
    private var _commandId = 0;
    private var _demoArmed = false;
    private var _armedSeen = null; // Last state XCSoar reported.
    private var _wantArmed = null; // State requested from the watch, not yet confirmed.
    private var _notice = null;
    private var _noticeAt = 0;
    private var _lastEventId = -1;
    private var _planes as Array = [];  // Offered by the phone.
    private var _fields as Array = [];
    private var _plane = "";
    private var _tasks as Array = [];
    private var _task = "";
    private var _field = "";
    private var _preview = 0;     // Task points ahead of the active one on screen.
    private var _previewAt = 0;
    private var _taskIndex = -1;

    function initialize() {
        _timer = new Timer.Timer();
        _varioSound = new VarioSound(self);
        recorder = new FlightRecorder();
        _circling = new Circling();
        if (Storage.getValue("vario_sound") == false) { sound = false; }
        var savedScreen = Storage.getValue("screen_flight");
        if (savedScreen instanceof Number) { screen = savedScreen; }
        var savedPitch = Storage.getValue("vario_pitch");
        if (savedPitch instanceof Number) { pitch = savedPitch; }
        log = new Logbook("log_");
        ballast = new Ballast("ballast_");
        gate = new Gate("gate_");
        gate.expire(Time.now().value());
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
        var savedHome = Storage.getValue("home_v1");
        if (savedHome instanceof Array && savedHome.size() == 3) {
            home = savedHome as Array<Numeric>;
        }
    }

    // Nothing from the flight before carries into the statistics or the start.
    function newFlight() as Void {
        log.began = false;
        _climb = {};
        _wind = {};
        _legs = [];
        _legMeters = [];
        _thermals = [];
        _airSeconds = 0;
        _circlingSeconds = 0;
        _lastVarios = [];
        _turnDegrees = 0;
        _turnClimb = 0.0;
        _turnSamples = 0;
        _turnHeading = null;
        _climbStart = null;
        _average = 0.0;
        _preview = 0;
        _taskIndex = -1;
        gate.newFlight(Time.now().value());
    }

    // The start gate is for competitions. An announced one stays on screen.
    function hasGate() {
        return demo || log.type == log.COMPETITION || gate.openAt != null;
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

    function toggleSound() as Void {
        sound = !sound;
        Storage.setValue("vario_sound", sound);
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
        _varioSound.start();
        onTick();
    }

    function stop() as Void {
        if (!_running) { return; }
        _running = false;
        closeClimb();
        log.close();
        recorder.sync(false);
        _timer.stop();
        _varioSound.stop();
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
            watchTakeoff();
            var point = currentPoint();
            if (point != null && info.speed != null) {
                log.sample(point[0], point[1], point[2], info.speed);
            }
        } else {
            _gps = null;
        }
        WatchUi.requestUpdate();
    }

    private function currentPoint() as Array<Numeric>? {
        if (_gps == null || _gps.position == null || _gps.altitude == null) { return null; }
        var degrees = _gps.position.toDegrees();
        return [(degrees as Array)[0], (degrees as Array)[1], _gps.altitude] as Array<Numeric>;
    }

    function markHome() as Void {
        var point = currentPoint();
        if (point == null) { return; }
        home = point;
        Storage.setValue("home_v1", home);
        WatchUi.requestUpdate();
    }

    // Take-off = 30 s standing still at a steady altitude, then over 15 m/s.
    // The altitude test keeps a slow ground speed in wind or wave from moving home.
    private function watchTakeoff() as Void {
        var point = currentPoint();
        if (_tookOff || point == null || _gps.speed == null) { return; }
        var now = System.getTimer();
        if (_gps.speed < 3) {
            if (_ground == null || (point[2] - _ground[2]).abs() > 10) {
                _ground = point;
                _groundSince = now;
            }
        } else if (_gps.speed > 15 && _ground != null) {
            if (now - _groundSince >= 30000) {
                home = _ground;
                Storage.setValue("home_v1", home);
                _tookOff = true;
            }
            _ground = null;
        }
    }

    function homeDistance() {
        var remote = xcHome("home_distance_m", 0, 2000000);
        return remote != null ? remote : distanceTo(home);
    }

    function homeBearing() {
        var remote = xcHome("home_bearing_deg", 0, 360);
        return remote != null ? remote : bearingTo(home);
    }

    // Point 0, the start: from XCSoar, else the marked place, else take-off.
    function zeroDistance() {
        var remote = xcHome("start_distance_m", 0, 2000000);
        return remote != null ? remote : distanceTo(gate.zero != null ? gate.zero : home);
    }

    function zeroBearing() {
        var remote = xcHome("start_bearing_deg", 0, 360);
        return remote != null ? remote : bearingTo(gate.zero != null ? gate.zero : home);
    }

    // Stores where the watch is now as the start point. False without GPS.
    function markZero() {
        var here = currentPoint();
        if (here == null) { return false; }
        gate.setZero([here[0], here[1]]);
        return true;
    }

    private function distanceTo(target as Array?) {
        var here = currentPoint();
        if (target == null || here == null) { return null; }
        var lat1 = Math.toRadians(here[0]);
        var lat2 = Math.toRadians(target[0]);
        var a = Math.pow(Math.sin((lat2 - lat1) / 2), 2) + Math.cos(lat1) * Math.cos(lat2) *
            Math.pow(Math.sin(Math.toRadians(target[1] - here[1]) / 2), 2);
        return 12742000 * Math.asin(Math.sqrt(a));
    }

    private function bearingTo(target as Array?) {
        var here = currentPoint();
        if (target == null || here == null) { return null; }
        var lat1 = Math.toRadians(here[0]);
        var lat2 = Math.toRadians(target[0]);
        var dLon = Math.toRadians(target[1] - here[1]);
        var degrees = Math.toDegrees(Math.atan2(Math.sin(dLon) * Math.cos(lat2),
            Math.cos(lat1) * Math.sin(lat2) - Math.sin(lat1) * Math.cos(lat2) * Math.cos(dLon)));
        return degrees < 0 ? degrees + 360 : degrees;
    }

    // Arrival height needs polar, wind and terrain, so only XCSoar provides it.
    function homeArrival() { return xcHome("home_arrival_m", -12000, 12000); }

    function homeEstimated() {
        var data = demo ? null : packet();
        return data != null && (data as Dictionary)["home_estimate"] == true;
    }

    // Glide needed to reach take-off elevation: geometry only, no safety margin.
    function homeGlideNeeded() {
        if (demo) { return 22; }
        var distance = homeDistance();
        var here = currentPoint();
        if (distance == null || home == null || here == null) { return null; }
        var height = here[2] - home[2];
        if (height < 30) { return null; }
        var ratio = distance / height;
        return ratio <= 99 ? ratio : null;
    }

    private function xcHome(key, low, high) {
        if (mode == 0 && !demo) { return null; }
        return validRemoteNumber(key, low, high);
    }

    // Runtime type/ordering validation is performed before accepting packets.
    // The mobile companion is not yet delivered; normally this remains at RX 0.
    function onPhoneMessage(message as Communications.PhoneAppMessage) as Void {
        receive(message.data);
    }

    function receive(data) as Void {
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
            _climb = {};
            _wind = {};
            _legs = [];
            _legMeters = [];
            _lastEventId = -1;
            _taskIndex = -1;
            _armedSeen = null;
            lastSequence = -1;
            _thermalHits = 0;
            _thermalActive = false;
        }
        if (seq <= lastSequence) { rejectedPackets += 1; return; }
        lastSequence = seq;
        _remote = data;
        keepChoices(data);
        _lastPacketAt = System.getTimer();
        packetCount += 1;
        if (!demo) { collectStats(data); }
        readEvent(data);
        syncArmed(data);
        var index = data["task_index"];
        if (index instanceof Number && index != _taskIndex) {
            // The task moved on: the point being flown was reached.
            if (_taskIndex >= 0 && index > _taskIndex) { pointReached(data, _taskIndex); }
            _taskIndex = index;
            _preview = 0; // XCSoar advanced: back to the point being flown.
        }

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

    // History is built here from live telemetry, since it outlives each packet.
    private function collectStats(data as Dictionary) as Void {
        var legs = data["leg_speeds_mps"];
        if (legs instanceof Array) { _legs = legs; }
        var meters = data["leg_distances_m"];
        if (meters instanceof Array) { _legMeters = meters; }

        var points = validRemoteNumber("score_points", 0, 100000);
        if (points != null) { log.setPoints(points.toNumber()); }

        var altitude = validRemoteNumber("alt_m", 0, 12000);
        if (altitude == null) { return; }
        var band = (altitude / BAND_M).toNumber();

        var vario = validRemoteNumber("vario_mps", -30, 30);
        if (data["circling"] == true && vario != null) {
            var sum = _climb.hasKey(band) ? _climb[band] as Array : [0.0, 0];
            _climb[band] = [(sum[0] as Float) + vario, (sum[1] as Number) + 1];
        }
        var from = validRemoteNumber("wind_from_deg", 0, 360);
        var speed = validRemoteNumber("wind_mps", 0, 100);
        if (from != null && speed != null) { _wind[band] = [from, speed]; }
    }

    // A thermal is climb kept up until it stops: it ends after 20 s without
    // lift and counts if it lasted 30 s, averaged over 0.3 m/s and turned at
    // least one full circle, which gives its side and leaves the aerotow out. Fed once a second, with
    // XCSoar or Garmin values.
    function feedClimb(vario, heading, now) as Void {
        var lifting = vario != null && vario > 0.2;
        if (_climbStart == null) {
            if (!lifting) { return; }
            _climbStart = now;
            _climbLast = now;
            _turnDegrees = 0;
            _turnHeading = null;
            _turnClimb = 0.0;
            _turnSamples = 0;
        } else if (!lifting && now - _climbLast > 20000) {
            closeClimb();
            return;
        }
        if (heading != null) {
            if (_turnHeading != null) {
                var step = heading - _turnHeading;
                if (step > 180) { step -= 360; }
                if (step < -180) { step += 360; }
                _turnDegrees += step;
            }
            _turnHeading = heading;
        }
        if (vario != null) {
            _turnClimb += vario;
            _turnSamples += 1;
        }
        if (lifting) {
            // The average stops at the last lift, not at the search after it.
            _climbLast = now;
            _average = _turnClimb / _turnSamples;
        }
    }

    // Integrated climb: what the air actually gave over the last 30 s.
    function feedIntegrator(vario) as Void {
        if (vario == null) { _lastVarios = []; return; }
        _lastVarios.add(vario);
        if (_lastVarios.size() > 30) { _lastVarios = _lastVarios.slice(1, null); }
    }

    function integratedClimb() {
        if (demo) { return 1.8; }
        var count = _lastVarios.size();
        if (count == 0) { return null; }
        var sum = 0.0;
        for (var i = 0; i < count; i += 1) { sum += _lastVarios[i] as Numeric; }
        return sum / count;
    }

    // Share of the flight spent circling; null in the first minute.
    function circlingPercent() {
        if (demo) { return 27; }
        if (_airSeconds < 60) { return null; }
        return (100.0 * _circlingSeconds / _airSeconds + 0.5).toNumber();
    }

    // Strongest thermal of the day: best average among the finished ones.
    function bestThermal() {
        var list = thermalsByClimb();
        return list.size() == 0 ? null : (list[0] as Array)[1];
    }

    function closeClimb() as Void {
        if (_climbStart == null) { return; }
        var length = _climbLast - _climbStart;
        _climbStart = null;
        if (length < 30000 || _average < 0.3 || _turnDegrees.abs() < 360) { return; }
        _thermals.add([_turnDegrees > 0, _average, length / 1000]);
        log.addThermal(_turnDegrees > 0, _average);
    }

    // Finished thermals, best average climb first: [right turn?, climb, seconds].
    function thermalsByClimb() as Array {
        if (demo) {
            return [[true, 2.8, 420], [false, 2.4, 300], [true, 1.9, 260],
                    [true, 1.6, 200], [false, 0.8, 90]];
        }
        var sorted = [];
        for (var i = 0; i < _thermals.size(); i += 1) {
            var item = _thermals[i] as Array;
            var at = 0;
            while (at < sorted.size() && (sorted[at] as Array)[1] >= item[1]) { at += 1; }
            sorted = sorted.slice(0, at).add(item).addAll(sorted.slice(at, null));
        }
        return sorted;
    }

    // [[band floor in m, average climb]], highest band first.
    function climbBands() as Array {
        if (demo) { return [[1600, 1.2], [1200, 2.1], [800, 2.6], [400, 1.4]]; }
        var rows = [];
        for (var band = 30; band >= 0; band -= 1) {
            if (_climb.hasKey(band)) {
                var sum = _climb[band] as Array;
                rows.add([band * BAND_M, (sum[0] as Float) / (sum[1] as Number)]);
            }
        }
        return rows;
    }

    // [[band floor in m, wind from deg, wind m/s]], highest band first.
    function windBands() as Array {
        if (demo) {
            return [[1600, 330, 5.0], [1200, 320, 4.2], [800, 315, 3.3], [400, 300, 2.8]];
        }
        var rows = [];
        for (var band = 30; band >= 0; band -= 1) {
            if (_wind.hasKey(band)) {
                var wind = _wind[band] as Array;
                rows.add([band * BAND_M, wind[0], wind[1]]);
            }
        }
        return rows;
    }

    function legSpeeds() as Array {
        return demo ? [22.2, 25.0, 19.4] : _legs;
    }

    // Distance flown in each leg, same order as the speeds.
    function legDistances() as Array {
        return demo ? [32000, 41000, 27500] : _legMeters;
    }

    // --- Notifications and arming -----------------------------------------

    // XCSoar owns the arm state: the watch follows every change, whether it was
    // made on the phone or requested from here.
    private function syncArmed(data as Dictionary) as Void {
        var state = data["armed"];
        if (!(state instanceof Boolean)) { return; }
        var changed = _armedSeen != null && state != _armedSeen;
        _armedSeen = state;
        if (_wantArmed != null && state == _wantArmed) {
            _wantArmed = null;
            setCommand(CMD_IDLE);
        } else if (changed && command == CMD_CONFIRM) {
            // Changed on the phone meanwhile: a second press would undo it.
            setCommand(CMD_IDLE);
        }
        if (changed) {
            notify(state ? L.t("REGISTRADO") : L.t("SEM REGISTRO"));
            if (state) { beep(false); }
        }
    }

    private function readEvent(data as Dictionary) as Void {
        var id = data["event_id"];
        var message = data["event"];
        if (!(id instanceof Number) || !(message instanceof String) || id <= _lastEventId) {
            return;
        }
        _lastEventId = id;
        var shown = L.t(message) as String;
        notify(shown.length() > 18 ? shown.substring(0, 18) : shown);
    }

    private function pointReached(data as Dictionary, index) as Void {
        var points = data["task_points"];
        var name = L.t("PONTO");
        if (points instanceof Array && index < points.size() && points[index] instanceof Array) {
            var first = (points[index] as Array)[0];
            if (first instanceof String) {
                name = first.length() > 8 ? first.substring(0, 8) as String : first;
            }
        }
        notify(name + L.t(" BATIDO"));
        beep(false);
    }

    // Long alarm (gate open) or short alert (armed, point reached). Sounds even
    // with the vario muted, and holds the vario beeps so they do not cut it off.
    private function beep(alarm) as Void {
        if (!(Attention has :playTone) || !(Attention has :ToneProfile)) { return; }
        var tones = alarm
            ? [new Attention.ToneProfile(VarioSound.tuned(2000, pitch), 350),
                new Attention.ToneProfile(VarioSound.tuned(1200, pitch), 350)]
            : [new Attention.ToneProfile(VarioSound.tuned(2400, pitch), 120),
                new Attention.ToneProfile(VarioSound.tuned(3200, pitch), 150)];
        _varioSound.hold(alarm ? 3000 : 600);
        Attention.playTone({:toneProfile => tones, :repeatCount => alarm ? 3 : 0});
    }

    function nextLanguage() as Void {
        L.next();
        notify(L.name());
        WatchUi.requestUpdate();
    }

    // Asks for the screen to stay lit while flying. AMOLED watches limit how long
    // an app may hold it and throw; the watch's Always On setting covers the rest.
    private function keepScreenOn() as Void {
        if (screen == 0 || demo || !log.isFlying() || !(Attention has :backlight)) { return; }
        try {
            // Brightness levels only exist from Connect IQ 3.2.1.
            var v = System.getDeviceSettings().monkeyVersion;
            if (v[0] * 10000 + v[1] * 100 + v[2] >= 30201) {
                Attention.backlight(screen / 100.0);
            } else {
                Attention.backlight(true);
            }
        } catch (e) {
        }
    }

    function screenName() {
        return screen == 0 ? L.t("Do relogio") : screen.format("%d") + "%";
    }

    // 30, 60, 100 % and left to the watch.
    function nextScreen() as Void {
        screen = screen == 30 ? 60 : (screen == 60 ? 100 : (screen == 100 ? 0 : 30));
        Storage.setValue("screen_flight", screen);
        notify(L.t("TELA ") + screenName());
    }

    function pitchName() {
        return pitch == 0 ? L.t("Grave") : (pitch == 2 ? L.t("Agudo") : L.t("Medio"));
    }

    function nextPitch() as Void {
        pitch = (pitch + 1) % 3;
        Storage.setValue("vario_pitch", pitch);
        testSound();
    }

    // Vario beeps, the short alert and the long alarm in a row, so the pilot can
    // check on the ground. The screen says why when nothing can be heard.
    function testSound() as Void {
        if (!(Attention has :playTone) || !(Attention has :ToneProfile)) {
            notify(L.t("SEM SOM"));
        } else if (!System.getDeviceSettings().tonesOn) {
            notify(L.t("SONS DESLIGADOS"));
        } else {
            var tones = [];
            var notes = [[1140, 100], [0, 450], [1140, 100], [0, 450], [1140, 100], [0, 800],
                         [2400, 120], [3200, 150], [0, 800],
                         [2000, 350], [1200, 350], [2000, 350], [1200, 350]];
            for (var i = 0; i < notes.size(); i += 1) {
                var note = notes[i] as Array<Number>;
                tones.add(new Attention.ToneProfile(VarioSound.tuned(note[0], pitch), note[1]));
            }
            _varioSound.hold(6000);
            notify(L.t("TESTANDO SOM"));
            Attention.playTone({:toneProfile => tones});
        }
        WatchUi.requestUpdate();
    }

    private function notify(message) as Void {
        _notice = message;
        _noticeAt = System.getTimer();
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(100, 700)]);
        }
        WatchUi.requestUpdate();
    }

    function notice() { return _notice; }

    // true / false as reported by XCSoar, null when unknown.
    function armed() {
        if (demo) { return _demoArmed; }
        var data = packet();
        if (data == null) { return null; }
        var state = (data as Dictionary)["armed"];
        return state instanceof Boolean ? state : null;
    }

    function waypointType() {
        var data = packet();
        if (data == null) { return null; }
        var type = (data as Dictionary)["wpt_type"];
        return type instanceof String ? type : null;
    }

    // --- Looking ahead in the task ---------------------------------------
    // View only: the active point is XCSoar's and is never changed from here.

    // [[name, distance m, arrival m], ...] and the active index, or null.
    private function task() as Array? {
        if (mode == 0 && !demo) { return null; }
        var data = packet();
        if (data == null) { return null; }
        var points = (data as Dictionary)["task_points"];
        var index = (data as Dictionary)["task_index"];
        if (!(points instanceof Array) || !(index instanceof Number) ||
            index < 0 || index >= points.size()) {
            return null;
        }
        return [points, index];
    }

    // [name, distance, arrival, number, total, is a look ahead], or null.
    function shownPoint() as Array? {
        var current = task();
        if (current == null) { return null; }
        var points = current[0] as Array;
        var index = current[1] as Number;
        var ahead = index + _preview < points.size() ? _preview : 0;
        var point = points[index + ahead];
        if (!(point instanceof Array) || point.size() < 3 || !(point[0] instanceof String)) {
            return null;
        }
        var name = point[0] as String;
        if (name.length() > 8) { name = name.substring(0, 8) as String; }
        return [name, asNumber(point[1]), asNumber(point[2]),
            index + ahead + 1, points.size(), ahead > 0];
    }

    private function asNumber(n) {
        return n instanceof Number || n instanceof Float || n instanceof Double ? n : null;
    }

    // Next point ahead, wrapping back to the active one. False without a task.
    function lookAhead() {
        var current = task();
        if (current == null) { return false; }
        var left = (current[0] as Array).size() - (current[1] as Number);
        _preview = (_preview + 1) % left;
        _previewAt = System.getTimer();
        WatchUi.requestUpdate();
        return true;
    }

    // True when there was a look ahead to leave.
    function lookBack() {
        if (_preview == 0) { return false; }
        _preview = 0;
        WatchUi.requestUpdate();
        return true;
    }

    function ballastLeft() { return ballast.left(Time.now().value()); }

    function ballastPressed() as Void {
        ballast.toggle(Time.now().value());
        WatchUi.requestUpdate();
    }

    // Warns at 30 s and when empty, and closes the countdown at zero.
    private function watchBallast() as Void {
        var left = ballastLeft();
        if (ballast.isOpen() && left != null) {
            if (left == 0) {
                ballast.toggle(Time.now().value());
                notify(L.t("LASTRO VAZIO"));
            } else if (left <= 30 && _ballastLeft != null && _ballastLeft > 30) {
                notify(L.t("LASTRO 30 s"));
            }
        }
        _ballastLeft = left;
    }

    function gatePressed() {
        var done = gate.press(Time.now().value());
        WatchUi.requestUpdate();
        return done;
    }

    // Warns 5 min and 1 min before the gate opens, and when it does.
    private function watchGate() as Void {
        var left = gate.toOpen(Time.now().value());
        if (left != null && _gateLeft != null) {
            if (left <= 0 && _gateLeft > 0) {
                notify(L.t("FAIXA ABERTA"));
                beep(true);
            } else if (left <= 60 && _gateLeft > 60) {
                notify(L.t("FAIXA EM 1 MIN"));
            } else if (left <= 300 && _gateLeft > 300) {
                notify(L.t("FAIXA EM 5 MIN"));
            }
        }
        _gateLeft = left;
    }

    // Point 01 from XCSoar when the link sends it, else as typed from the briefing.
    function startPoint() {
        var data = mode == 0 && !demo ? null : packet();
        var name = data == null ? null : (data as Dictionary)["first_wpt"];
        if (name instanceof String) {
            return name.length() > 8 ? name.substring(0, 8) : name;
        }
        return "".equals(gate.point) ? null : gate.point;
    }

    function startBearing() {
        var remote = mode == 0 && !demo ? null : validRemoteNumber("first_bearing_deg", 0, 360);
        return remote != null ? remote : gate.bearing;
    }

    // The lists come only in some packets, so the last ones are kept.
    private function keepChoices(data as Dictionary) as Void {
        var list = data["planes"];
        if (list instanceof Array) { _planes = list; }
        list = data["fields"];
        if (list instanceof Array) { _fields = list; }
        list = data["tasks"];
        if (list instanceof Array) { _tasks = list; }
        var name = data["task"];
        if (name instanceof String) { _task = name; }
        name = data["plane"];
        if (name instanceof String) { _plane = name; }
        name = data["field"];
        if (name instanceof String) { _field = name; }
    }

    function choices(what) as Array {
        return what.equals("plane") ? _planes : what.equals("task") ? _tasks : _fields;
    }

    function chosen(what) as String {
        return what.equals("plane") ? _plane : what.equals("task") ? _task : _field;
    }

    function pick(what, name as String) as Void {
        if (what.equals("plane")) { _plane = name; }
        else if (what.equals("task")) { _task = name; }
        else { _field = name; }
        Communications.transmit({
            "v" => 1, "type" => "select", "what" => what, "name" => name
        }, null, new PickListener(self));
    }

    function pickSent(ok) as Void {
        notify(L.t(ok ? "ENVIADO" : "FALHA NO ENVIO"));
    }

    // First press asks for confirmation, the second one sends.
    function armPressed() as Void {
        if (!demo && !hasRemote()) {
            setCommand(CMD_FAILED);
        } else if (command != CMD_CONFIRM) {
            if (command != CMD_SENDING) { setCommand(CMD_CONFIRM); }
        } else if (demo) {
            _demoArmed = !_demoArmed;
            setCommand(CMD_IDLE);
            notify(_demoArmed ? L.t("REGISTRADO (DEMO)") : L.t("CANCELADO (DEMO)"));
            if (_demoArmed) { beep(false); }
        } else {
            _commandId += 1;
            _wantArmed = armed() != true;
            setCommand(CMD_SENDING);
            Communications.transmit({
                "v" => 1, "type" => "command",
                "cmd" => _wantArmed ? "arm" : "disarm",
                "sid" => sessionId, "cmd_id" => _commandId
            }, null, new CommandListener(self));
        }
    }

    function commandDone(ok) as Void {
        if (_wantArmed == null) { return; } // XCSoar already confirmed it.
        if (!ok) { _wantArmed = null; }
        setCommand(ok ? CMD_SENT : CMD_FAILED);
    }

    private function setCommand(state) as Void {
        command = state;
        _commandAt = System.getTimer();
        WatchUi.requestUpdate();
    }

    function onTick() as Void {
        var now = System.getTimer();
        keepScreenOn();
        if (_preview != 0 && now - _previewAt > 15000) { _preview = 0; }
        var waited = now - _commandAt;
        if ((command == CMD_SENDING || command == CMD_SENT) && waited > 10000) {
            _wantArmed = null;
            setCommand(CMD_UNCONFIRMED);
        } else if ((command == CMD_CONFIRM && waited > 4000) ||
            (command != CMD_IDLE && waited > 10000)) {
            command = CMD_IDLE;
        }
        if (_notice != null && now - _noticeAt > 6000) { _notice = null; }
        watchBallast();
        watchGate();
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
        if (activity != null && activity has :rawAmbientPressure) {
            recorder.feed(activity.rawAmbientPressure);
        }
        if (log.began) { newFlight(); }
        if (!demo && log.isFlying()) {
            _airSeconds += 1;
            if (_circling.active) { _circlingSeconds += 1; }
        }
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
        if (!demo) {
            feedClimb(value("vario"), value("heading"), now);
            feedIntegrator(value("vario"));
            _circling.feed(localValue("heading"), localValue("speed"));
        }
        var change = recorder.sync(log.isFlying());
        if (change == :started) {
            _airSeconds = 0;
            _circlingSeconds = 0;
            notify(L.t("GRAVANDO VOO"));
        }
        if (change == :saved) { notify(L.t("VOO GRAVADO")); }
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
    // The watch's own GPS, or XCSoar's circling flag when the link is up.
    function thermalActive() {
        return _circling.active || (_thermalActive && mode != 0 && hasRemote());
    }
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
            "delta_s" => 260, "flight_s" => 5306, "task_s" => 3472, 
            "task_speed_mps" => 21.7, "glide_ratio" => 38, "wpt_type" => "area",
            "arrival_m" => 420, "home_bearing_deg" => 250, "home_distance_m" => 18200,
            "home_arrival_m" => 310, "task_index" => 1, "task_arrival_m" => -350,
            "first_wpt" => "Ponto 01", "first_bearing_deg" => 146,
            "start_distance_m" => 1200, "start_bearing_deg" => 60,
            "task_points" => [["Largada", 0, 0], ["Ponto 02", 3400, 420],
                ["Ponto 03", 28400, 150], ["Chegada", 51000, -90]],
            "mc_mps" => 1.5, "stf_mps" => 33.3,
            "score_points" => 312, "score_distance_m" => 162000, "score_speed_mps" => 21.7, "thermal_bearing_deg" => 60, "thermal_avg_mps" => 1.8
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
        if (!(name instanceof String)) { return null; }
        return name.length() > 8 ? name.substring(0, 8) : name; // Fits the round display.
    }

    function remoteValue(key as String) {
        if (key.equals("alt")) { return validRemoteNumber("alt_m", -500, 12000); }
        if (key.equals("speed")) { return validRemoteNumber("speed_mps", 0, 150); }
        if (key.equals("heading")) { return validRemoteNumber("heading_deg", 0, 360); }
        if (key.equals("vario")) { return validRemoteNumber("vario_mps", -30, 30); }
        if (key.equals("glide")) { return validRemoteNumber("glide_ratio", 0, 200); }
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
        if (key.equals("glide")) { return localGlide(); }
        if (_gps == null) { return null; }
        if (key.equals("speed")) { return _gps.speed; }
        if (key.equals("heading") && _gps.heading != null &&
            _gps.speed != null && _gps.speed >= 1.0) {
            var degrees = Math.toDegrees(_gps.heading);
            return degrees < 0 ? degrees + 360 : degrees;
        }
        return null;
    }

    // Instantaneous glide over the ground: speed / sink rate. Undefined while
    // climbing or level, and noisy because sink comes from 1 s altitude steps.
    function localGlide() {
        var speed = localValue("speed");
        if (speed == null || speed < 5 || _localVario == null || _localVario > -0.2) {
            return null;
        }
        var ratio = speed / -_localVario;
        return ratio <= 99 ? ratio : null;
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
