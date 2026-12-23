import Toybox.Attention;
import Toybox.Lang;
import Toybox.Timer;

// Variometer beeps: higher and faster in stronger lift, a low long tone in
// strong sink, silence in between. Plays only if the watch allows tones.
class VarioSound {
    private var _session;
    private var _timer;

    function initialize(session) {
        _session = session;
        _timer = new Timer.Timer();
    }

    function start() as Void { schedule(500); }

    function stop() as Void { _timer.stop(); }

    // Silence while an alarm plays.
    function hold(ms) as Void {
        _timer.stop();
        schedule(ms);
    }

    // [frequency Hz, beep ms, ms until the next beep], or null for silence.
    static function pattern(vario) as Array? {
        if (vario == null) { return null; }
        if (vario > 0.2) {
            var freq = (700 + vario * 220).toNumber();
            var period = (650 - vario * 100).toNumber();
            return [freq > 2000 ? 2000 : freq, 100, period < 200 ? 200 : period];
        }
        if (vario < -2.0) { return [350, 450, 1200]; }
        return null;
    }

    private function schedule(ms) as Void {
        _timer.start(method(:onBeat), ms, false);
    }

    function onBeat() as Void {
        var beep = _session.sound ? pattern(_session.value("vario")) : null;
        if (beep == null) {
            schedule(500);
            return;
        }
        if ((Attention has :playTone) && (Attention has :ToneProfile)) {
            Attention.playTone({
                :toneProfile => [new Attention.ToneProfile(beep[0] as Number, beep[1] as Number)]
            });
        }
        schedule(beep[2] as Number);
    }
}
