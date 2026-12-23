import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.WatchUi;

// Water ballast countdown. The watch cannot sense the tanks: it subtracts the
// time the pilot says the valve was open from the configured full dump time.
// State survives an app restart; times are epoch seconds.
class Ballast {
    const MAX_TOTAL = 3600;

    var total = 0;           // Seconds to empty full tanks; 0 = not configured.
    private var _used = 0;   // Seconds already dumped in closed periods.
    private var _openAt = null;
    private var _prefix;

    function initialize(prefix as String) {
        _prefix = prefix;
        var saved = Storage.getValue(_prefix + "total");
        if (saved instanceof Number) { total = saved; }
        saved = Storage.getValue(_prefix + "used");
        if (saved instanceof Number) { _used = saved; }
        saved = Storage.getValue(_prefix + "open");
        if (saved instanceof Number) { _openAt = saved; }
    }

    function isOpen() { return _openAt != null; }

    // Remaining seconds, or null while the total is not configured.
    function left(now) {
        if (total <= 0) { return null; }
        var used = _used + (_openAt == null ? 0 : now - _openAt);
        return used >= total ? 0 : total - used;
    }

    // One press when opening the valve, one when closing it.
    function toggle(now) as Void {
        if (total <= 0) { return; }
        if (_openAt != null) {
            _used += now - _openAt;
            _openAt = null;
        } else if (left(now) > 0) {
            _openAt = now;
        }
        save();
    }

    function adjust(seconds) as Void {
        total += seconds;
        if (total < 0) { total = 0; }
        if (total > MAX_TOTAL) { total = MAX_TOTAL; }
        save();
    }

    // Tanks full again.
    function fill() as Void {
        _used = 0;
        _openAt = null;
        save();
    }

    private function save() as Void {
        Storage.setValue(_prefix + "total", total);
        Storage.setValue(_prefix + "used", _used);
        if (_openAt == null) {
            Storage.deleteValue(_prefix + "open");
        } else {
            Storage.setValue(_prefix + "open", _openAt);
        }
    }

    static function clock(seconds) {
        if (seconds == null) { return "--"; }
        return (seconds / 60).format("%d") + ":" + (seconds % 60).format("%02d");
    }
}

// Long-press UP on the ballast page.
module BallastMenu {
    function open(ballast) as Void {
        var menu = new WatchUi.Menu2({:title => L.t("LASTRO")});
        menu.addItem(new WatchUi.MenuItem(L.t("Tempo total"), Ballast.clock(ballast.total), :total, {}));
        menu.addItem(new WatchUi.MenuItem("+1 min", null, 60, {}));
        menu.addItem(new WatchUi.MenuItem("-1 min", null, -60, {}));
        menu.addItem(new WatchUi.MenuItem("+10 s", null, 10, {}));
        menu.addItem(new WatchUi.MenuItem("-10 s", null, -10, {}));
        menu.addItem(new WatchUi.MenuItem(L.t("Encher"), L.t("Lastro completo"), :fill, {}));
        WatchUi.pushView(menu, new BallastDelegate(ballast, menu), WatchUi.SLIDE_LEFT);
    }
}

class BallastDelegate extends WatchUi.Menu2InputDelegate {
    private var _ballast;
    private var _menu;

    function initialize(ballast, menu) {
        Menu2InputDelegate.initialize();
        _ballast = ballast;
        _menu = menu;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :fill) {
            _ballast.fill();
            item.setSubLabel(L.t("Cheio"));
        } else if (id instanceof Number) {
            _ballast.adjust(id);
        }
        var total = _menu.getItem(_menu.findItemById(:total));
        if (total != null) { total.setSubLabel(Ballast.clock(_ballast.total)); }
        WatchUi.requestUpdate();
    }
}
