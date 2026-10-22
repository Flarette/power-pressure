import Toybox.Application;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

// The live build's link factory; MockLink.mc holds the mock build's (D4).
(:live)
function makeLink() as Link {
    return new BleLink();
}

// The glance constructs this class too, so initialize creates nothing; the session and the link
// exist only from getInitialView on (D17), and every callback that reaches them checks for them.
class PowerPressureApp extends Application.AppBase {

    // D3: one Timer drives the session.
    static const TICK_MS = 1000;

    private var session as BmsSession or Null = null;
    private var timer as Timer.Timer or Null = null;
    private var pages as BatteryView or Null = null;
    // Whether the list is on screen, and whether it was opened over the pages rather than at the first launch.
    private var listing as Boolean = false;
    private var overPages as Boolean = false;
    // From onInactive to onActive. getInitialView starts the session, so an onActive at launch, which the SDK docs
    // neither promise nor rule out, changes nothing.
    private var inactive as Boolean = false;

    function initialize() {
        AppBase.initialize();
    }

    // Strict type checking (-l 3) rejects app-only views in an app that has a glance unless this check is off.
    (:typecheck(disableGlanceCheck), :app)
    function getInitialView() as [Views] or [Views, InputDelegates] {
        var clock = new SystemClock();
        var store = new BmsStore();
        // BleLink registers its profile as it's created, just before the session; MockLink seeds Storage, before the
        // store is read.
        var session = new BmsSession(makeLink(), store, clock);
        self.session = session;
        var pages = new BatteryView(session, store, clock);
        self.pages = pages;
        startTimer();
        // R33: the first launch, with nothing chosen, opens on the list.
        if (store.list().size() == 0) {
            session.openList();
            listing = true;
            var list = new BmsListView(session);
            return [list, new BmsListDelegate(self, list)];
        }
        session.resume();
        return [pages, new BatteryDelegate(self, pages)];
    }

    (:glance)
    function getGlanceView() as [GlanceView] or [GlanceView, GlanceViewDelegate] or Null {
        return [new PlaceholderGlance()];
    }

    // R28: coming back scans again, for the list if it's on screen, as suspend closed it.
    (:typecheck(disableGlanceCheck))
    function onActive(state as Dictionary?) as Void {
        var session = self.session;
        if (session == null || !inactive) {
            return;
        }
        inactive = false;
        if (listing) {
            session.openList();
        } else {
            session.resume();
        }
        startTimer();
        WatchUi.requestUpdate();
    }

    // R28: leaving the screen saves the snapshot and releases the BMS.
    (:typecheck(disableGlanceCheck))
    function onInactive(state as Dictionary?) as Void {
        var session = self.session;
        if (session == null) {
            return;
        }
        inactive = true;
        stopTimer();
        session.suspend();
    }

    (:typecheck(disableGlanceCheck))
    function onStop(state as Dictionary?) as Void {
        var session = self.session;
        if (session == null) {
            return;
        }
        stopTimer();
        session.close();
    }

    // D3 and D44: redraws only when the session says the pages changed.
    (:typecheck(disableGlanceCheck))
    function onTick() as Void {
        var session = self.session;
        if (session != null && session.tick()) {
            WatchUi.requestUpdate();
        }
    }

    // START on either page (R33). The session releases the BMS, which doesn't advertise while connected.
    (:typecheck(disableGlanceCheck))
    function openList() as Void {
        var session = self.session;
        if (session == null) {
            return;
        }
        session.openList();
        listing = true;
        overPages = true;
        var list = new BmsListView(session);
        WatchUi.pushView(list, new BmsListDelegate(self, list), WatchUi.SLIDE_LEFT);
    }

    // BACK in the list: back to the page it was opened from, searching again. False on the first launch, with no
    // page under the list, so BACK closes the app.
    (:typecheck(disableGlanceCheck))
    function closeList() as Boolean {
        var session = self.session;
        if (session == null || !overPages) {
            return false;
        }
        session.closeList();
        listing = false;
        overPages = false;
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    // A tap on a list row, an index into the last listEntries: connects to it and returns to the main page.
    (:typecheck(disableGlanceCheck))
    function choose(row as Number) as Void {
        var session = self.session;
        var pages = self.pages;
        if (session == null || pages == null) {
            return;
        }
        session.choose(row);
        listing = false;
        pages.show(0);
        if (overPages) {
            overPages = false;
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        } else {
            WatchUi.switchToView(pages, new BatteryDelegate(self, pages), WatchUi.SLIDE_LEFT);
        }
    }

    // START in the list.
    (:typecheck(disableGlanceCheck))
    function rescan() as Void {
        var session = self.session;
        if (session != null) {
            session.rescan();
        }
    }

    (:typecheck(disableGlanceCheck))
    private function startTimer() as Void {
        var timer = self.timer;
        if (timer == null) {
            timer = new Timer.Timer();
            self.timer = timer;
        }
        timer.stop();
        timer.start(method(:onTick), TICK_MS, true);
    }

    private function stopTimer() as Void {
        var timer = self.timer;
        if (timer != null) {
            timer.stop();
        }
    }
}
