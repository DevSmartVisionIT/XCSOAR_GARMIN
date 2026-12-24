import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// Start gate. The committee announces "gate opens in N minutes": one press
// records that moment. A second two-press action records when the pilot
// started. Point 01 can be typed in from the briefing when there is no XCSoar.
// Times are epoch seconds and survive an app restart.
class Gate {
    var minutes = 20;       // Announced delay, briefed before the flight.
    var openAt = null;
    var startedAt = null;
    var point = "";         // Name of task point 01.
    var bearing = null;     // Course from the start to point 01, degrees.
    var zero = null;        // Start point [lat, lon]; null means the take-off place.
    private var _confirmAt = null;
    private var _prefix;

    function initialize(prefix as String) {
        _prefix = prefix;
        var saved = Storage.getValue(_prefix + "min");
        if (saved instanceof Number) { minutes = saved; }
        saved = Storage.getValue(_prefix + "open");
        if (saved instanceof Number) { openAt = saved; }
        saved = Storage.getValue(_prefix + "start");
        if (saved instanceof Number) { startedAt = saved; }
        saved = Storage.getValue(_prefix + "point");
        if (saved instanceof String) { point = saved; }
        saved = Storage.getValue(_prefix + "bearing");
        if (saved instanceof Number) { bearing = saved; }
        saved = Storage.getValue(_prefix + "zero");
        if (saved instanceof Array && saved.size() >= 2) { zero = saved; }
    }

    // Seconds until the gate opens (negative once open), or null if not announced.
    function toOpen(now) { return openAt == null ? null : openAt - now; }

    function counting(now) { return openAt != null && openAt > now; }

    function confirming(now) { return _confirmAt != null && now - _confirmAt <= 4; }

    // START on the page. False while counting down: there is nothing to record.
    function press(now) {
        if (openAt != null && now - openAt > 43200) { cancel(); } // Yesterday's.
        if (openAt == null) {
            openAt = now + minutes * 60;
            startedAt = null;
        } else if (now < openAt) {
            return false;
        } else if (confirming(now)) {
            startedAt = now;    // A restart simply replaces the time.
            _confirmAt = null;
        } else {
            _confirmAt = now;
        }
        save();
        return true;
    }

    // While counting it moves the opening time; otherwise the briefed delay.
    function adjust(step, now) as Void {
        if (counting(now)) {
            openAt += step * 60;
        } else {
            minutes += step;
            if (minutes < 1) { minutes = 1; }
            if (minutes > 120) { minutes = 120; }
        }
        save();
    }

    function turnBearing(step) as Void {
        bearing = ((bearing == null ? 0 : bearing) + step + 360) % 360;
        save();
    }

    function setPoint(name) as Void {
        point = name.length() > 8 ? name.substring(0, 8) as String : name;
        save();
    }

    function setZero(position) as Void {
        zero = position;
        save();
    }

    // A new flight keeps the briefing (delay, point, course) but no times from
    // the flight before. An opening announced on this launch is kept.
    function newFlight(now) as Void {
        if (startedAt != null || (openAt != null && now - openAt > 3600)) { cancel(); }
    }

    // Left over from another day.
    function expire(now) as Void {
        if (openAt != null && now - openAt > 43200) { cancel(); }
    }

    function cancel() as Void {
        openAt = null;
        startedAt = null;
        _confirmAt = null;
        save();
    }

    private function save() as Void {
        Storage.setValue(_prefix + "min", minutes);
        Storage.setValue(_prefix + "point", point);
        keep("open", openAt);
        keep("start", startedAt);
        keep("bearing", bearing);
        keep("zero", zero);
    }

    private function keep(key, value) as Void {
        if (value == null) {
            Storage.deleteValue(_prefix + key);
        } else {
            Storage.setValue(_prefix + key, value);
        }
    }

    static function time(seconds) {
        if (seconds == null) { return "--:--"; }
        var info = Gregorian.info(new Time.Moment(seconds), Time.FORMAT_SHORT);
        return info.hour.format("%02d") + ":" + info.min.format("%02d");
    }
}

module GateMenu {
    function open(session) as Void {
        var gate = session.gate;
        var menu = new WatchUi.Menu2({:title => L.t("LARGADA")});
        menu.addItem(new WatchUi.MenuItem("+1 min", delay(gate), 1, {}));
        menu.addItem(new WatchUi.MenuItem("-1 min", null, -1, {}));
        menu.addItem(new WatchUi.MenuItem("+5 min", null, 5, {}));
        menu.addItem(new WatchUi.MenuItem("-5 min", null, -5, {}));
        menu.addItem(new WatchUi.MenuItem(L.t("Nome do ponto 01"), gate.point, :name, {}));
        menu.addItem(new WatchUi.MenuItem(L.t("Proa +10"), course(gate), :up10, {}));
        menu.addItem(new WatchUi.MenuItem(L.t("Proa -10"), null, :down10, {}));
        menu.addItem(new WatchUi.MenuItem(L.t("Proa +1"), null, :up1, {}));
        menu.addItem(new WatchUi.MenuItem(L.t("Proa -1"), null, :down1, {}));
        menu.addItem(new WatchUi.MenuItem(L.t("Marcar ponto 0"), zeroText(gate), :zero, {}));
        menu.addItem(new WatchUi.MenuItem(L.t("Cancelar aviso"), null, :cancel, {}));
        WatchUi.pushView(menu, new GateDelegate(session, menu), WatchUi.SLIDE_LEFT);
    }

    function delay(gate) {
        var now = Time.now().value();
        return gate.counting(now) ? L.t("Abre ") + Gate.time(gate.openAt)
            : L.t("Aviso de ") + gate.minutes.format("%d") + " min";
    }

    function zeroText(gate) {
        return gate.zero == null ? L.t("Na decolagem") : L.t("Marcado aqui");
    }

    function course(gate) {
        return gate.bearing == null ? "--" : gate.bearing.format("%d") + L.t(" graus");
    }
}

class GateDelegate extends WatchUi.Menu2InputDelegate {
    private var _session;
    private var _gate;
    private var _menu;

    function initialize(session, menu) {
        Menu2InputDelegate.initialize();
        _session = session;
        _gate = session.gate;
        _menu = menu;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :name) {
            if (!(WatchUi has :TextPicker)) { return; } // No keyboard here.
            WatchUi.pushView(new WatchUi.TextPicker(_gate.point), new PointPicker(_gate),
                WatchUi.SLIDE_LEFT);
            return;
        }
        if (id instanceof Number) {
            _gate.adjust(id, Time.now().value());
        } else if (id == :cancel) {
            _gate.cancel();
            item.setSubLabel(L.t("Cancelado"));
        } else if (id == :zero) {
            item.setSubLabel(_session.markZero() ? L.t("Marcado aqui") : L.t("Sem GPS"));
        } else if (id == :up10) {
            _gate.turnBearing(10);
        } else if (id == :down10) {
            _gate.turnBearing(-10);
        } else if (id == :up1) {
            _gate.turnBearing(1);
        } else if (id == :down1) {
            _gate.turnBearing(-1);
        }
        refresh(1, GateMenu.delay(_gate));
        refresh(:up10, GateMenu.course(_gate));
        WatchUi.requestUpdate();
    }

    private function refresh(id, text) as Void {
        var item = _menu.getItem(_menu.findItemById(id));
        if (item != null) { item.setSubLabel(text); }
    }
}

class PointPicker extends WatchUi.TextPickerDelegate {
    private var _gate;

    function initialize(gate) {
        TextPickerDelegate.initialize();
        _gate = gate;
    }

    function onTextEntered(text, changed) {
        _gate.setPoint(text);
        return true;
    }
}
