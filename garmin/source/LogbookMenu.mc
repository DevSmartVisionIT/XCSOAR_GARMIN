import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// Native menus: they scroll long lists with the watch's own buttons.
module LogbookMenu {
    function open(session) as Void {
        var book = session.log;
        var menu = new WatchUi.Menu2({:title => "LOGBOOK"});
        add(menu, L.t("Tipo do voo"), book.typeName(book.type), :type);
        add(menu, L.t("Competicao"), nameOrNone(book.competition), :comp);
        add(menu, L.t("Nova competicao"), null, :newComp);
        add(menu, book.isFlying() ? L.t("Encerrar voo") : L.t("Iniciar voo"),
            book.isFlying() ? L.t("Gravando") : L.t("Automatico pelo GPS"), :flight);
        add(menu, L.t("Voos"), book.count().format("%d"), :list);
        add(menu, L.t("Piloto"), L.t("Estatisticas"), :pilot);
        WatchUi.pushView(menu, new LogbookDelegate(session, menu), WatchUi.SLIDE_LEFT);
    }

    function add(menu, label, sublabel, id) as Void {
        menu.addItem(new WatchUi.MenuItem(label, sublabel, id, {}));
    }

    function nameOrNone(name) { return "".equals(name) ? L.t("Nenhuma") : name; }

    function date(seconds) {
        var info = Gregorian.info(new Time.Moment(seconds), Time.FORMAT_SHORT);
        return info.day.format("%02d") + "/" + (info.month as Number).format("%02d") +
            "/" + info.year.format("%d");
    }

    function duration(minutes) {
        return (minutes / 60).format("%d") + "h" + (minutes % 60).format("%02d");
    }

    function distance(session, km) {
        return session.imperial ? (km * 0.539957).format("%.0f") + " nm" : km.format("%.0f") + " km";
    }

    function climb(session, mps) {
        if (mps == null) { return "--"; }
        return session.imperial ? (mps * 196.8504).format("%+.0f") + " fpm" : mps.format("%+.1f") + " m/s";
    }

    function openList(session, parent) as Void {
        var book = session.log;
        var menu = new WatchUi.Menu2({:title => L.t("VOOS")});
        for (var i = book.count() - 1; i >= 0; i -= 1) {
            var record = book.flight(i) as Array;
            add(menu, date(record[0]), summary(session, record), i);
        }
        if (book.count() == 0) { add(menu, L.t("Sem voos"), null, -1); }
        WatchUi.pushView(menu, new FlightListDelegate(session, parent), WatchUi.SLIDE_LEFT);
    }

    function summary(session, record as Array) {
        return session.log.typeName(record[1]) + " " + duration(record[3]);
    }

    function openFlight(session, index, row, parent) as Void {
        var record = session.log.flight(index) as Array;
        var menu = new WatchUi.Menu2({:title => date(record[0])});
        add(menu, L.t("Tipo"), session.log.typeName(record[1]), :type);
        add(menu, L.t("Competicao"), nameOrNone(record[2]), :comp);
        add(menu, L.t("Duracao"), duration(record[3]), :info);
        add(menu, L.t("Distancia"), distance(session, record[4]), :info);
        add(menu, L.t("Pontos"), record[5].format("%d"), :info);
        add(menu, L.t("Termicas"), L.t("Dir ") + record[6].format("%d") + L.t("  Esq ") + record[7].format("%d"), :info);
        add(menu, L.t("Melhor termica"), climb(session, record[8]), :info);
        add(menu, L.t("Apagar voo"), null, :remove);
        WatchUi.pushView(menu, new FlightDelegate(session, index, menu, row, parent), WatchUi.SLIDE_LEFT);
    }

    function openPilot(session) as Void {
        var sum = session.log.totals() as Array;
        var menu = new WatchUi.Menu2({:title => L.t("PILOTO")});
        add(menu, L.t("Voos"), sum[0].format("%d"), :info);
        add(menu, L.t("Horas"), duration(sum[1]), :info);
        add(menu, L.t("Distancia"), distance(session, sum[2]), :info);
        add(menu, L.t("Provas"), sum[4].format("%d"), :info);
        add(menu, L.t("Competicoes"), session.log.competitions.size().format("%d"), :info);
        add(menu, L.t("Pontos"), sum[7].format("%d"), :info);
        add(menu, L.t("Termicas"), L.t("Dir ") + sum[8].format("%d") + L.t("  Esq ") + sum[9].format("%d"), :info);
        add(menu, L.t("Voo local"), sum[3].format("%d"), :info);
        add(menu, L.t("Instrucao"), sum[5].format("%d"), :info);
        add(menu, L.t("Navegacao"), sum[6].format("%d"), :info);
        WatchUi.pushView(menu, new WatchUi.Menu2InputDelegate(), WatchUi.SLIDE_LEFT);
    }
}

class LogbookDelegate extends WatchUi.Menu2InputDelegate {
    private var _session;
    private var _menu;

    function initialize(session, menu) {
        Menu2InputDelegate.initialize();
        _session = session;
        _menu = menu;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var book = _session.log;
        var id = item.getId();
        if (id == :type) {
            book.cycleType();
            item.setSubLabel(book.typeName(book.type));
        } else if (id == :comp) {
            book.selectCompetition(book.nextCompetition(book.competition));
            item.setSubLabel(LogbookMenu.nameOrNone(book.competition));
        } else if (id == :newComp) {
            if (WatchUi has :TextPicker) {
                WatchUi.pushView(new WatchUi.TextPicker(""),
                    new CompetitionPicker(book, _menu), WatchUi.SLIDE_UP);
            }
        } else if (id == :flight) {
            if (book.isFlying()) { book.finish(); } else { book.begin(true); }
            item.setLabel(book.isFlying() ? L.t("Encerrar voo") : L.t("Iniciar voo"));
            item.setSubLabel(book.isFlying() ? L.t("Gravando") : L.t("Voo salvo"));
            var list = _menu.getItem(_menu.findItemById(:list));
            if (list != null) { list.setSubLabel(book.count().format("%d")); }
        } else if (id == :list) {
            LogbookMenu.openList(_session, _menu);
        } else if (id == :pilot) {
            LogbookMenu.openPilot(_session);
        }
        WatchUi.requestUpdate();
    }
}

class CompetitionPicker extends WatchUi.TextPickerDelegate {
    private var _book;
    private var _menu;

    function initialize(book, menu) {
        TextPickerDelegate.initialize();
        _book = book;
        _menu = menu;
    }

    function onTextEntered(text as String, changed as Boolean) as Boolean {
        _book.addCompetition(text);
        var comp = _menu.getItem(_menu.findItemById(:comp));
        if (comp != null) { comp.setSubLabel(LogbookMenu.nameOrNone(_book.competition)); }
        var type = _menu.getItem(_menu.findItemById(:type));
        if (type != null) { type.setSubLabel(_book.typeName(_book.type)); }
        return true;
    }
}

class FlightListDelegate extends WatchUi.Menu2InputDelegate {
    private var _session;
    private var _parent; // Logbook menu, whose flight count may change.

    function initialize(session, parent) {
        Menu2InputDelegate.initialize();
        _session = session;
        _parent = parent;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var index = item.getId() as Number;
        if (index >= 0) { LogbookMenu.openFlight(_session, index, item, _parent); }
    }
}

class FlightDelegate extends WatchUi.Menu2InputDelegate {
    private var _session;
    private var _index;
    private var _menu;
    private var _row;
    private var _parent;
    private var _confirm = false;

    function initialize(session, index, menu, row, parent) {
        Menu2InputDelegate.initialize();
        _session = session;
        _index = index;
        _menu = menu;
        _row = row;
        _parent = parent;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var book = _session.log;
        var id = item.getId();
        if (id == :type || id == :comp) {
            if (id == :type) { book.retype(_index); } else { book.recompete(_index); }
            var record = book.flight(_index) as Array;
            var type = _menu.getItem(_menu.findItemById(:type));
            var comp = _menu.getItem(_menu.findItemById(:comp));
            if (type != null) { type.setSubLabel(book.typeName(record[1])); }
            if (comp != null) { comp.setSubLabel(LogbookMenu.nameOrNone(record[2])); }
            _row.setSubLabel(LogbookMenu.summary(_session, record));
        } else if (id == :remove) {
            if (!_confirm) {
                _confirm = true;
                item.setSubLabel(L.t("Toque de novo"));
            } else {
                book.remove(_index);
                var list = _parent.getItem(_parent.findItemById(:list));
                if (list != null) { list.setSubLabel(book.count().format("%d")); }
                // The list behind holds old positions: close both.
                WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
                WatchUi.popView(WatchUi.SLIDE_RIGHT);
            }
        }
        WatchUi.requestUpdate();
    }
}
