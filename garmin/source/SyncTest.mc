import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.Test;

// Run with: monkeyc --unit-test, then monkeydo <prg> fr170 /t
// The simulator freezes after watchCommandWaitsForPhone (transmit with no phone):
// restart it and run the remaining tests by name, after /t.
// (:test) functions are left out of normal builds; the helper takes no logger, so
// it cannot carry that annotation.
function packet(seq, armed) {
    return {
        "v" => 1, "type" => "telemetry", "origin" => "xcsoar",
        "sid" => "teste", "seq" => seq, "armed" => armed
    };
}

// Feeds one sample a second, turning "step" degrees each time.
function climb(session, from, seconds, step, vario) {
    for (var i = 0; i < seconds; i += 1) {
        var heading = (step * i + 3600) % 360;
        session.feedClimb(vario, heading, from + i * 1000);
    }
}

(:test)
function thermalsKeepSideAndClimbOrder(logger as Test.Logger) as Boolean {
    var session = new FlightSession();
    climb(session, 0, 60, 15, 1.0);        // Right, 60 s, +1.
    climb(session, 60000, 30, 0, -1.0);    // Lift lost: the thermal ends.
    climb(session, 100000, 90, -15, 3.0);  // Left, 90 s, +3.
    climb(session, 190000, 30, 0, -1.0);
    climb(session, 230000, 10, 15, 2.0);   // Too short.
    climb(session, 240000, 30, 0, -1.0);
    climb(session, 280000, 60, 0, 2.0);    // Straight line, no side.
    session.closeClimb();
    var list = session.thermalsByClimb();
    return list.size() == 2 &&
        (list[0] as Array)[0] == false && (list[1] as Array)[0] == true &&
        (list[0] as Array)[2] == 89 && (list[1] as Array)[2] == 59;
}

(:test)
function lookingAheadNeverMovesTheTask(logger as Test.Logger) as Boolean {
    var session = new FlightSession();
    var data = packet(1, false) as Dictionary;
    data["task_index"] = 1;
    data["task_points"] = [["Largada", 0, 0], ["Ponto 02", 3400, 420],
        ["Ponto 03", 28400, 150]];
    session.receive(data);
    var ok = session.shownPoint()[3] == 2 && !session.shownPoint()[5];
    session.lookAhead();
    ok = ok && session.shownPoint()[3] == 3 && session.shownPoint()[5];
    session.lookAhead(); // Wraps to the active point.
    ok = ok && session.shownPoint()[3] == 2 && !session.shownPoint()[5];
    session.lookAhead();
    var next = packet(2, false) as Dictionary;
    next["task_index"] = 2;
    next["task_points"] = data["task_points"];
    session.receive(next); // XCSoar advanced.
    return ok && session.shownPoint()[3] == 3 && !session.shownPoint()[5];
}

(:test)
function ballastCountsOnlyOpenTime(logger as Test.Logger) as Boolean {
    var keys = ["tb_total", "tb_used", "tb_open"];
    for (var i = 0; i < keys.size(); i += 1) { Storage.deleteValue(keys[i]); }
    var ballast = new Ballast("tb_");
    var ok = ballast.left(0) == null;
    ballast.adjust(240);
    ballast.toggle(1000);                 // Open.
    ok = ok && ballast.isOpen() && ballast.left(1060) == 180;
    ballast.toggle(1060);                 // Close: time stops counting.
    ok = ok && ballast.left(5000) == 180;
    ballast.toggle(5000);
    var restarted = new Ballast("tb_");   // App closed with the valve open.
    ok = ok && restarted.isOpen() && restarted.left(5100) == 80 &&
        restarted.left(9000) == 0;
    restarted.fill();
    ok = ok && !restarted.isOpen() && restarted.left(9000) == 240;
    for (var i = 0; i < keys.size(); i += 1) { Storage.deleteValue(keys[i]); }
    return ok;
}

(:test)
function logbookSavesAndTotals(logger as Test.Logger) as Boolean {
    var keys = ["t_flights", "t_comps", "t_old", "t_type", "t_comp"];
    for (var i = 0; i < keys.size(); i += 1) { Storage.deleteValue(keys[i]); }
    var book = new Logbook("t_");
    book.addCompetition("Regional");
    book.begin(true);
    book.addThermal(true, 2.0);
    book.addThermal(true, 3.0);
    book.addThermal(false, 1.0);
    book.setPoints(250);
    book.finish();
    book.cycleType(); // COMPETITION -> INSTRUCTION
    book.begin(true);
    book.finish();
    var saved = new Logbook("t_"); // Reload from storage.
    var sum = saved.totals();
    var first = saved.flight(0);
    var ok = saved.count() == 2 && sum[0] == 2 && sum[4] == 1 && sum[5] == 1 &&
        sum[7] == 250 && sum[8] == 2 && sum[9] == 1 &&
        "Regional".equals(first[2]) && first[8] == 3.0;
    saved.remove(0);
    ok = ok && saved.count() == 1 && saved.totals()[7] == 0;
    for (var i = 0; i < keys.size(); i += 1) { Storage.deleteValue(keys[i]); }
    return ok;
}

(:test)
function armedOnPhoneReachesWatch(logger as Test.Logger) as Boolean {
    var session = new FlightSession();
    session.receive(packet(1, false));
    var before = session.armed() == false && session.notice() == null;
    session.receive(packet(2, true));
    return before && session.armed() == true && "ARMADO".equals(session.notice());
}

(:test)
function watchCommandWaitsForPhone(logger as Test.Logger) as Boolean {
    var session = new FlightSession();
    session.receive(packet(1, false));
    session.armPressed();
    var asks = session.command == session.CMD_CONFIRM;
    session.armPressed();
    var waits = session.command == session.CMD_SENDING && session.armed() == false;
    session.receive(packet(2, true));
    return asks && waits && session.command == session.CMD_IDLE && session.armed() == true;
}

(:test)
function phoneChangeCancelsPendingConfirmation(logger as Test.Logger) as Boolean {
    var session = new FlightSession();
    session.receive(packet(1, false));
    session.armPressed();
    session.receive(packet(2, true));
    return session.command == session.CMD_IDLE && session.armed() == true;
}

(:test)
function noLinkSendsNothing(logger as Test.Logger) as Boolean {
    var session = new FlightSession();
    session.armPressed();
    session.armPressed();
    return session.command == session.CMD_FAILED && session.armed() == null;
}
