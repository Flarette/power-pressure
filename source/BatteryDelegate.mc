import Toybox.Lang;
import Toybox.WatchUi;

// Input on the main and Details pages (R6, R14, R33). On the watch, START and a tap both raise onSelect first, then
// onKey or onTap, and BACK raises onBack, then onKey (probe question 3). onSelect returns false, so START acts in
// onKey and a tap does nothing.
class BatteryDelegate extends WatchUi.BehaviorDelegate {

    private var app as PowerPressureApp;
    private var view as BatteryView;

    function initialize(app as PowerPressureApp, view as BatteryView) {
        BehaviorDelegate.initialize();
        self.app = app;
        self.view = view;
    }

    function onSelect() as Boolean {
        return false;
    }

    // START opens the BMS list from either page.
    function onKey(keyEvent as KeyEvent) as Boolean {
        if (keyEvent.getKey() != WatchUi.KEY_ENTER) {
            return false;
        }
        app.openList();
        return true;
    }

    // R14: a swipe up or down on either page switches to the other one.
    function onNextPage() as Boolean {
        return switchPage();
    }

    function onPreviousPage() as Boolean {
        return switchPage();
    }

    // BACK on Details returns to the main page; on the main page, false lets it close the app.
    function onBack() as Boolean {
        if (!view.details()) {
            return false;
        }
        view.show(0);
        return true;
    }

    private function switchPage() as Boolean {
        view.show(view.details() ? 0 : 1);
        return true;
    }
}
