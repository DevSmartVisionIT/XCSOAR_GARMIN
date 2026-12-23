import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// XCFlight v0.4 experimental. XCSoar remains responsible for the official flight log.
class XcFlightApp extends Application.AppBase {
    private var _session;

    function initialize() {
        AppBase.initialize();
        _session = new FlightSession();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        L.load();
        var view = new FlightView(_session);
        return [view, new FlightInput(view)];
    }

    function onStop(state as Dictionary?) as Void {
        _session.stop();
    }
}

class FlightInput extends WatchUi.BehaviorDelegate {
    private var _view;

    function initialize(view) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onNextPage() as Boolean {
        _view.onNextPage();
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.onPreviousPage();
        return true;
    }

    function onSelect() as Boolean {
        _view.onSelect();
        return true;
    }

    function onBack() as Boolean {
        _view.onBack();
        return true;
    }

    function onMenu() as Boolean {
        _view.showMenu();
        return true;
    }
}
