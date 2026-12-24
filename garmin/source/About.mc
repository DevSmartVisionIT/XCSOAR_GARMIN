import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// What the app is and which version is installed. Raise VERSION with each
// release, together with versionName in android/app/build.gradle.
module About {
    const VERSION = "1.3";

    function open() as Void {
        WatchUi.pushView(new AboutView(), new WatchUi.BehaviorDelegate(), WatchUi.SLIDE_LEFT);
    }
}

class AboutView extends WatchUi.View {
    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        line(dc, w, h * 0.17, "XC no pulso", Graphics.FONT_XTINY, Graphics.COLOR_LT_GRAY);
        line(dc, w, h * 0.34, "v" + About.VERSION, Graphics.FONT_LARGE, Graphics.COLOR_GREEN);
        line(dc, w, h * 0.50, L.t("Projeto aberto") + " (GPL)", Graphics.FONT_XTINY,
            Graphics.COLOR_WHITE);
        line(dc, w, h * 0.62, L.t("Aceitamos doações"), Graphics.FONT_XTINY, Graphics.COLOR_YELLOW);
        line(dc, w, h * 0.74, "github.com/sponsors/", Graphics.FONT_XTINY, Graphics.COLOR_LT_GRAY);
        line(dc, w, h * 0.83, "DevSmartVisionIT", Graphics.FONT_XTINY, Graphics.COLOR_LT_GRAY);
    }

    private function line(dc, w, y, text, font, color) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, y, font, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
