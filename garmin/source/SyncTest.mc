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
function varioBeepsFollowTheClimb(logger as Test.Logger) as Boolean {
    var weak = VarioSound.pattern(0.5) as Array;
    var strong = VarioSound.pattern(4.0) as Array;
    return VarioSound.pattern(null) == null && VarioSound.pattern(0.0) == null &&
        VarioSound.pattern(-1.0) == null && VarioSound.pattern(-3.0) != null &&
        strong[0] > weak[0] && strong[2] < weak[2] &&
        // Weak lift: +0.3 and +1.0 m/s are clearly apart.
        (VarioSound.pattern(0.3) as Array)[2] - (VarioSound.pattern(1.0) as Array)[2] >= 250;
}

(:test)
function circlingIsDetectedFromCourseOnly(logger as Test.Logger) as Boolean {
    var circling = new Circling();
    for (var i = 0; i < 20; i += 1) { circling.feed(90, 30.0); }
    var ok = !circling.active;
    for (var i = 0; i < 15; i += 1) { circling.feed((90 + i * 15) % 360, 28.0); }
    ok = ok && circling.active;
    for (var i = 0; i < 20; i += 1) { circling.feed(300, 30.0); }
    ok = ok && !circling.active;
    var walking = new Circling();
    for (var i = 0; i < 30; i += 1) { walking.feed((i * 20) % 360, 1.5); }
    return ok && !walking.active;
}

(:test)
function gateRecordsAnnouncementThenStart(logger as Test.Logger) as Boolean {
    var keys = ["tg_min", "tg_open", "tg_start", "tg_point", "tg_bearing", "tg_zero"];
    for (var i = 0; i < keys.size(); i += 1) { Storage.deleteValue(keys[i]); }
    var gate = new Gate("tg_");
    var ok = gate.toOpen(1000) == null;
    gate.press(1000);                       // "Gate opens in 20 minutes".
    ok = ok && gate.openAt == 2200 && !gate.press(1100) && gate.openAt == 2200;
    gate.adjust(-5, 1100);                  // Committee changed it.
    ok = ok && gate.openAt == 1900 && gate.minutes == 20;
    gate.press(1950);                       // First press only asks.
    ok = ok && gate.startedAt == null;
    gate.press(1952);
    ok = ok && gate.startedAt == 1952;
    gate.turnBearing(-10);
    gate.setZero([-27.9, -53.33]);
    var restarted = new Gate("tg_");
    ok = ok && restarted.startedAt == 1952 && restarted.bearing == 350 && restarted.zero != null;
    restarted.cancel();
    ok = ok && restarted.openAt == null && restarted.startedAt == null;
    for (var i = 0; i < keys.size(); i += 1) { Storage.deleteValue(keys[i]); }
    return ok;
}

(:test)
function newFlightForgetsTheLastStart(logger as Test.Logger) as Boolean {
    var keys = ["nf_min", "nf_open", "nf_start", "nf_point", "nf_bearing", "nf_zero"];
    for (var i = 0; i < keys.size(); i += 1) { Storage.deleteValue(keys[i]); }
    var gate = new Gate("nf_");
    gate.press(1000);                       // Announced on this launch.
    gate.newFlight(1100);
    var ok = gate.openAt == 2200;
    gate.press(2300);
    gate.press(2301);
    ok = ok && gate.startedAt == 2301;
    gate.turnBearing(20);
    gate.newFlight(9000);
    ok = ok && gate.openAt == null && gate.startedAt == null && gate.bearing == 20;
    for (var i = 0; i < keys.size(); i += 1) { Storage.deleteValue(keys[i]); }
    return ok;
}

(:test)
function circlingHoldsAShortStraightening(logger as Test.Logger) as Boolean {
    var circling = new Circling();
    for (var i = 0; i < 20; i += 1) { circling.feed((i * 15) % 360, 25.0); }
    for (var i = 0; i < 5; i += 1) { circling.feed(285, 25.0); }
    var ok = circling.active;
    for (var i = 0; i < 4; i += 1) { circling.feed(285, 25.0); }
    return ok && !circling.active;
}

(:test)
function integratorAveragesTheLast30Seconds(logger as Test.Logger) as Boolean {
    var session = new FlightSession();
    var ok = session.integratedClimb() == null;
    for (var i = 0; i < 30; i += 1) { session.feedIntegrator(-1.0); }
    for (var i = 0; i < 15; i += 1) { session.feedIntegrator(3.0); }
    ok = ok && (session.integratedClimb() - 1.0).abs() < 0.01;
    session.feedIntegrator(null);
    return ok && session.integratedClimb() == null;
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
    L.lang = 0;
    L.table = null; // Portuguese notices, whatever the watch speaks.
    var session = new FlightSession();
    session.receive(packet(1, false));
    var before = session.armed() == false && session.notice() == null;
    session.receive(packet(2, true));
    return before && session.armed() == true && "REGISTRADO".equals(session.notice());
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
