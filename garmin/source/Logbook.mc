import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;

// Pilot's personal log kept on the watch. It is not an IGC record: the official
// flight log stays with XCSoar.
//
// Flight record: [start (epoch s), type, competition, minutes, km, points,
//                 right thermals, left thermals, best average climb or null]
class Logbook {
    const LOCAL = 0;
    const COMPETITION = 1;
    const INSTRUCTION = 2;
    const NAVIGATION = 3;

    const MAX_FLIGHTS = 150;    // Older ones are folded into the totals.
    const MAX_COMPETITIONS = 20;
    const AUTO_MIN_SECONDS = 180;

    var type = 0;               // Applied to the next saved flight.
    var competition = "";
    var competitions as Array = [];
    var began = false;          // A flight started; the session clears its own data.

    private var _prefix;
    private var _flights as Array = [];
    private var _old as Array;  // Totals of flights no longer listed.
    private var _start = null;
    private var _manual = false;
    private var _meters = 0.0;
    private var _points = 0;
    private var _right = 0;
    private var _left = 0;
    private var _best = null;
    private var _last as Array? = null;
    private var _wasStill = false;
    private var _stillSince = null;
    private var _stillAltitude = 0;

    function initialize(prefix as String) {
        _prefix = prefix;
        var flights = Storage.getValue(_prefix + "flights");
        if (flights instanceof Array) { _flights = flights; }
        var names = Storage.getValue(_prefix + "comps");
        if (names instanceof Array) { competitions = names; }
        var old = Storage.getValue(_prefix + "old");
        _old = old instanceof Array ? old : emptyTotals();
        var saved = Storage.getValue(_prefix + "type");
        if (saved instanceof Number && saved >= 0 && saved <= 3) { type = saved; }
        var name = Storage.getValue(_prefix + "comp");
        if (name instanceof String) { competition = name; }
    }

    function typeName(value) {
        if (value == COMPETITION) { return L.t("COMPETICAO"); }
        if (value == INSTRUCTION) { return L.t("INSTRUCAO"); }
        if (value == NAVIGATION) { return L.t("NAVEGACAO"); }
        return L.t("VOO LOCAL");
    }

    function cycleType() as Void {
        type = (type + 1) % 4;
        Storage.setValue(_prefix + "type", type);
    }

    function selectCompetition(name as String) as Void {
        competition = name;
        Storage.setValue(_prefix + "comp", name);
    }

    // "" (none) and then each saved name, in turn.
    function nextCompetition(current as String) as String {
        if (competitions.size() == 0) { return ""; }
        var index = competitions.indexOf(current) + 1;
        return index < competitions.size() ? competitions[index] as String : "";
    }

    function addCompetition(name as String) as Void {
        if (name.length() == 0) { return; }
        if (name.length() > 16) { name = name.substring(0, 16) as String; }
        if (competitions.indexOf(name) < 0) {
            competitions.add(name);
            if (competitions.size() > MAX_COMPETITIONS) { competitions = competitions.slice(1, null); }
            Storage.setValue(_prefix + "comps", competitions);
        }
        selectCompetition(name);
        type = COMPETITION;
        Storage.setValue(_prefix + "type", type);
    }

    function isFlying() { return _start != null; }

    function begin(manual) as Void {
        if (_start != null) { return; }
        _start = Time.now().value();
        began = true;
        _manual = manual;
        _meters = 0.0;
        _points = 0;
        _right = 0;
        _left = 0;
        _best = null;
        _last = null;
        _stillSince = null;
        _wasStill = false;
    }

    function finish() as Void { save(Time.now().value(), 0); }

    // App is closing: keep the flight, unless it is a short automatic one.
    function close() as Void { save(Time.now().value(), _manual ? 0 : AUTO_MIN_SECONDS); }

    private function save(end, minSeconds) as Void {
        if (_start == null) { return; }
        var seconds = end - _start;
        if (seconds >= minSeconds) {
            _flights.add([_start, type, type == COMPETITION ? competition : "",
                seconds / 60, _meters / 1000.0, _points, _right, _left, _best]);
            if (_flights.size() > MAX_FLIGHTS) {
                accumulate(_old, _flights[0] as Array);
                _flights = _flights.slice(1, null);
                Storage.setValue(_prefix + "old", _old);
            }
            Storage.setValue(_prefix + "flights", _flights);
        }
        _start = null;
    }

    // One call per good GPS fix: detects take-off and landing, adds distance.
    function sample(lat, lon, altitude, speed) as Void {
        var now = Time.now().value();
        if (_start == null) {
            if (speed < 3) {
                _wasStill = true;
            } else if (speed > 15 && _wasStill) {
                begin(false);
            }
            return;
        }
        if (speed >= 3) {
            if (_last != null) { _meters += meters(_last[0], _last[1], lat, lon); }
            _last = [lat, lon];
            _stillSince = null;
        } else if (_stillSince == null || (altitude - _stillAltitude).abs() > 10) {
            _stillSince = now;
            _stillAltitude = altitude;
        } else if (now - _stillSince >= 120) {
            save(_stillSince, _manual ? 0 : AUTO_MIN_SECONDS);
            _wasStill = true;
        }
    }

    function addThermal(right, climb) as Void {
        if (_start == null) { return; }
        if (right) { _right += 1; } else { _left += 1; }
        if (_best == null || climb > _best) { _best = climb; }
    }

    function setPoints(points) as Void {
        if (_start != null) { _points = points; }
    }

    function meters(lat1, lon1, lat2, lon2) {
        var a1 = Math.toRadians(lat1);
        var a2 = Math.toRadians(lat2);
        var a = Math.pow(Math.sin((a2 - a1) / 2), 2) + Math.cos(a1) * Math.cos(a2) *
            Math.pow(Math.sin(Math.toRadians(lon2 - lon1) / 2), 2);
        return 12742000 * Math.asin(Math.sqrt(a));
    }

    function count() { return _flights.size(); }
    function flight(index) as Array { return _flights[index] as Array; }

    // Correct the type or competition of a saved flight.
    function retype(index) as Void {
        var record = flight(index);
        record[1] = ((record[1] as Number) + 1) % 4;
        record[2] = record[1] == COMPETITION ? competition : "";
        Storage.setValue(_prefix + "flights", _flights);
    }

    function recompete(index) as Void {
        var record = flight(index);
        record[1] = COMPETITION;
        record[2] = nextCompetition(record[2] as String);
        Storage.setValue(_prefix + "flights", _flights);
    }

    function remove(index) as Void {
        _flights.remove(_flights[index]);
        Storage.setValue(_prefix + "flights", _flights);
    }

    // [flights, minutes, km, local, competition, instruction, navigation,
    //  points, right thermals, left thermals]
    function totals() as Array {
        var sum = _old.slice(0, null);
        for (var i = 0; i < _flights.size(); i += 1) { accumulate(sum, _flights[i] as Array); }
        return sum;
    }

    private function emptyTotals() as Array { return [0, 0, 0.0, 0, 0, 0, 0, 0, 0, 0]; }

    private function accumulate(sum as Array, record as Array) as Void {
        sum[0] += 1;
        sum[1] += record[3];
        sum[2] += record[4];
        var slot = 3 + (record[1] as Number);
        sum[slot] += 1;
        sum[7] += record[5];
        sum[8] += record[6];
        sum[9] += record[7];
    }
}
