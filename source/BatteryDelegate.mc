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

    // A swipe up moves from the main page to Details, and a swipe down back.
    function onNextPage() as Boolean {
        view.show(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        view.show(0);
        return true;
    }

    // BACK on Details returns to the main page; on the main page, false lets it close the app.
    function onBack() as Boolean {
        if (!view.details()) {
            return false;
        }
        view.show(0);
        return true;
    }
}
