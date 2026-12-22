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
    const TEMPOS = 4;
    const ESTATISTICAS = 5;
    const COMPROVACOES = 6;
    const CONFIGURACOES = 7;
    const CONECTIVIDADE = 8;
    const DIAGNOSTICO = 9;
    const SELETOR = 10;

    const SETTING_ROWS = 7;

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
            _selection = (_selection + 1) % 8;
        } else if (_page == CONFIGURACOES) {
            _settingsRow = (_settingsRow + 1) % SETTING_ROWS;
        } else if (_page <= ESTATISTICAS) {
            _page = (_page + 1) % 6;
            _autoThermalPage = false;
        }
        WatchUi.requestUpdate();
    }

    function onPreviousPage() as Void {
        if (_page == SELETOR) {
            _selection = (_selection + 7) % 8;
        } else if (_page == CONFIGURACOES) {
            _settingsRow = (_settingsRow + SETTING_ROWS - 1) % SETTING_ROWS;
        } else if (_page <= ESTATISTICAS) {
            _page = (_page + 5) % 6;
            _autoThermalPage = false;
        }
        WatchUi.requestUpdate();
    }

    function onSelect() as Void {
        if (_page == SELETOR) {
            _page = _selection;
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
                _page = CONECTIVIDADE;
            } else if (_settingsRow == 5) {
                _page = DIAGNOSTICO;
            } else {
                _page = _previousPage;
            }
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
        if (_page != CONFIGURACOES) {
            if (_page <= ESTATISTICAS || _page == COMPROVACOES) {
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
        else if (_page == TEMPOS) { drawTimes(dc, cx, h); }
        else if (_page == ESTATISTICAS) { drawStats(dc, cx, h); }
        else if (_page == COMPROVACOES) { drawProof(dc, cx, h); }
        else if (_page == CONFIGURACOES) { drawSettings(dc, cx, h); }
        else if (_page == CONECTIVIDADE) { drawConnection(dc, cx, h); }
        else if (_page == DIAGNOSTICO) { drawDiagnostic(dc, cx, h); }
        else { drawSelector(dc, cx, h); }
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

        text(dc, cx, h * 0.05,
            sourceText(_session.hasGps() ? "VOO " + modeText() : "BUSCANDO GPS"),
            Graphics.FONT_XTINY, sourceColor());
        label(dc, cx, h * 0.14, "RUMO SOLO");

        // North-up: the green arrow is the course, the purple one where the wind blows to.
        if (heading != null) { arrow(dc, w * 0.21, h * 0.30, w * 0.065, heading, GREEN); }
        value(dc, cx, h * 0.23, numberText(heading, "%.0f", "°"), Graphics.FONT_LARGE);
        if (windFrom != null && wind != null) {
            arrow(dc, w * 0.79, h * 0.26, w * 0.05, windFrom + 180, PURPLE);
            text(dc, w * 0.79, h * 0.31, speedText(wind), Graphics.FONT_XTINY, PURPLE);
        } else {
            text(dc, w * 0.79, h * 0.25, "--", Graphics.FONT_SMALL, PURPLE);
        }
        rule(dc, w, h * 0.41);

        label(dc, cx, h * 0.42, "ALTURA AGL");
        value(dc, cx, h * 0.50, heightText(_session.xcValue("agl_m", -100, 12000)),
            Graphics.FONT_LARGE);
        rule(dc, w, h * 0.66);

        label(dc, cx, h * 0.67, "VEL. SOLO");
        value(dc, cx, h * 0.76, speedText(_session.value("speed")), Graphics.FONT_MEDIUM);
    }

    private function drawNavigation(dc, w, h) as Void {
        var cx = w / 2;
        var name = _session.mode == 0 && !_session.demo ? null : _session.waypointName();
        var turn = relative(_session.xcValue("bearing_deg", 0, 360));

        text(dc, cx, h * 0.08, sourceText("PROXIMO PONTO"), Graphics.FONT_XTINY, sourceColor());
        value(dc, cx, h * 0.17, name == null ? "SEM ALVO" : name, Graphics.FONT_SMALL);
        dc.setColor(0x4C5258, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, h * 0.48, w * 0.18);
        if (turn != null) {
            arrow(dc, cx, h * 0.48, w * 0.12, turn, GREEN);
        } else {
            value(dc, cx, h * 0.43, "--", Graphics.FONT_MEDIUM);
        }
        value(dc, cx, h * 0.71, distanceText(_session.xcValue("distance_m", 0, 2000000)),
            Graphics.FONT_LARGE);
    }

    private function drawThermal(dc, w, h) as Void {
        var cx = w / 2;
        var cy = h * 0.49;
        var radius = w * 0.14;
        var vario = _session.value("vario");

        drawGauge(dc, w, h, vario, _session.xcValue("thermal_avg_mps", -30, 30));

        var origin = _session.valueOrigin("vario");
        var title = _session.thermalActive() ? "GIRANDO" : "TERMICA";
        text(dc, cx, h * 0.10, sourceText(title), Graphics.FONT_XTINY, sourceColor());
        value(dc, cx, h * 0.18, varioText(vario), Graphics.FONT_MEDIUM);
        if (origin.equals("G")) { label(dc, cx, h * 0.29, "ESTIMATIVA"); }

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
            text(dc, cx, h * 0.65, "SAIDA " + name, Graphics.FONT_XTINY, AMBER);
        }
        var from = _session.xcValue("wind_from_deg", 0, 360);
        var wind = _session.xcValue("wind_mps", 0, 100);
        var downwind = relative(from == null ? null : from + 180);
        if (downwind != null && wind != null) {
            arrow(dc, w * 0.36, h * 0.79, w * 0.035, downwind, PURPLE);
            text(dc, w * 0.54, h * 0.75, speedText(wind), Graphics.FONT_XTINY, PURPLE);
        }
    }

    // Arc from 9 o'clock (zero): clockwise for lift, counter-clockwise for sink.
    private function drawGauge(dc, w, h, vario, average) as Void {
        var cx = w / 2;
        var cy = h / 2;
        var limit = _session.imperial ? 10.16 : 10.0; // 2000 ft/min or 10 m/s
        var outer = w / 2 - 6;

        for (var i = -5; i <= 5; i += 1) {
            var tick = Math.toRadians(180 - i * 33);
            dc.setColor(i > 0 ? GREEN : (i < 0 ? RED : Graphics.COLOR_WHITE),
                Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            dc.drawLine(cx + (outer - 16) * Math.cos(tick), cy - (outer - 16) * Math.sin(tick),
                cx + (outer - 4) * Math.cos(tick), cy - (outer - 4) * Math.sin(tick));
        }

        if (average != null) { gaugeMarker(dc, cx, cy, outer, average / limit, 0xFF982E, 9); }
        if (vario != null) {
            var sweep = (clamp(vario / limit) * 165).toNumber();
            var color = vario >= 0 ? GREEN : RED;
            // Equal start and end angles would draw a full circle.
            if (sweep != 0) {
                dc.setColor(color, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(10);
                dc.drawArc(cx, cy, outer - 5,
                    sweep > 0 ? Graphics.ARC_CLOCKWISE : Graphics.ARC_COUNTER_CLOCKWISE,
                    180, (180 - sweep + 360) % 360);
            }
            gaugeMarker(dc, cx, cy, outer, vario / limit, color, 15);
        }
        dc.setPenWidth(1);
    }

    private function clamp(ratio) {
        if (ratio > 1) { return 1; }
        return ratio < -1 ? -1 : ratio;
    }

    private function gaugeMarker(dc, cx, cy, outer, ratio, color, size) as Void {
        var rad = Math.toRadians(180 - clamp(ratio) * 165);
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
        metric(dc, w * 0.30, h * 0.64, clockText(_session.xcValue("ballast_s", 0, 3600)), "LASTRO");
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
        label(dc, cx, h * 0.26, "APP ABERTO");
        value(dc, cx, h * 0.37,
            numberText(_session.elapsedMinutes(), "%.0f", " min"), Graphics.FONT_LARGE);
        label(dc, cx, h * 0.60, "TEMPO DE VOO: --");
        navFooter(dc, cx, h);
    }

    private function drawStats(dc, cx, h) as Void {
        header(dc, cx, h, "ESTATISTICAS");
        label(dc, cx, h * 0.28, "DADOS DE VOO");
        value(dc, cx, h * 0.38, "--", Graphics.FONT_MEDIUM);
        label(dc, cx, h * 0.58, "AGUARDANDO XCSOAR");
        navFooter(dc, cx, h);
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
            "CONECTIVIDADE",
            "DIAGNOSTICO",
            "VOLTAR"
        ];
        for (var i = 0; i < rows.size(); i += 1) {
            text(dc, cx, h * (0.22 + i * 0.094),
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
        if (_selection == NAVEGACAO) { return "NAVEGACAO"; }
        if (_selection == TERMICA) { return "TERMICA"; }
        if (_selection == PROVA) { return "PROVA"; }
        if (_selection == TEMPOS) { return "TEMPOS"; }
        if (_selection == ESTATISTICAS) { return "ESTATISTICAS"; }
        if (_selection == COMPROVACOES) { return "COMPROVACOES"; }
        return "CONFIGURACOES";
    }

    private function drawSelector(dc, cx, h) as Void {
        header(dc, cx, h, "TELAS");
        label(dc, cx, h * 0.28, (_selection + 1).format("%d") + " / 8");
        value(dc, cx, h * 0.42, selectedTitle(), Graphics.FONT_SMALL);
        text(dc, cx, h * 0.72, "START ABRE", Graphics.FONT_XTINY, 0x83919D);
    }
}
