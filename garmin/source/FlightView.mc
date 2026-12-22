import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// One View with lightweight pages prevents sensor interruptions during navigation.
// No XCSoar data is fabricated: missing or stale fields are displayed as "--".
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
            _settingsRow = (_settingsRow + 1) % 5;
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
            _settingsRow = (_settingsRow + 4) % 5;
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
                _page = CONECTIVIDADE;
            } else if (_settingsRow == 3) {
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
        } else if (_page == CONECTIVIDADE) {
            _page = CONFIGURACOES;
        } else if (_page == DIAGNOSTICO) {
            _page = CONFIGURACOES;
        } else if (_page == CONFIGURACOES || _page == SELETOR) {
            _page = _previousPage;
        } else if (_page == TERMICA) {
            _page = VOO;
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
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;

        if (_page == VOO) { drawFlight(dc, cx, h); }
        else if (_page == NAVEGACAO) { drawNavigation(dc, cx, h); }
        else if (_page == TERMICA) { drawThermal(dc, cx, h); }
        else if (_page == PROVA) { drawTask(dc, cx, h); }
        else if (_page == TEMPOS) { drawTimes(dc, cx, h); }
        else if (_page == ESTATISTICAS) { drawStats(dc, cx, h); }
        else if (_page == COMPROVACOES) { drawProof(dc, cx, h); }
        else if (_page == CONFIGURACOES) { drawSettings(dc, cx, h); }
        else if (_page == CONECTIVIDADE) { drawConnection(dc, cx, h); }
        else if (_page == DIAGNOSTICO) { drawDiagnostic(dc, cx, h); }
        else { drawSelector(dc, cx, h); }
    }

    private function header(dc, cx, h, title) as Void {
        dc.setColor(0x78CEFF, Graphics.COLOR_BLACK);
        dc.drawText(cx, h * 0.12, Graphics.FONT_SMALL, title, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0x323C46, Graphics.COLOR_BLACK);
        dc.drawLine(cx * 0.35, h * 0.23, cx * 1.65, h * 0.23);
    }

    private function label(dc, x, y, text) as Void {
        dc.setColor(0xAAB4BF, Graphics.COLOR_BLACK);
        dc.drawText(x, y, Graphics.FONT_XTINY, text, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function value(dc, x, y, text, font) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.drawText(x, y, font, text, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function message(dc, cx, h, title, sub) as Void {
        label(dc, cx, h * 0.32, title);
        value(dc, cx, h * 0.41, sub, Graphics.FONT_MEDIUM);
    }

    private function footer(dc, cx, h, text) as Void {
        dc.setColor(0x83919D, Graphics.COLOR_BLACK);
        dc.drawText(cx, h * 0.82, Graphics.FONT_XTINY, text, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function footerAt(dc, cx, y, text) as Void {
        dc.setColor(0x83919D, Graphics.COLOR_BLACK);
        dc.drawText(cx, y, Graphics.FONT_XTINY, text, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function numberText(n, pattern, suffix) {
        if (n == null) { return "--"; }
        return n.format(pattern) + suffix;
    }

    private function modeText() {
        if (_session.mode == 0) { return "GARMIN"; }
        if (_session.mode == 1) { return "XCSOAR"; }
        return "HIBRIDO";
    }

    private function navFooter(dc, cx, h) as Void {
        // Two short lines: the circular display clips wide text near the bottom edge.
        footerAt(dc, cx, h * 0.76, "UP/DOWN TELAS");
        footerAt(dc, cx, h * 0.84, "START MENU");
    }

    private function drawFlight(dc, cx, h) as Void {
        header(dc, cx, h, "VOO  " + modeText());
        var alt = _session.value("alt");
        label(dc, cx, h * 0.27, "ALTITUDE " + _session.valueOrigin("alt"));
        value(dc, cx, h * 0.35, numberText(alt, "%.0f", " m"), Graphics.FONT_LARGE);
        dc.setColor(0x323C46, Graphics.COLOR_BLACK);
        dc.drawLine(cx * 0.37, h * 0.52, cx * 1.63, h * 0.52);
        label(dc, cx * 0.59, h * 0.56, "VEL. SOLO " + _session.valueOrigin("speed"));
        label(dc, cx * 1.41, h * 0.56, "RUMO " + _session.valueOrigin("heading"));
        var v = _session.value("speed");
        var hdg = _session.value("heading");
        value(dc, cx * 0.59, h * 0.64,
            numberText(v == null ? null : v * 3.6, "%.0f", " km/h"), Graphics.FONT_SMALL);
        value(dc, cx * 1.41, h * 0.64,
            numberText(hdg, "%.0f", "°"), Graphics.FONT_SMALL);
        navFooter(dc, cx, h);
    }

    private function drawNavigation(dc, cx, h) as Void {
        header(dc, cx, h, "NAVEGACAO");
        message(dc, cx, h, "DESTINO ATIVO", "SEM ALVO");
        label(dc, cx, h * 0.65, "ALVO E DISTANCIA DEPENDEM DO XCSOAR");
        navFooter(dc, cx, h);
    }

    private function drawThermal(dc, cx, h) as Void {
        header(dc, cx, h, _session.thermalActive() ? "GIRANDO" : "TERMICA");
        label(dc, cx, h * 0.27, "VERTICAL " + _session.valueOrigin("vario"));
        var vv = _session.value("vario");
        value(dc, cx, h * 0.37, numberText(vv, "%+.1f", " m/s"), Graphics.FONT_LARGE);
        label(dc, cx, h * 0.62, _session.valueOrigin("vario") == "G" ?
            "ESTIMATIVA GARMIN" : "INFORMADO XCSOAR");
        footer(dc, cx, h, "BACK RETORNA / INIBE GIRO");
    }

    private function drawTask(dc, cx, h) as Void {
        header(dc, cx, h, "PROVA");
        message(dc, cx, h, "TAREFA XCSOAR", "SEM PROVA");
        label(dc, cx, h * 0.64, "IGC NO CELULAR");
        navFooter(dc, cx, h);
    }

    private function drawTimes(dc, cx, h) as Void {
        header(dc, cx, h, "TEMPOS");
        label(dc, cx, h * 0.28, "SESSAO DO APLICATIVO");
        value(dc, cx, h * 0.38,
            numberText(_session.elapsedMinutes(), "%.0f", " min"), Graphics.FONT_LARGE);
        label(dc, cx, h * 0.65, "TEMPO DE VOO: --");
        navFooter(dc, cx, h);
    }

    private function drawStats(dc, cx, h) as Void {
        header(dc, cx, h, "ESTATISTICAS");
        message(dc, cx, h, "DADOS DE VOO", "--");
        label(dc, cx, h * 0.64, "AGUARDANDO XCSOAR");
        navFooter(dc, cx, h);
    }

    private function drawProof(dc, cx, h) as Void {
        header(dc, cx, h, "COMPROVACOES");
        label(dc, cx, h * 0.31, "IGC: DESCONHECIDO");
        value(dc, cx, h * 0.43, "SEM EVENTOS", Graphics.FONT_MEDIUM);
        label(dc, cx, h * 0.64, "REGISTRO NO XCSOAR");
        footer(dc, cx, h, "BACK RETORNA");
    }

    private function drawSettings(dc, cx, h) as Void {
        header(dc, cx, h, "CONFIGURACOES");
        drawSettingRow(dc, cx, h * 0.29, 0, "MODO: " + modeText());
        drawSettingRow(dc, cx, h * 0.40, 1,
            _session.autoThermal ? "AUTO GIRANDO: SIM" : "AUTO GIRANDO: NAO");
        drawSettingRow(dc, cx, h * 0.51, 2, "CONECTIVIDADE");
        drawSettingRow(dc, cx, h * 0.62, 3, "DIAGNOSTICO");
        drawSettingRow(dc, cx, h * 0.73, 4, "VOLTAR");
        footer(dc, cx, h, "UP/DOWN  START ALTERA");
    }

    private function drawSettingRow(dc, cx, y, index, text) as Void {
        dc.setColor(_settingsRow == index ? 0x7CE7AD : 0xCFD4DC, Graphics.COLOR_BLACK);
        dc.drawText(cx, y, Graphics.FONT_XTINY,
            (_settingsRow == index ? "> " : "  ") + text,
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function drawConnection(dc, cx, h) as Void {
        header(dc, cx, h, "CONECTIVIDADE");
        label(dc, cx, h * 0.28, "GARMIN / ANDROID / XCSOAR");
        value(dc, cx, h * 0.37,
            _session.hasRemote() ? "RX RECENTE" : "SEM LINK", Graphics.FONT_MEDIUM);
        label(dc, cx, h * 0.54, "PACOTES RX: " + _session.packetCount.format("%d"));
        var age = _session.packetAgeSeconds();
        label(dc, cx, h * 0.64,
            "IDADE: " + (age == null ? "--" : age.format("%d") + " s"));
        footer(dc, cx, h, "AGUARDANDO ANDROID");
    }

    private function drawDiagnostic(dc, cx, h) as Void {
        header(dc, cx, h, "DIAGNOSTICO");
        label(dc, cx, h * 0.28, "GPS EVENTOS: " + _session.gpsEvents.format("%d"));
        label(dc, cx, h * 0.38, "GPS QUALIDADE: " + _session.gpsQuality.format("%d"));
        label(dc, cx, h * 0.48, "GPS ALT: " + numberText(_session.gpsAltitude(), "%.0f", " m"));
        label(dc, cx, h * 0.58, "ALT GARMIN: " + numberText(_session.garminAltitude(), "%.0f", " m"));
        var pressure = _session.ambientPressure();
        label(dc, cx, h * 0.68, "PRESSAO: " +
            numberText(pressure != null ? pressure / 100.0 : null, "%.0f", " hPa"));
        footer(dc, cx, h, "REJEITADOS: " + _session.rejectedPackets.format("%d"));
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
        header(dc, cx, h, "ESCOLHER TELA");
        label(dc, cx, h * 0.31, (_selection + 1).format("%d") + " / 8");
        value(dc, cx, h * 0.42, selectedTitle(), Graphics.FONT_MEDIUM);
        footer(dc, cx, h, "UP/DOWN  START ABRE");
    }
}
