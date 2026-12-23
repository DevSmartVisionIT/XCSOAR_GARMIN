import Toybox.Lang;

// Detects thermalling from the GPS course alone, one sample per second.
// Starts after 150 degrees turned the same way within 15 s; ends when the
// last 8 s add up to less than 30 degrees: about 5 s after the turn stops,
// time to find the lift again and re-centre before the screen changes.
class Circling {
    const MIN_SPEED = 12.0; // m/s: ignores walking and taxiing in circles.

    var active = false;
    private var _turns = [] as Array<Numeric>;
    private var _heading = null;

    function feed(heading, speed) {
        var turn = 0;
        if (heading != null && speed != null && speed >= MIN_SPEED) {
            if (_heading != null) {
                turn = heading - _heading;
                if (turn > 180) { turn -= 360; }
                if (turn < -180) { turn += 360; }
                if (turn.abs() > 45) { turn = 0; } // A GPS jump, not a turn.
            }
            _heading = heading;
        } else {
            _heading = null;
        }
        _turns.add(turn);
        if (_turns.size() > 15) { _turns = _turns.slice(1, null) as Array<Numeric>; }
        var recent = 0;
        var tail = 0;
        var turns = _turns as Array<Numeric>;
        for (var i = 0; i < turns.size(); i += 1) {
            recent += turns[i];
            if (i >= turns.size() - 8) { tail += turns[i]; }
        }
        if (!active && recent.abs() >= 150) {
            active = true;
        } else if (active && tail.abs() < 30) {
            active = false;
            _turns = [] as Array<Numeric>;
        }
        return active;
    }
}
