import Toybox.Lang;
import Toybox.WatchUi;

// Input in the BMS list (R6, R33): a tap on a row chooses it, START scans again, swipes scroll, and BACK returns. As on
// the pages, onSelect returns false so that onKey and onTap act (probe question 3).
class BmsListDelegate extends WatchUi.BehaviorDelegate {

    private var app as PowerPressureApp;
    private var view as BmsListView;

    function initialize(app as PowerPressureApp, view as BmsListView) {
        BehaviorDelegate.initialize();
        self.app = app;
        self.view = view;
    }

    function onSelect() as Boolean {
        return false;
    }

    function onKey(keyEvent as KeyEvent) as Boolean {
        if (keyEvent.getKey() != WatchUi.KEY_ENTER) {
            return false;
        }
        app.rescan();
        return true;
    }

    function onTap(clickEvent as ClickEvent) as Boolean {
        var at = clickEvent.getCoordinates();
        return tap(at[0], at[1]);
    }

    // A tap at x, y, apart from its ClickEvent for tests: true when it chose a row.
    function tap(x as Number, y as Number) as Boolean {
        var row = view.rowAt(x, y);
        if (row == null) {
            return false;
        }
        app.choose(row);
        return true;
    }

    function onNextPage() as Boolean {
        view.scroll(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        view.scroll(-1);
        return true;
    }

    // BACK returns to the page the list was opened from; on the first launch, false lets it close the app.
    function onBack() as Boolean {
        return app.closeList();
    }
}
