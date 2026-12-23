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

    // The watch offers no volume control; the pitch changes how loud it sounds.
    static function tuned(hz, pitch) as Number {
        var factor = pitch == 0 ? 0.7 : (pitch == 2 ? 1.6 : 1.0);
        return (hz * factor).toNumber();
    }

    // [frequency Hz, beep ms, ms until the next beep], or null for silence.
    static function pattern(vario) as Array? {
        if (vario == null) { return null; }
        if (vario > 0.2) {
            // Steeper up to 1 m/s, so weak days still sound different.
            var freq = vario <= 1.0 ? 600 + (vario - 0.2) * 500 : 1000 + (vario - 1.0) * 200;
            var period = vario <= 1.0 ? 850 - (vario - 0.2) * 437.5 : 500 - (vario - 1.0) * 75;
            return [freq > 2000 ? 2000 : freq.toNumber(), 100, period < 200 ? 200 : period.toNumber()];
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
                :toneProfile => [new Attention.ToneProfile(
                    tuned(beep[0] as Number, _session.pitch), beep[1] as Number)]
            });
        }
        schedule(beep[2] as Number);
    }
}
