import Toybox.Activity;
import Toybox.ActivityRecording;
import Toybox.FitContributor;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

// Saves the flight as a Garmin activity (FIT track) while the logbook says
// it is flying. It is not an IGC file and does not replace the flight logger.
class FlightRecorder {
    private var _record = null;
    private var _startedAt = 0;
    private var _pressure = null; // Pressure altitude field, for the IGC backup.

    function isRecording() { return _record != null; }

    // Raw barometer in Pa, stored as altitude on the 1013.25 hPa datum.
    function feed(pascal) as Void {
        if (_pressure != null && pascal != null && pascal > 0) {
            _pressure.setData(44330.77 * (1.0 - Math.pow(pascal / 101325.0, 0.190263)));
        }
    }

    // Returns :started, :saved or null when nothing changed.
    function sync(flying) {
        if (!(Toybox has :ActivityRecording)) { return null; }
        if (flying && _record == null) {
            _record = ActivityRecording.createSession({
                :name => "XCFlight", :sport => Activity.SPORT_FLYING
            });
            _pressure = _record.createField("press_alt", 0, FitContributor.DATA_TYPE_FLOAT,
                {:mesgType => FitContributor.MESG_TYPE_RECORD, :units => "m"});
            _record.start();
            _startedAt = System.getTimer();
            return :started;
        }
        if (!flying && _record != null) {
            _record.stop();
            // Shorter than a minute is a test or a false start.
            var keep = System.getTimer() - _startedAt >= 60000;
            if (keep) { _record.save(); } else { _record.discard(); }
            _record = null;
            _pressure = null;
            return keep ? :saved : null;
        }
        return null;
    }
}
