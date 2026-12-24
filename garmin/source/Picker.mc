import Toybox.Communications;
import Toybox.Lang;
import Toybox.WatchUi;

// Glider and home field, picked on the watch from the lists the phone reads in
// XCSoar's folders.
module Picker {
    function open(session, what) as Void {
        var names = session.choices(what);
        var title = what.equals("plane") ? "Planador" : what.equals("task") ? "Prova" : "Pista";
        var menu = new WatchUi.Menu2({:title => L.t(title)});
        // Fields and tasks have a default that is not one of the listed names.
        if (names.size() > 0 && !what.equals("plane")) {
            menu.addItem(new WatchUi.MenuItem(
                L.t(what.equals("task") ? "Ativa no XCSoar" : "Da decolagem"),
                session.chosen(what).equals("") ? "OK" : null, "", {}));
        }
        for (var i = 0; i < names.size(); i += 1) {
            var name = names[i] as String;
            menu.addItem(new WatchUi.MenuItem(name,
                name.equals(session.chosen(what)) ? "OK" : null, name, {}));
        }
        if (names.size() == 0) {
            menu.addItem(new WatchUi.MenuItem(L.t("SEM LISTA"), L.t("AGUARDANDO ANDROID"), null, {}));
        }
        WatchUi.pushView(menu, new PickerDelegate(session, what), WatchUi.SLIDE_LEFT);
    }
}

class PickerDelegate extends WatchUi.Menu2InputDelegate {
    private var _session;
    private var _what;

    function initialize(session, what) {
        Menu2InputDelegate.initialize();
        _session = session;
        _what = what;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var name = item.getId();
        if (name instanceof String) { _session.pick(_what, name); }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class PickListener extends Communications.ConnectionListener {
    private var _session;

    function initialize(session) {
        ConnectionListener.initialize();
        _session = session;
    }

    function onComplete() as Void { _session.pickSent(true); }

    function onError() as Void { _session.pickSent(false); }
}
