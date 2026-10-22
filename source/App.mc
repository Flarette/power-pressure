import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

// The live build's link factory; MockLink.mc holds the mock build's (D4).
(:live)
function makeLink() as Link {
    return new BleLink();
}

// How the app moves between its views: WatchUi on the watch, a recorder in tests.
typedef Navigator as interface {
    function push(view as Views, delegate as InputDelegates) as Void;
    function pop() as Void;
    function switchTo(view as Views, delegate as InputDelegates) as Void;
};

// The app's Navigator: the list slides in from the right and back out.
class ScreenNavigator {

    function initialize() {
    }

    function push(view as Views, delegate as InputDelegates) as Void {
        WatchUi.pushView(view, delegate, WatchUi.SLIDE_LEFT);
    }

    function pop() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function switchTo(view as Views, delegate as InputDelegates) as Void {
        WatchUi.switchToView(view, delegate, WatchUi.SLIDE_LEFT);
    }
}

// The glance and the background service construct this class too, so initialize creates nothing; the session and the
// link exist only from getInitialView on (D17), and every callback that reaches them checks for them. The background
// service reaches the class through getServiceDelegate, so it's (:background), and every app-only method turns off the
// background check as well as the glance check.
(:background)
class PowerPressureApp extends Application.AppBase {

    // D3: one Timer drives the session.
    static const TICK_MS = 1000;
    // D8: the background service's interval.
    static const SERVICE_S = 15 * 60;

    private var session as BmsSession or Null = null;
    private var timer as Timer.Timer or Null = null;
    private var pages as BatteryView or Null = null;
    // The list while it's on screen.
    private var list as BmsListView or Null = null;
    private var navigator as Navigator or Null = null;
    // Whether the list is on screen, and whether it was opened over the pages rather than at the first launch.
    private var listing as Boolean = false;
    private var overPages as Boolean = false;
    // From onInactive to onActive. getInitialView starts the session, so an onActive at launch, which the SDK docs
    // neither promise nor rule out, changes nothing.
    private var inactive as Boolean = false;
    // The reading the complication was last published for (R40).
    private var published as Reading or Null = null;

    function initialize() {
        AppBase.initialize();
    }

    // Strict type checking (-l 3) rejects app-only views in an app that has a glance or a background service unless
    // these checks are off.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]), :app)
    function getInitialView() as [Views] or [Views, InputDelegates] {
        // BleLink registers its profile as it's created, just before the session; MockLink seeds Storage, before the
        // store is read.
        var views = start(makeLink(), new BmsStore(), new SystemClock(), new ScreenNavigator());
        startTimer();
        // R40: a registered interval repeats until it's deleted, and a new registration replaces it, so only a launch
        // with none registers.
        if (Background.getTemporalEventRegisteredTime() == null) {
            Background.registerForTemporalEvent(new Time.Duration(SERVICE_S));
        }
        return views;
    }

    // getInitialView's wiring apart from the Timer, with what it builds on given, so tests can drive the app.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function start(link as Link, store as BmsStore, clock as Clock, navigator as Navigator)
            as [Views, InputDelegates] {
        var session = new BmsSession(link, store, clock);
        self.session = session;
        self.navigator = navigator;
        var pages = new BatteryView(session, store, clock);
        self.pages = pages;
        // R33: the first launch, with nothing chosen, opens on the list.
        if (store.list().size() == 0) {
            session.openList();
            listing = true;
            var list = new BmsListView(session);
            self.list = list;
            return [list, new BmsListDelegate(self, list)];
        }
        session.resume();
        return [pages, new BatteryDelegate(self, pages)];
    }

    (:glance, :typecheck(disableBackgroundCheck))
    function getGlanceView() as [GlanceView] or [GlanceView, GlanceViewDelegate] or Null {
        return [new BatteryGlance()];
    }

    // R40: the service runs apart from the app, and the glance never reaches it.
    (:typecheck(disableGlanceCheck))
    function getServiceDelegate() as [System.ServiceDelegate] {
        return [new ComplicationService()];
    }

    // R28: coming back scans again, for the list if it's on screen, as suspend closed it.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function onActive(state as Dictionary?) as Void {
        var session = self.session;
        if (session == null || !inactive) {
            return;
        }
        inactive = false;
        if (listing) {
            session.openList();
            dropRows();
        } else {
            session.resume();
        }
        startTimer();
        WatchUi.requestUpdate();
    }

    // R28: leaving the screen saves the snapshot and releases the BMS.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function onInactive(state as Dictionary?) as Void {
        var session = self.session;
        if (session == null) {
            return;
        }
        inactive = true;
        stopTimer();
        publish(session);
        session.suspend();
        dropRows();
    }

    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function onStop(state as Dictionary?) as Void {
        var session = self.session;
        if (session == null) {
            return;
        }
        stopTimer();
        publish(session);
        session.close();
        dropRows();
    }

    // D3 and D44: redraws only when the session says the pages changed. R40: publishes each new reading.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function onTick() as Void {
        var session = self.session;
        if (session == null) {
            return;
        }
        if (session.tick()) {
            WatchUi.requestUpdate();
        }
        publish(session);
    }

    // START on either page (R33). The session releases the BMS, which doesn't advertise while connected.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function openList() as Void {
        var session = self.session;
        var navigator = self.navigator;
        if (session == null || navigator == null) {
            return;
        }
        publish(session);
        session.openList();
        listing = true;
        overPages = true;
        var list = new BmsListView(session);
        self.list = list;
        navigator.push(list, new BmsListDelegate(self, list));
    }

    // BACK in the list: back to the page it was opened from, searching again. False on the first launch, with no
    // page under the list, so BACK closes the app.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function closeList() as Boolean {
        var session = self.session;
        var navigator = self.navigator;
        if (session == null || navigator == null || !overPages) {
            return false;
        }
        session.closeList();
        listing = false;
        self.list = null;
        overPages = false;
        navigator.pop();
        return true;
    }

    // A tap on a list row, an index into the last listEntries: connects to it and returns to the main page. The
    // session takes only a row it still lists, which, as dropRows keeps the two together, is a row the list holds; any
    // other leaves the list on screen.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function choose(row as Number) as Void {
        var session = self.session;
        var pages = self.pages;
        var navigator = self.navigator;
        var list = self.list;
        if (session == null || pages == null || navigator == null || list == null || !list.holds(row)) {
            return;
        }
        session.choose(row);
        listing = false;
        self.list = null;
        pages.show(0);
        if (overPages) {
            overPages = false;
            navigator.pop();
        } else {
            navigator.switchTo(pages, new BatteryDelegate(self, pages));
        }
    }

    // START in the list.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    function rescan() as Void {
        var session = self.session;
        if (session != null) {
            session.rescan();
            dropRows();
        }
    }

    // R40: the complication's value for the current BMS, which a session's first reading makes it, with the session's
    // snapshot appended and at its time, as the page shows it. Each reading is a new object, so a frozen one (R35)
    // isn't published again. The tick publishes, and so does every call that ends a session first, as the end drops
    // the reading: one that arrived after the last tick still reaches the complication.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    private function publish(session as BmsSession) as Void {
        var reading = session.reading();
        var live = session.liveSnapshot();
        if (reading == null || reading == published || live == null) {
            return;
        }
        published = reading;
        var source = Stored.glanceSource();
        if (source != null) {
            send(Complication.value(source[0], Cycle.append(source[1], live), live.time));
        }
    }

    // The app's one call to Complications, which unit tests can't observe, so a test's subclass records it instead.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    protected function send(value as String or Null) as Void {
        Complication.publish(value);
    }

    // D43: every call that drops the session's rows also drops what the list drew, so a tap never refers to rows the
    // session no longer holds.
    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    private function dropRows() as Void {
        var list = self.list;
        if (list != null) {
            list.dropRows();
        }
    }

    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    private function startTimer() as Void {
        var timer = self.timer;
        if (timer == null) {
            timer = new Timer.Timer();
            self.timer = timer;
        }
        timer.stop();
        timer.start(method(:onTick), TICK_MS, true);
    }

    (:typecheck([disableBackgroundCheck, disableGlanceCheck]))
    private function stopTimer() as Void {
        var timer = self.timer;
        if (timer != null) {
            timer.stop();
        }
    }
}
