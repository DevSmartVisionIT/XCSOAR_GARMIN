import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// One View with lightweight pages prevents sensor interruptions during navigation.
// Layout follows prototipo-forerunner-170.html. Missing or stale fields show "--";
// sample values appear only in demo mode and every such page says so.
class FlightView extends WatchUi.View {
    const VOO = 0;
    const NAVEGACAO = 1;
    const TERMICA = 2;
    const PROVA = 3;
    const ARMAR = 4;
    const LASTRO = 5;
    const TEMPOS = 6;
    // UP/DOWN cycle from VOO to PONTUACAO; the last four are statistics.
    const PERNAS = 7;
    const SUBIDAS = 8;
    const GIROS = 9;
    const TEMPO_SUBIDA = 10;
    const VENTOS = 11;
    const PONTUACAO = 12;
    const COMPROVACOES = 13;
    const LOGBOOK = 14;  // Opens the native menus, it is not a drawn page.
    const CONFIGURACOES = 15;
    const CONECTIVIDADE = 16;
    const DIAGNOSTICO = 17;
    const SELETOR = 18;

    const CYCLE = 13;   // Pages reached with UP/DOWN.
    const CHOICES = 16; // Pages listed by START.
    const ROWS = 5;     // Statistic rows that fit on the round display.

    const SETTING_ROWS = 8;

    const GREEN = 0x77EFA0;
    const RED = 0xFF7979;
    const AMBER = 0xF2CB84;
    const PURPLE = 0xBF83FF;
    const GREY = 0xAAB4BF;
    const LINE = 0x45474A;

    private var _session;
    private var _page = VOO;
    private var _previousPage = VOO;
    private var _selection = VOO;
    private var _settingsRow = 0;
    private var _autoThermalPage = false;
    private var _suppressedThermal = false;
    private var _thermalWasActive = false;

    function initialize(session) {
        View.initialize();
        _session = session;
    }

    function onShow() as Void { _session.start(); }
    function onHide() as Void { _session.stop(); }

    function onNextPage() as Void {
        if (_page == SELETOR) {
            _selection = (_selection + 1) % CHOICES;
        } else if (_page == CONFIGURACOES) {
            _settingsRow = (_settingsRow + 1) % SETTING_ROWS;
        } else if (_page <= PONTUACAO) {
            _page = (_page + 1) % CYCLE;
            _autoThermalPage = false;
        }
        WatchUi.requestUpdate();
    }

    function onPreviousPage() as Void {
        if (_page == SELETOR) {
            _selection = (_selection + CHOICES - 1) % CHOICES;
        } else if (_page == CONFIGURACOES) {
            _settingsRow = (_settingsRow + SETTING_ROWS - 1) % SETTING_ROWS;
        } else if (_page <= PONTUACAO) {
            _page = (_page + CYCLE - 1) % CYCLE;
            _autoThermalPage = false;
        }
        WatchUi.requestUpdate();
    }

    function onSelect() as Void {
        if (_page == SELETOR) {
            _page = _selection;
            if (_selection == LOGBOOK) {
                _page = VOO;
                LogbookMenu.open(_session);
            }
            _autoThermalPage = false;
        } else if (_page == CONFIGURACOES) {
            if (_settingsRow == 0) {
                _session.setMode((_session.mode + 1) % 3);
            } else if (_settingsRow == 1) {
                _session.toggleAutoThermal();
            } else if (_settingsRow == 2) {
                _session.toggleUnits();
            } else if (_settingsRow == 3) {
                _session.toggleDemo();
            } else if (_settingsRow == 4) {
                _session.markHome();
            } else if (_settingsRow == 5) {
                _page = CONECTIVIDADE;
            } else if (_settingsRow == 6) {
                _page = DIAGNOSTICO;
            } else {
                _page = _previousPage;
            }
        } else if (_page == ARMAR) {
            _session.armPressed();
        } else if (_page == LASTRO) {
            _session.ballastPressed(); // Valve opened or closed.
        } else if (_page == VOO && _session.lookAhead()) {
            // START browses the task points ahead; BACK returns.
        } else if (_page == CONECTIVIDADE) {
            _page = DIAGNOSTICO;
        } else if (_page == DIAGNOSTICO) {
            _page = CONECTIVIDADE;
        } else {
            _previousPage = _page;
            _selection = _page;
            _page = SELETOR;
        }
        WatchUi.requestUpdate();
    }

    function onBack() as Void {
        if (_page == VOO && _session.lookBack()) { return; }
        if (_page == TERMICA && _autoThermalPage) {
            _page = _previousPage;
            _suppressedThermal = true;
            _autoThermalPage = false;
        } else if (_page == CONECTIVIDADE || _page == DIAGNOSTICO) {
            _page = CONFIGURACOES;
        } else if (_page == CONFIGURACOES || _page == SELETOR) {
            _page = _previousPage;
        } else {
            _page = VOO;
        }
        WatchUi.requestUpdate();
    }

    function showSettings() as Void {
        if (_page == LASTRO) {
            BallastMenu.open(_session.ballast);
        } else if (_page != CONFIGURACOES) {
            if (_page <= COMPROVACOES) {
                _previousPage = _page;
            }
            _page = CONFIGURACOES;
            _settingsRow = 0;
        }
        WatchUi.requestUpdate();
    }

    private function checkThermal() as Void {
        var active = _session.thermalActive();
        if (!active) {
            if (_thermalWasActive) {
                if (_page == TERMICA && _autoThermalPage) {
                    _page = _previousPage;
                    _autoThermalPage = false;
                }
                _suppressedThermal = false;
            }
        } else if (!_thermalWasActive && !_suppressedThermal &&
                   _session.autoThermal &&
                   (_page == VOO || _page == NAVEGACAO || _page == PROVA)) {
            _previousPage = _page;
            _page = TERMICA;
            _autoThermalPage = true;
        }
        _thermalWasActive = active;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        checkThermal();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setPenWidth(1);
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;

        if (_page == VOO) { drawFlight(dc, w, h); }
        else if (_page == NAVEGACAO) { drawNavigation(dc, w, h); }
        else if (_page == TERMICA) { drawThermal(dc, w, h); }
        else if (_page == PROVA) { drawTask(dc, w, h); }
        else if (_page == ARMAR) { drawArm(dc, cx, h); }
        else if (_page == LASTRO) { drawBallast(dc, w, h); }
        else if (_page == TEMPOS) { drawTimes(dc, cx, h); }
        else if (_page == PERNAS) { drawLegs(dc, w, h); }
        else if (_page == SUBIDAS) { drawClimbBands(dc, w, h); }
        else if (_page == GIROS) { drawTurns(dc, w, h); }
        else if (_page == TEMPO_SUBIDA) { drawClimbTime(dc, w, h); }
        else if (_page == VENTOS) { drawWindBands(dc, w, h); }
        else if (_page == PONTUACAO) { drawScore(dc, cx, h); }
        else if (_page == COMPROVACOES) { drawProof(dc, cx, h); }
        else if (_page == CONFIGURACOES) { drawSettings(dc, cx, h); }
        else if (_page == CONECTIVIDADE) { drawConnection(dc, cx, h); }
        else if (_page == DIAGNOSTICO) { drawDiagnostic(dc, cx, h); }
        else { drawSelector(dc, cx, h); }
        drawNotice(dc, w, h);
    }

    // XCSoar event banner, over whatever page is open.
    private function drawNotice(dc, w, h) as Void {
        var notice = _session.notice();
        if (notice == null) { return; }
        dc.setColor(AMBER, AMBER);
        dc.fillRectangle(0, h * 0.42, w, h * 0.16);
        text(dc, w / 2, h * 0.455, notice, Graphics.FONT_TINY, Graphics.COLOR_BLACK);
    }

    // Water ballast: START when the valve opens and again when it closes.
    private function drawBallast(dc, w, h) as Void {
        var cx = w / 2;
        var ballast = _session.ballast;
        var left = _session.ballastLeft();
        var open = ballast.isOpen();

        header(dc, cx, h, "LASTRO");
        label(dc, cx, h * 0.23, "RESTA");
        text(dc, cx, h * 0.31, Ballast.clock(left), Graphics.FONT_NUMBER_MEDIUM,
            open ? AMBER : Graphics.COLOR_WHITE);
        if (left == null) {
            label(dc, cx, h * 0.55, "SEGURE UP");
            label(dc, cx, h * 0.64, "PARA AJUSTAR");
            return;
        }
        dc.setColor(LINE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(w * 0.22, h * 0.54, w * 0.56, h * 0.045);
        dc.setColor(PURPLE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(w * 0.22, h * 0.54, w * 0.56 * left / ballast.total, h * 0.045);
        text(dc, cx, h * 0.62, open ? "ABERTO" : (left == 0 ? "VAZIO" : "FECHADO"),
            Graphics.FONT_SMALL, open ? AMBER : GREY);
        text(dc, cx, h * 0.73, open ? "START FECHA" : "START ABRE",
            Graphics.FONT_XTINY, 0x83919D);
        label(dc, cx, h * 0.81, "TOTAL " + Ballast.clock(ballast.total));
    }

    // Arms the XCSoar task advance. XCSoar stays responsible for the task.
    private function drawArm(dc, cx, h) as Void {
        var type = _session.waypointType();
        var kind = "PONTO ATUAL";
        if (type != null && type.equals("area")) { kind = "AREA"; }
        else if (type != null && type.equals("turnpoint")) { kind = "PONTO DE VIRADA"; }
        else if (type != null && type.equals("start")) { kind = "LARGADA"; }
        var name = _session.waypointName();
        var armed = _session.armed();

        text(dc, cx, h * 0.07, sourceText("ARMAR"), Graphics.FONT_XTINY, sourceColor());
        label(dc, cx, h * 0.19, kind);
        value(dc, cx, h * 0.28, name == null ? "--" : name, Graphics.FONT_SMALL);

        var state = armed == null ? "ESTADO --" : (armed ? "ARMADO" : "DESARMADO");
        var color = armed == true ? GREEN : Graphics.COLOR_WHITE;
        var hint = armed == true ? "START DESARMA" : "START ARMA";
        if (_session.command == _session.CMD_CONFIRM) {
            state = "CONFIRMA?";
            color = AMBER;
            hint = "START CONFIRMA";
        } else if (_session.command == _session.CMD_SENDING) {
            state = "ENVIANDO";
            color = AMBER;
        } else if (_session.command == _session.CMD_SENT) {
            label(dc, cx, h * 0.60, "COMANDO ENVIADO");
        } else if (_session.command == _session.CMD_UNCONFIRMED) {
            label(dc, cx, h * 0.60, "SEM CONFIRMACAO");
        } else if (_session.command == _session.CMD_FAILED) {
            state = _session.hasRemote() ? "FALHOU" : "SEM LINK";
            color = RED;
        }
        text(dc, cx, h * 0.45, state, Graphics.FONT_MEDIUM, color);
        text(dc, cx, h * 0.74, hint, Graphics.FONT_XTINY, 0x83919D);
    }

    // --- Drawing helpers -------------------------------------------------

    private function text(dc, x, y, str, font, color) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, str, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function label(dc, x, y, str) as Void {
        text(dc, x, y, str, Graphics.FONT_XTINY, GREY);
    }

    private function value(dc, x, y, str, font) as Void {
        text(dc, x, y, str, font, Graphics.COLOR_WHITE);
    }

    private function rule(dc, w, y) as Void {
        dc.setColor(LINE, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(w * 0.16, y, w * 0.84, y);
    }

    private function header(dc, cx, h, title) as Void {
        text(dc, cx, h * 0.10, title, Graphics.FONT_TINY, 0x78CEFF);
        dc.setColor(0x323C46, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(cx * 0.35, h * 0.20, cx * 1.65, h * 0.20);
    }

    // Arrow pointing "degrees" clockwise from the top of the screen.
    private function arrow(dc, x, y, size, degrees, color) as Void {
        var shape = [[0.0, -1.0], [0.75, 0.55], [0.22, 0.3], [0.22, 1.0],
                     [-0.22, 1.0], [-0.22, 0.3], [-0.75, 0.55]];
        var rad = Math.toRadians(degrees);
        var sin = Math.sin(rad);
        var cos = Math.cos(rad);
        var points = new [shape.size()];
        for (var i = 0; i < shape.size(); i += 1) {
            var px = shape[i][0] * size;
            var py = shape[i][1] * size;
            points[i] = [x + px * cos - py * sin, y + px * sin + py * cos];
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(points);
    }

    // --- Units -----------------------------------------------------------

    private function numberText(n, pattern, suffix) {
        if (n == null) { return "--"; }
        return n.format(pattern) + suffix;
    }

    private function heightText(m) {
        if (m == null) { return "--"; }
        return _session.imperial ? (m * 3.28084).format("%.0f") + " ft" : m.format("%.0f") + " m";
    }

    private function speedText(mps) {
        if (mps == null) { return "--"; }
        return _session.imperial ? (mps * 2.23694).format("%.0f") + " mph"
                                 : (mps * 3.6).format("%.0f") + " km/h";
    }

    private function distanceText(m) {
        if (m == null) { return "--"; }
        return _session.imperial ? (m / 1609.344).format("%.1f") + " mi"
                                 : (m / 1000.0).format("%.1f") + " km";
    }

    private function varioText(mps) {
        if (mps == null) { return "--"; }
        return _session.imperial ? (mps * 196.8504).format("%+.0f") + " ft/min"
                                 : mps.format("%+.1f") + " m/s";
    }

    private function clockText(seconds) {
        if (seconds == null) { return "--"; }
        var s = seconds.toNumber();
        return (s / 3600).format("%d") + ":" + ((s / 60) % 60).format("%02d") +
            ":" + (s % 60).format("%02d");
    }

    private function modeText() {
        if (_session.mode == 0) { return "GARMIN"; }
        if (_session.mode == 1) { return "XCSOAR"; }
        return "HIBRIDO";
    }

    private function sourceText(normal) {
        return _session.demo ? "DEMO SIMULADO" : normal;
    }

    private function sourceColor() {
        return _session.demo ? AMBER : GREY;
    }

    // Direction of "bearing" as seen with the current course pointing up.
    private function relative(bearing) {
        var course = _session.value("heading");
        if (bearing == null || course == null) { return null; }
        return bearing - course;
    }

    // --- Flight pages ----------------------------------------------------

    private function drawFlight(dc, w, h) as Void {
        var cx = w / 2;
        var heading = _session.value("heading");
        var windFrom = _session.xcValue("wind_from_deg", 0, 360);
        var wind = _session.xcValue("wind_mps", 0, 100);

        // Short titles: the round display is narrow at the very top.
        // Green "IR" is the point being flown; amber "VER" is only a look ahead.
        var point = _session.shownPoint() as Array?;
        var looking = point != null && point[5];
        var title = _session.demo ? "DEMO" : (_session.hasGps() ? modeText() : "SEM GPS");
        var titleColor = sourceColor();
        if (point != null && (_session.demo || _session.hasGps())) {
            title = (looking ? "VER " : "IR ") + point[3].format("%d") + "/" + point[4].format("%d");
            titleColor = looking ? AMBER : GREEN;
        }
        text(dc, cx, h * 0.045, title, Graphics.FONT_XTINY, titleColor);

        // North-up: the green arrow is the course, the purple one where the wind blows to.
        if (heading != null) { arrow(dc, w * 0.23, h * 0.19, w * 0.055, heading, GREEN); }
        value(dc, cx, h * 0.12, numberText(heading, "%.0f", "°"), Graphics.FONT_MEDIUM);
        if (windFrom != null && wind != null) {
            arrow(dc, w * 0.73, h * 0.15, w * 0.04, windFrom + 180, PURPLE);
            text(dc, w * 0.73, h * 0.18, speedText(wind), Graphics.FONT_XTINY, PURPLE);
        } else {
            text(dc, w * 0.73, h * 0.14, "--", Graphics.FONT_SMALL, PURPLE);
        }
        rule(dc, w, h * 0.26);

        label(dc, w * 0.54, h * 0.27, "ALTURA");
        value(dc, w * 0.54, h * 0.34, heightText(_session.xcValue("agl_m", -100, 12000)),
            Graphics.FONT_MEDIUM);
        rule(dc, w, h * 0.46);

        // Next task point, as computed by XCSoar.
        var arrival = _session.xcValue("arrival_m", -12000, 12000);
        var target = _session.mode == 0 && !_session.demo ? null : _session.waypointName();
        var distance = _session.xcValue("distance_m", 0, 2000000);
        if (point != null) {
            target = point[0];
            distance = point[1];
            arrival = point[2];
            text(dc, w * 0.32, h * 0.47, target, Graphics.FONT_XTINY, looking ? AMBER : GREEN);
        } else {
            label(dc, w * 0.32, h * 0.47, target == null ? "PONTO" : target);
        }
        value(dc, w * 0.32, h * 0.54, distanceText(distance), Graphics.FONT_SMALL);
        text(dc, w * 0.69, h * 0.47, "CHEG. PT", Graphics.FONT_XTINY,
            looking ? AMBER : GREY);
        text(dc, w * 0.68, h * 0.54, arrivalText(arrival), Graphics.FONT_SMALL,
            arrivalColor(arrival));
        rule(dc, w, h * 0.65);

        // Height margins on the rim: whole task on the left, point on the right.
        var taskArrival = _session.xcValue("task_arrival_m", -12000, 12000);
        heightBar(dc, w, h, true, taskArrival);
        heightBar(dc, w, h, false, arrival);
        if (taskArrival != null) {
            label(dc, w * 0.16, h * 0.29, "PROVA");
            var shown = _session.imperial ? taskArrival * 3.28084 : taskArrival;
            text(dc, w * 0.16, h * 0.36, shown.format("%+.0f"), Graphics.FONT_XTINY,
                arrivalColor(taskArrival));
        }

        label(dc, w * 0.34, h * 0.66, "VEL. SOLO");
        value(dc, w * 0.34, h * 0.74, speedText(_session.value("speed")), Graphics.FONT_SMALL);
        label(dc, w * 0.70, h * 0.66, "PLAN A");
        value(dc, w * 0.70, h * 0.74, numberText(_session.value("glide"), "%.0f", ""),
            Graphics.FONT_SMALL);
    }

    // Thin arc on one side, zero in the middle: green grows upwards with spare
    // height, red downwards with the height still to climb. Full arm is 1000 m.
    private function heightBar(dc, w, h, left, metres) as Void {
        if (metres == null) { return; }
        var cx = w / 2;
        var cy = h / 2;
        var radius = w / 2 - 5;
        var zero = left ? 180 : 0;
        dc.setPenWidth(7);
        dc.setColor(0x34393E, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, cy, radius, Graphics.ARC_COUNTER_CLOCKWISE,
            (zero + 310) % 360, (zero + 50) % 360);
        var ratio = metres / 1000.0;
        if (ratio > 1) { ratio = 1; }
        if (ratio < -1) { ratio = -1; }
        var sweep = (ratio * 50).toNumber();
        // Equal start and end angles would draw a full circle.
        if (sweep != 0) {
            // Upwards is clockwise on the left side and the opposite on the right.
            var clockwise = left == (sweep > 0);
            var end = left ? zero - sweep : zero + sweep;
            dc.setColor(arrivalColor(metres), Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, radius,
                clockwise ? Graphics.ARC_CLOCKWISE : Graphics.ARC_COUNTER_CLOCKWISE,
                zero, (end + 360) % 360);
        }
        dc.setPenWidth(2);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(left ? 0 : w - 12, cy, left ? 12 : w, cy);
        dc.setPenWidth(1);
    }

    private function arrivalText(m) {
        if (m == null) { return "--"; }
        return _session.imperial ? (m * 3.28084).format("%+.0f") + " ft" : m.format("%+.0f") + " m";
    }

    private function arrivalColor(m) {
        if (m == null) { return Graphics.COLOR_WHITE; }
        return m < 0 ? RED : GREEN;
    }

    // Final glide back to the take-off point. MacCready, speed to fly and arrival
    // height come from XCSoar; the watch has no polar and does not compute them.
    private function drawNavigation(dc, w, h) as Void {
        var cx = w / 2;
        var bearing = _session.homeBearing();
        var turn = relative(bearing);
        var distance = _session.homeDistance();
        var arrival = _session.homeArrival();

        text(dc, cx, h * 0.07, sourceText("CASA"), Graphics.FONT_XTINY, sourceColor());
        if (turn != null) {
            arrow(dc, w * 0.27, h * 0.195, w * 0.05, turn, GREEN);
        } else if (bearing != null) {
            // Not moving: no course to point from, so give the bearing to fly.
            value(dc, w * 0.27, h * 0.155, bearing.format("%.0f") + "°", Graphics.FONT_XTINY);
        }
        value(dc, w * 0.58, h * 0.14,
            distance == null && _session.home == null ? "SEM CASA" : distanceText(distance),
            Graphics.FONT_SMALL);

        label(dc, w * 0.29, h * 0.25, "MC");
        value(dc, w * 0.29, h * 0.32, mcText(_session.xcValue("mc_mps", 0, 10)),
            Graphics.FONT_XTINY);
        label(dc, w * 0.70, h * 0.25, "V. IDEAL");
        value(dc, w * 0.70, h * 0.32, speedText(_session.xcValue("stf_mps", 0, 150)),
            Graphics.FONT_XTINY);

        drawGlideBand(dc, w, h, arrival);

        label(dc, w * 0.31, h * 0.68, "ALTURA");
        value(dc, w * 0.31, h * 0.75, heightText(_session.xcValue("agl_m", -500, 12000)),
            Graphics.FONT_SMALL);
        label(dc, w * 0.69, h * 0.68, "CHEG. CASA");
        text(dc, w * 0.69, h * 0.75, arrivalText(arrival), Graphics.FONT_SMALL,
            arrivalColor(arrival));
    }

    // The horizon is the glide path home. The ball sits on it when arriving with
    // zero margin: above and green, below and red. Full travel is 300 m.
    private function drawGlideBand(dc, w, h, arrival) as Void {
        var cx = w / 2;
        var line = h * 0.53;
        dc.setPenWidth(3);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(w * 0.12, line, w * 0.40, line);
        dc.drawLine(w * 0.60, line, w * 0.88, line);
        dc.setPenWidth(1);
        dc.setColor(LINE, Graphics.COLOR_TRANSPARENT);
        for (var i = -2; i <= 2; i += 1) {
            if (i != 0) {
                var y = line + i * h * 0.05;
                dc.drawLine(w * 0.34, y, w * 0.40, y);
                dc.drawLine(w * 0.60, y, w * 0.66, y);
            }
        }
        if (arrival == null) {
            // Without XCSoar only the plain geometry is known.
            var needed = _session.homeGlideNeeded();
            label(dc, cx, line - h * 0.035,
                needed == null ? "--" : "PLAN N " + needed.format("%.0f"));
            return;
        }
        var ratio = arrival / 300.0;
        if (ratio > 1) { ratio = 1; }
        if (ratio < -1) { ratio = -1; }
        dc.setColor(arrivalColor(arrival), Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, line - ratio * h * 0.10, w * 0.038);
    }

    private function mcText(mps) {
        if (mps == null) { return "--"; }
        return _session.imperial ? (mps * 1.94384).format("%.1f") + " kt"
                                 : mps.format("%.1f") + " m/s";
    }

    private function drawThermal(dc, w, h) as Void {
        var cx = w / 2;
        var cy = h * 0.50;
        var radius = w * 0.128;
        var vario = _session.value("vario");

        // Needle and arc: instantaneous vario. Centre number: the thermal average.
        var average = _session.xcValue("thermal_avg_mps", -30, 30);
        drawGauge(dc, w, h, vario, average);

        var title = average != null ? "MEDIA" : "VARIO";
        text(dc, cx, h * 0.14, _session.demo ? "DEMO" : title, Graphics.FONT_XTINY, sourceColor());
        value(dc, cx, h * 0.23, varioText(average != null ? average : vario), Graphics.FONT_SMALL);
        // Height above ground sits in the gap of the ring, between the two 10s.
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w - 6, h / 2, Graphics.FONT_XTINY,
            heightText(_session.xcValue("agl_m", -500, 12000)).toString(),
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(0x58766B, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, radius);
        var exit = relative(_session.xcValue("bearing_deg", 0, 360));
        if (exit != null) { arrow(dc, cx, cy, radius * 0.7, exit, AMBER); }
        var center = relative(_session.xcValue("thermal_bearing_deg", 0, 360));
        if (center != null) {
            var rad = Math.toRadians(center);
            dc.setColor(0x90EED1, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(cx + radius * 0.6 * Math.sin(rad), cy - radius * 0.6 * Math.cos(rad),
                w * 0.022);
        }

        var name = _session.mode == 0 && !_session.demo ? null : _session.waypointName();
        if (name != null) {
            text(dc, cx, h * 0.635, "SAIDA " + name, Graphics.FONT_XTINY, AMBER);
        }
        var from = _session.xcValue("wind_from_deg", 0, 360);
        var wind = _session.xcValue("wind_mps", 0, 100);
        var downwind = relative(from == null ? null : from + 180);
        if (downwind != null && wind != null) {
            arrow(dc, w * 0.34, h * 0.755, w * 0.058, downwind, PURPLE);
            text(dc, w * 0.58, h * 0.71, speedText(wind), Graphics.FONT_SMALL, PURPLE);
        }
    }

    // Arc from 9 o'clock (zero): clockwise for lift, counter-clockwise for sink.
    // Instrument-style dial: white ring open on the right, black scale on it and
    // the current climb or sink painted from zero.
    private function drawGauge(dc, w, h, vario, average) as Void {
        var cx = w / 2;
        var cy = h / 2;
        var width = 36;
        var outer = w / 2 - 2;
        var middle = outer - width / 2;
        var imperial = _session.imperial;
        var unit = imperial ? 1.016 : 1.0; // m/s per scale step (200 ft/min)

        dc.setPenWidth(width);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, cy, middle, Graphics.ARC_COUNTER_CLOCKWISE, 10, 350);
        var angle = vario == null ? 0 : gaugeAngle(vario / unit);
        var sweep = angle.toNumber();
        // Equal start and end angles would draw a full circle.
        if (sweep != 0) {
            dc.setColor(sweep > 0 ? 0x33C46C : 0xF0626A, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, middle,
                sweep > 0 ? Graphics.ARC_CLOCKWISE : Graphics.ARC_COUNTER_CLOCKWISE,
                180, (180 - sweep + 360) % 360);
        }

        // Twentieths from -1 to +2; longer marks every 0.5 and at labelled values.
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        for (var i = -20; i <= 40; i += 1) {
            var length = i % 10 == 0 ? 10 : (i % 2 == 0 ? 7 : 4);
            scaleTick(dc, cx, cy, outer, i / 20.0, length);
        }
        dc.setPenWidth(2);
        var coarse = [-10, -5, -3, -2, 3, 4, 5, 7.5, 10];
        for (var i = 0; i < coarse.size(); i += 1) {
            scaleTick(dc, cx, cy, outer, coarse[i] as Numeric, 10);
        }
        var labels = [-10, -3, -1, -0.5, 0, 0.5, 1, 1.5, 2, 3, 5, 10];
        for (var i = 0; i < labels.size(); i += 1) {
            var step = labels[i] as Numeric;
            var at = Math.toRadians(180 - gaugeAngle(step));
            var size = step.abs();
            var shown;
            if (imperial) {
                shown = (size * 200).format("%.0f");
            } else if (size == 0.5) {
                shown = ".5";
            } else {
                shown = size == 1.5 ? "1.5" : size.format("%.0f");
            }
            dc.drawText(cx + (middle - 6) * Math.cos(at), cy - (middle - 6) * Math.sin(at),
                Graphics.FONT_XTINY, shown,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }

        if (average != null) {
            gaugeMarker(dc, cx, cy, outer - width, gaugeAngle(average / unit), 0xFF982E, 8);
        }
        if (vario != null) {
            // Needle across the ring, dark edge so it shows on white, green and red.
            needle(dc, cx, cy, outer, width, angle, Graphics.COLOR_BLACK, 7);
            needle(dc, cx, cy, outer - 2, width - 5, angle, 0xD01818, 4);
        }
        dc.setPenWidth(1);
    }

    private function needle(dc, cx, cy, outer, length, degrees, color, half) as Void {
        var rad = Math.toRadians(180 - degrees);
        var x = Math.cos(rad);
        var y = -Math.sin(rad);
        var inner = outer - length - 6;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            [cx + outer * x - half * y, cy + outer * y + half * x],
            [cx + outer * x + half * y, cy + outer * y - half * x],
            [cx + inner * x, cy + inner * y]
        ]);
    }

    private function scaleTick(dc, cx, cy, outer, step, length) as Void {
        var at = Math.toRadians(180 - gaugeAngle(step));
        var x = Math.cos(at);
        var y = Math.sin(at);
        dc.drawLine(cx + (outer - length) * x, cy - (outer - length) * y,
            cx + outer * x, cy - outer * y);
    }

    // Piecewise scale: 0..+2 takes 90 degrees and 0..-1 takes 60, of 165 a side.
    private function gaugeAngle(value) {
        var v = value < 0 ? -value : value;
        if (v > 10) { v = 10; }
        if (value >= 0) {
            return v <= 2 ? v * 45.0 : (v <= 5 ? 90 + (v - 2) * 40 / 3.0 : 130 + (v - 5) * 7);
        }
        var angle = v <= 1 ? v * 60.0 : (v <= 3 ? 60 + (v - 1) * 25 : 110 + (v - 3) * 55 / 7.0);
        return -angle;
    }

    private function gaugeMarker(dc, cx, cy, outer, degrees, color, size) as Void {
        var rad = Math.toRadians(180 - degrees);
        var spread = Math.toRadians(size * 0.4);
        var inner = outer - size * 2;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            [cx + outer * Math.cos(rad), cy - outer * Math.sin(rad)],
            [cx + inner * Math.cos(rad + spread), cy - inner * Math.sin(rad + spread)],
            [cx + inner * Math.cos(rad - spread), cy - inner * Math.sin(rad - spread)]
        ]);
    }

    private function drawTask(dc, w, h) as Void {
        var cx = w / 2;
        var delta = _session.xcValue("delta_s", -86400, 86400);
        var deltaText = "--";
        if (delta != null) {
            var s = delta.toNumber();
            var sign = s < 0 ? "-" : "+";
            s = s < 0 ? -s : s;
            deltaText = sign + (s / 60).format("%02d") + ":" + (s % 60).format("%02d");
        }

        text(dc, cx, h * 0.07, sourceText("PROVA"), Graphics.FONT_XTINY, sourceColor());
        text(dc, cx, h * 0.15, deltaText, Graphics.FONT_LARGE, AMBER);
        label(dc, cx, h * 0.31, "DELTA AAT");
        rule(dc, w, h * 0.41);
        metric(dc, w * 0.30, h * 0.43, clockText(_session.xcValue("flight_s", 0, 360000)), "VOO");
        metric(dc, w * 0.70, h * 0.43, clockText(_session.xcValue("task_s", 0, 360000)), "PROVA");
        metric(dc, w * 0.30, h * 0.64, Ballast.clock(_session.ballastLeft()), "LASTRO");
        metric(dc, w * 0.70, h * 0.64,
            speedText(_session.xcValue("task_speed_mps", 0, 150)), "MEDIA");
    }

    private function metric(dc, x, y, str, name) as Void {
        value(dc, x, y, str, Graphics.FONT_TINY);
        label(dc, x, y + dc.getFontHeight(Graphics.FONT_TINY) * 0.85, name);
    }

    private function navFooter(dc, cx, h) as Void {
        // Two short lines: the circular display clips wide text near the bottom edge.
        text(dc, cx, h * 0.74, "UP/DOWN TELAS", Graphics.FONT_XTINY, 0x83919D);
        text(dc, cx, h * 0.82, "START MENU", Graphics.FONT_XTINY, 0x83919D);
    }

    private function drawTimes(dc, cx, h) as Void {
        header(dc, cx, h, "TEMPOS");
        label(dc, cx, h * 0.24, "VOO");
        value(dc, cx, h * 0.31, clockText(_session.xcValue("flight_s", 0, 360000)),
            Graphics.FONT_MEDIUM);
        label(dc, cx, h * 0.46, "PROVA");
        value(dc, cx, h * 0.53, clockText(_session.xcValue("task_s", 0, 360000)),
            Graphics.FONT_MEDIUM);
        label(dc, cx, h * 0.70, "APP " +
            numberText(_session.elapsedMinutes(), "%.0f", " min"));
    }

    // --- Flight statistics ------------------------------------------------

    private function statsHeader(dc, cx, h, subtitle) as Void {
        text(dc, cx, h * 0.07, sourceText("ESTATISTICAS"), Graphics.FONT_XTINY, sourceColor());
        text(dc, cx, h * 0.155, subtitle, Graphics.FONT_XTINY, 0x78CEFF);
    }

    private function noData(dc, cx, h) as Void {
        value(dc, cx, h * 0.40, "--", Graphics.FONT_MEDIUM);
        label(dc, cx, h * 0.58, "SEM DADOS XCSOAR");
    }

    private function rowY(h, row) {
        return h * (0.27 + row * 0.115);
    }

    private function floorText(m) {
        return _session.imperial ? (m * 3.28084).format("%.0f") + " ft" : m.format("%d") + " m";
    }

    // Horizontal bar: "ratio" of the largest value on the page.
    private function bar(dc, w, h, y, ratio, color) as Void {
        if (ratio < 0) { ratio = 0; }
        if (ratio > 1) { ratio = 1; }
        dc.setColor(LINE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(w * 0.38, y + h * 0.025, w * 0.24, h * 0.035);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(w * 0.38, y + h * 0.025, w * 0.24 * ratio, h * 0.035);
    }

    private function isNumber(n) {
        return n instanceof Number || n instanceof Float || n instanceof Double;
    }

    // Latest task legs, average speed of each.
    private function drawLegs(dc, w, h) as Void {
        statsHeader(dc, w / 2, h, "VEL. POR PERNA");
        var legs = _session.legSpeeds();
        if (legs.size() == 0) {
            noData(dc, w / 2, h);
            return;
        }
        var first = legs.size() > ROWS ? legs.size() - ROWS : 0;
        var top = 1.0;
        for (var i = first; i < legs.size(); i += 1) {
            var candidate = (legs as Array)[i];
            if (isNumber(candidate) && candidate > top) { top = candidate; }
        }
        for (var i = first; i < legs.size(); i += 1) {
            var y = rowY(h, i - first);
            var speed = (legs as Array)[i];
            if (!isNumber(speed)) { speed = null; }
            label(dc, w * 0.25, y, "P" + (i + 1).format("%d"));
            if (speed != null) { bar(dc, w, h, y, speed / top, GREEN); }
            value(dc, w * 0.76, y, speedText(speed), Graphics.FONT_XTINY);
        }
    }

    // Average climb while circling, by altitude band; the best band is green.
    private function drawClimbBands(dc, w, h) as Void {
        statsHeader(dc, w / 2, h,
            _session.imperial ? "SUBIDA ft/min" : "SUBIDA m/s");
        var rows = _session.climbBands() as Array;
        if (rows.size() == 0) {
            noData(dc, w / 2, h);
            return;
        }
        var best = 0;
        for (var i = 1; i < rows.size(); i += 1) {
            if ((rows[i] as Array)[1] > (rows[best] as Array)[1]) { best = i; }
        }
        // Keep the best band visible when there are more bands than rows.
        var first = best >= ROWS ? best - ROWS + 1 : 0;
        for (var i = first; i < rows.size() && i < first + ROWS; i += 1) {
            var row = rows[i] as Array;
            var y = rowY(h, i - first);
            var climb = _session.imperial ? (row[1] * 196.8504).format("%+.0f")
                                          : row[1].format("%+.1f");
            var top = (rows[best] as Array)[1];
            label(dc, w * 0.25, y, floorText(row[0]));
            bar(dc, w, h, y, top > 0 ? row[1] / top : 0, i == best ? GREEN : GREY);
            text(dc, w * 0.74, y, climb, Graphics.FONT_XTINY,
                i == best ? GREEN : Graphics.COLOR_WHITE);
        }
    }

    // Thermals per turning side, then the strongest ones.
    private function drawTurns(dc, w, h) as Void {
        statsHeader(dc, w / 2, h, "TERMICAS");
        var thermals = _session.thermalsByClimb() as Array;
        if (thermals.size() == 0) {
            noData(dc, w / 2, h);
            return;
        }
        var count = [0, 0] as Array<Number>; // left, right
        var sum = [0.0, 0.0] as Array<Float>;
        for (var i = 0; i < thermals.size(); i += 1) {
            var side = (thermals[i] as Array)[0] ? 1 : 0;
            count[side] += 1;
            sum[side] += (thermals[i] as Array)[1];
        }
        for (var side = 0; side < 2; side += 1) {
            var x = w * (side == 0 ? 0.32 : 0.68);
            label(dc, x, h * 0.25, (side == 0 ? "ESQ " : "DIR ") + count[side].format("%d"));
            var average = count[side] == 0 ? null : sum[side] / count[side];
            value(dc, x, h * 0.33, averageText(average), Graphics.FONT_SMALL);
        }
        rule(dc, w, h * 0.45);
        var top = (thermals[0] as Array)[1];
        for (var i = 0; i < thermals.size() && i < 3; i += 1) {
            var thermal = thermals[i] as Array;
            var y = h * (0.48 + i * 0.11);
            var color = i == 0 ? GREEN : Graphics.COLOR_WHITE;
            label(dc, w * 0.25, y, thermal[0] ? "DIR" : "ESQ");
            bar(dc, w, h, y, top > 0 ? thermal[1] / top : 0, i == 0 ? GREEN : GREY);
            text(dc, w * 0.74, y, averageText(thermal[1]), Graphics.FONT_XTINY, color);
        }
    }

    private function averageText(mps) {
        if (mps == null) { return "--"; }
        return _session.imperial ? (mps * 196.8504).format("%+.0f") : mps.format("%+.1f");
    }

    // Minutes spent in thermals, grouped by each thermal's average climb.
    private function drawClimbTime(dc, w, h) as Void {
        statsHeader(dc, w / 2, h,
            _session.imperial ? "TEMPO x ft/min" : "TEMPO x m/s");
        var thermals = _session.thermalsByClimb() as Array;
        if (thermals.size() == 0) {
            noData(dc, w / 2, h);
            return;
        }
        var floors = [3.0, 2.0, 1.0, 0.5, 0.0];
        var names = _session.imperial ? ["600+", "400+", "200+", "100+", "<100"]
                                      : ["3+", "2-3", "1-2", ".5-1", "<.5"];
        var seconds = [0, 0, 0, 0, 0] as Array<Number>;
        for (var i = 0; i < thermals.size(); i += 1) {
            var thermal = thermals[i] as Array;
            var band = 0;
            while (band < 4 && thermal[1] < floors[band]) { band += 1; }
            seconds[band] += thermal[2].toNumber();
        }
        var top = 1;
        for (var i = 0; i < 5; i += 1) {
            if (seconds[i] > top) { top = seconds[i]; }
        }
        for (var i = 0; i < 5; i += 1) {
            var y = rowY(h, i);
            label(dc, w * 0.25, y, names[i]);
            bar(dc, w, h, y, seconds[i].toFloat() / top, GREEN);
            text(dc, w * 0.76, y, ((seconds[i] + 30) / 60).format("%d") + " min",
                Graphics.FONT_XTINY, Graphics.COLOR_WHITE);
        }
    }

    // Wind by altitude band, north-up arrows showing where it blows to.
    private function drawWindBands(dc, w, h) as Void {
        statsHeader(dc, w / 2, h, "VENTO x ALTURA");
        var rows = _session.windBands() as Array;
        if (rows.size() == 0) {
            noData(dc, w / 2, h);
            return;
        }
        var top = 1.0;
        for (var i = 0; i < rows.size() && i < ROWS; i += 1) {
            if ((rows[i] as Array)[2] > top) { top = (rows[i] as Array)[2]; }
        }
        for (var i = 0; i < rows.size() && i < ROWS; i += 1) {
            var row = rows[i] as Array;
            var y = rowY(h, i);
            label(dc, w * 0.23, y, floorText(row[0]));
            arrow(dc, w * 0.40, y + h * 0.04, w * 0.03, row[1] + 180, PURPLE);
            dc.setColor(PURPLE, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(w * 0.46, y + h * 0.025, w * 0.17 * row[2] / top, h * 0.035);
            text(dc, w * 0.77, y, speedText(row[2]), Graphics.FONT_XTINY, PURPLE);
        }
    }

    // Contest result exactly as scored by XCSoar; the watch does not score.
    private function drawScore(dc, cx, h) as Void {
        statsHeader(dc, cx, h, "PONTUACAO");
        var points = _session.xcValue("score_points", 0, 100000);
        value(dc, cx, h * 0.28, numberText(points, "%.0f", " pts"), Graphics.FONT_LARGE);
        label(dc, cx, h * 0.48,
            distanceText(_session.xcValue("score_distance_m", 0, 3000000)));
        label(dc, cx, h * 0.59,
            speedText(_session.xcValue("score_speed_mps", 0, 150)));
        label(dc, cx, h * 0.72, "CONFORME XCSOAR");
    }

    private function drawProof(dc, cx, h) as Void {
        header(dc, cx, h, "COMPROVACOES");
        label(dc, cx, h * 0.29, "IGC: DESCONHECIDO");
        value(dc, cx, h * 0.43, "SEM EVENTOS", Graphics.FONT_MEDIUM);
        label(dc, cx, h * 0.62, "REGISTRO NO XCSOAR");
    }

    private function drawSettings(dc, cx, h) as Void {
        header(dc, cx, h, "AJUSTES");
        var rows = [
            "MODO: " + modeText(),
            _session.autoThermal ? "AUTO GIRO: SIM" : "AUTO GIRO: NAO",
            _session.imperial ? "UNID.: IMPERIAL" : "UNID.: METRICO",
            _session.demo ? "DEMO: SIM" : "DEMO: NAO",
            _session.home == null ? "MARCAR CASA" : "CASA: REMARCAR",
            "CONECTIVIDADE",
            "DIAGNOSTICO",
            "VOLTAR"
        ];
        for (var i = 0; i < rows.size(); i += 1) {
            text(dc, cx, h * (0.21 + i * 0.086),
                (_settingsRow == i ? "> " : "") + rows[i], Graphics.FONT_XTINY,
                _settingsRow == i ? 0x7CE7AD : 0xCFD4DC);
        }
    }

    private function drawConnection(dc, cx, h) as Void {
        header(dc, cx, h, "CONECTIVIDADE");
        label(dc, cx, h * 0.24, "ANDROID / XCSOAR");
        value(dc, cx, h * 0.34,
            _session.hasRemote() ? "RX RECENTE" : "SEM LINK", Graphics.FONT_MEDIUM);
        label(dc, cx, h * 0.50, "PACOTES RX: " + _session.packetCount.format("%d"));
        var age = _session.packetAgeSeconds();
        label(dc, cx, h * 0.60,
            "IDADE: " + (age == null ? "--" : age.format("%d") + " s"));
        text(dc, cx, h * 0.72, "AGUARDANDO ANDROID", Graphics.FONT_XTINY, 0x83919D);
    }

    private function drawDiagnostic(dc, cx, h) as Void {
        header(dc, cx, h, "DIAGNOSTICO");
        label(dc, cx, h * 0.23, "GPS EVENTOS: " + _session.gpsEvents.format("%d"));
        label(dc, cx, h * 0.33, "GPS QUALIDADE: " + _session.gpsQuality.format("%d"));
        label(dc, cx, h * 0.43, "GPS ALT: " + numberText(_session.gpsAltitude(), "%.0f", " m"));
        label(dc, cx, h * 0.53, "ALT GARMIN: " + numberText(_session.garminAltitude(), "%.0f", " m"));
        var pressure = _session.ambientPressure();
        label(dc, cx, h * 0.63, "PRESSAO: " +
            numberText(pressure != null ? pressure / 100.0 : null, "%.0f", " hPa"));
        label(dc, cx, h * 0.73, "REJEITADOS: " + _session.rejectedPackets.format("%d"));
    }

    private function selectedTitle() {
        if (_selection == VOO) { return "VOO"; }
        if (_selection == NAVEGACAO) { return "PLANEIO CASA"; }
        if (_selection == TERMICA) { return "TERMICA"; }
        if (_selection == PROVA) { return "PROVA"; }
        if (_selection == ARMAR) { return "ARMAR"; }
        if (_selection == LASTRO) { return "LASTRO"; }
        if (_selection == TEMPOS) { return "TEMPOS"; }
        if (_selection == PERNAS) { return "PERNAS"; }
        if (_selection == SUBIDAS) { return "SUBIDAS"; }
        if (_selection == GIROS) { return "TERMICAS"; }
        if (_selection == TEMPO_SUBIDA) { return "TEMPO x SUBIDA"; }
        if (_selection == VENTOS) { return "VENTOS"; }
        if (_selection == PONTUACAO) { return "PONTUACAO"; }
        if (_selection == COMPROVACOES) { return "COMPROVACOES"; }
        if (_selection == LOGBOOK) { return "LOGBOOK"; }
        return "CONFIGURACOES";
    }

    private function drawSelector(dc, cx, h) as Void {
        header(dc, cx, h, "TELAS");
        label(dc, cx, h * 0.28, (_selection + 1).format("%d") + " / " + CHOICES.format("%d"));
        value(dc, cx, h * 0.42, selectedTitle(), Graphics.FONT_SMALL);
        text(dc, cx, h * 0.72, "START ABRE", Graphics.FONT_XTINY, 0x83919D);
    }
}
