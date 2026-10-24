import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Test;
import Toybox.WatchUi;

// The views and delegates driven as the system drives them, on a session over FakeLink (SessionRun).
(:test)
module ViewCases {

    // An off-screen Dc to draw on. The views draw from the session alone, and drawing past its edges is clipped.
    function dc() as Dc {
        var bitmap = Graphics.createBufferedBitmap({:width => 8, :height => 8}).get() as BufferedBitmap;
        return bitmap.getDc();
    }

    // The texts view draws in one update, each once per pass of its weight.
    function texts(view as BatteryView) as Array<String> {
        var dc = new RecordingDc();
        view.onUpdate(dc as Object as Dc);
        return dc.texts;
    }

    // Whether texts hold text, as drawn says.
    function drew(logger as Logger, texts as Array<String>, text as String, drawn as Boolean) as Boolean {
        var found = false;
        for (var i = 0; i < texts.size(); i++) {
            found = found || texts[i].equals(text);
        }
        if (found != drawn) {
            logger.error((drawn ? "didn't draw <" : "drew <") + text + "> among " + texts);
        }
        return found == drawn;
    }

    // The texts of BMS 1's Details page, live with these balancing bits on 8 cells.
    function details(balancing as Number) as Array<String> {
        var run = new SessionRun(true);
        var view = new BatteryView(run.session, run.store, run.clock);
        view.show(1);
        run.connect();
        run.reply(SessionCases.frame(-1000, 7900, 79, balancing));
        return texts(view);
    }

    // A discharging snapshot of a 100 Ah battery at the session clock's start.
    function discharging(remaining as Number, soc as Number) as Snapshot {
        return new Snapshot(SessionClock.utcAt(0), remaining, 10000, soc, -1000, 2600, STATE_DISCHARGING);
    }
}

// Draws on an off-screen Dc and records each text. It wraps a Dc rather than extending one, so callers cast it through
// Object; the methods are those the views call.
(:test)
class RecordingDc {
    var texts as Array<String> = [] as Array<String>;
    private var dc as Dc;

    function initialize() {
        dc = ViewCases.dc();
    }

    function setColor(foreground as Number, background as Number) as Void {
        dc.setColor(foreground, background);
    }

    function clear() as Void {
        dc.clear();
    }

    function setAntiAlias(on as Boolean) as Void {
        dc.setAntiAlias(on);
    }

    function setPenWidth(width as Number) as Void {
        dc.setPenWidth(width);
    }

    function getTextWidthInPixels(text as String, font as FontType) as Number {
        return dc.getTextWidthInPixels(text, font);
    }

    function getFontHeight(font as FontType) as Number {
        return dc.getFontHeight(font);
    }

    function drawText(x as Numeric, y as Numeric, font as FontType, text as String, justification as Number) as Void {
        texts.add(text);
        dc.drawText(x, y, font, text, justification);
    }

    function drawArc(x as Numeric, y as Numeric, radius as Numeric, direction as ArcDirection, start as Numeric,
            end as Numeric) as Void {
        dc.drawArc(x, y, radius, direction, start, end);
    }

    function fillCircle(x as Numeric, y as Numeric, radius as Numeric) as Void {
        dc.fillCircle(x, y, radius);
    }

    function fillPolygon(points as Array<Point2D>) as Void {
        dc.fillPolygon(points);
    }
}

// R14, R33, R36, and R38: through a fallback's connect the pages keep the last live BMS until the fallback answers;
// a BMS chosen in the list shows at once.
(:test)
function batteryViewKeepsTheLastLiveBmsUntilAFallbackAnswers(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(2);
        var store = new BmsStore();
        store.saveCycle("1", [ViewCases.discharging(8000, 80)] as Array<Snapshot>);
        store.saveCycle("2", [ViewCases.discharging(2000, 20)] as Array<Snapshot>);
        var run = new SessionRun(true);
        var view = new BatteryView(run.session, run.store, run.clock);
        run.session.resume();
        run.to(500);
        run.found("JBD-2", -50, "h2");
        run.at(2000);
        var ok = CycleCases.equal(logger, run.link.take(), "scan on, connect h2");
        var texts = ViewCases.texts(view);
        ok = ViewCases.drew(logger, texts, "JBD-1", true) && ok;
        ok = ViewCases.drew(logger, texts, "80", true) && ok;
        ok = ViewCases.drew(logger, texts, "JBD-2", false) && ok;
        run.link.events().onConnected();
        run.link.events().onReady();
        run.reply(JbdFrames.REPLY);
        texts = ViewCases.texts(view);
        ok = ViewCases.drew(logger, texts, "JBD-2", true) && ok;
        ok = ViewCases.drew(logger, texts, "72", true) && ok;
        ok = ViewCases.drew(logger, texts, "JBD-1", false) && ok;

        SessionCases.seed(2);
        Storage.deleteValue("cycle-2");
        var tap = new SessionRun(true);
        view = new BatteryView(tap.session, tap.store, tap.clock);
        tap.session.resume();
        ok = ViewCases.drew(logger, ViewCases.texts(view), "80", true) && ok;
        tap.session.openList();
        tap.found("JBD-2", -50, "h2");
        ok = CycleCases.equal(logger, SessionCases.entries(tap.session), "JBD-2 -50") && ok;
        tap.session.choose(0);
        texts = ViewCases.texts(view);
        ok = ViewCases.drew(logger, texts, "Connecting...", true) && ok;
        return ViewCases.drew(logger, texts, "80", false) && ok;
    } finally {
        box.restore();
    }
}

// R1, D7, and D28: after the 60 s save, the page still counts this session once. Across both sessions the battery falls
// 90 from 80.00 Ah in 1,265 s, so 79.10 Ah lasts 7910 × 1265 / 90 s, 30.9 h.
(:test)
function batteryViewCountsTheSessionOnceAfterItsSave(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var earlier = new Snapshot(SessionClock.utcAt(0) - 1200, 8000, 10000, 80, -1000, 2600, STATE_DISCHARGING);
        new BmsStore().saveCycle("1", [earlier] as Array<Snapshot>);
        var run = new SessionRun(true);
        var view = new BatteryView(run.session, run.store, run.clock);
        run.connect();
        run.reply(SessionCases.frame(-1000, 7900, 79, 0));
        run.to(59000);
        run.reply(SessionCases.frame(-1000, 7800, 78, 0));
        run.at(60000);
        var ok = SessionCases.saved(logger, run.store, "1", 2, null);
        run.to(65000);
        run.reply(SessionCases.frame(-1000, 7910, 79, 0));
        ok = ViewCases.drew(logger, ViewCases.texts(view), "1 d 7 h left", true) && ok;
        run.session.close();
        return ViewCases.drew(logger, ViewCases.texts(view), "1 d 7 h left", true) && ok;
    } finally {
        box.restore();
    }
}

// R41: S3's E5 balances all 8 cells, a list too wide for its column; E2's two cells fit.
(:test)
function batteryViewCountsTheBalancingCellsOnlyWhenTheirListIsTooWide(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var ok = ViewCases.drew(logger, ViewCases.details(0xFF), "8 cells", true);
        var e2 = ViewCases.details(0x14);
        ok = ViewCases.drew(logger, e2, "Cells 3, 5", true) && ok;
        return ViewCases.drew(logger, e2, "2 cells", false) && ok;
    } finally {
        box.restore();
    }
}

// D43: slot 0 is the first row's rectangle, from (62, 120).
(:test)
function listViewTapsTheRowsItDrewUntilItDrawsAgain(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var run = new SessionRun(true);
        run.session.openList();
        run.found("JBD-A", -50, "hA");
        run.found("JBD-B", -60, "hB");
        run.found("JBD-C", -70, "hC");
        run.found("JBD-D", -80, "hD");
        var view = new BmsListView(run.session);
        var dc = ViewCases.dc();
        view.onUpdate(dc);
        var ok = CycleCases.equal(logger, view.rowAt(227, 150), 0);
        view.scroll(1);
        ok = CycleCases.equal(logger, view.rowAt(227, 150), 0) && ok;
        view.onUpdate(dc);
        var row = view.rowAt(227, 150);
        ok = CycleCases.equal(logger, row, 1) && ok;
        run.link.take();
        run.session.choose(row as Number);
        return CycleCases.equal(logger, run.link.take(), "connect hB") && ok;
    } finally {
        box.restore();
    }
}

// R14
(:test)
function batteryDelegateSwipesSwitchPagesEitherWay(logger as Logger) as Boolean {
    var run = new SessionRun(true);
    var view = new BatteryView(run.session, run.store, run.clock);
    var delegate = new BatteryDelegate(Application.getApp() as PowerPressureApp, view);
    delegate.onNextPage();
    var ok = CycleCases.equal(logger, view.details(), true);
    delegate.onNextPage();
    ok = CycleCases.equal(logger, view.details(), false) && ok;
    delegate.onPreviousPage();
    ok = CycleCases.equal(logger, view.details(), true) && ok;
    delegate.onPreviousPage();
    return CycleCases.equal(logger, view.details(), false) && ok;
}

// Records the app's view changes as short strings, as FakeLink records calls.
(:test)
class FakeNavigator {
    private var calls as Array<String> = [] as Array<String>;

    function initialize() {
    }

    function push(view as Views, delegate as InputDelegates) as Void {
        calls.add("push");
    }

    function pop() as Void {
        calls.add("pop");
    }

    function switchTo(view as Views, delegate as InputDelegates) as Void {
        calls.add("switch");
    }

    // The calls since the last take, joined by ", ".
    function take() as String {
        var text = "";
        for (var i = 0; i < calls.size(); i++) {
            text += (i > 0 ? ", " : "") + calls[i];
        }
        calls = [] as Array<String>;
        return text;
    }
}

// R28 and D43. The first launch opens on the list.
(:test)
function appIgnoresATapOnRowsDrawnBeforeLeavingTheScreen(logger as Logger) as Boolean {
    var box = new Sandbox();
    var app = new PowerPressureApp();
    try {
        var link = new FakeLink();
        var navigator = new FakeNavigator();
        var views = app.start(link, new BmsStore(), new SessionClock(), navigator);
        link.events().onRegistered(true);
        var list = views[0] as BmsListView;
        var delegate = views[1] as BmsListDelegate;
        var dc = ViewCases.dc();
        link.events().onFound("JBD-A", -50, "hA");
        list.onUpdate(dc);
        app.onInactive(null);
        app.onActive(null);
        link.take();
        var ok = CycleCases.equal(logger, delegate.tap(227, 150), false);
        app.choose(0);
        ok = CycleCases.equal(logger, navigator.take(), "") && ok;
        ok = CycleCases.equal(logger, link.take(), "") && ok;
        link.events().onFound("JBD-A", -50, "hA");
        list.onUpdate(dc);
        ok = CycleCases.equal(logger, delegate.tap(227, 150), true) && ok;
        ok = CycleCases.equal(logger, navigator.take(), "switch") && ok;
        return CycleCases.equal(logger, link.take(), "connect hA") && ok;
    } finally {
        app.onStop(null);
        box.restore();
    }
}

(:test)
function batteryDelegateBackLeavesDetailsForTheMainPage(logger as Logger) as Boolean {
    var run = new SessionRun(true);
    var view = new BatteryView(run.session, run.store, run.clock);
    var delegate = new BatteryDelegate(Application.getApp() as PowerPressureApp, view);
    var ok = CycleCases.equal(logger, delegate.onBack(), false);
    view.show(1);
    ok = CycleCases.equal(logger, delegate.onBack(), true) && ok;
    return CycleCases.equal(logger, view.details(), false) && ok;
}

(:test)
function listViewStartsAgainFromTheFirstRowWhenItDropsItsRows(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var run = new SessionRun(true);
        run.session.openList();
        run.found("JBD-A", -50, "hA");
        run.found("JBD-B", -60, "hB");
        run.found("JBD-C", -70, "hC");
        run.found("JBD-D", -80, "hD");
        var view = new BmsListView(run.session);
        var dc = ViewCases.dc();
        view.onUpdate(dc);
        view.scroll(1);
        view.onUpdate(dc);
        var ok = CycleCases.equal(logger, view.rowAt(227, 150), 1);
        view.dropRows();
        view.onUpdate(dc);
        return CycleCases.equal(logger, view.rowAt(227, 150), 0) && ok;
    } finally {
        box.restore();
    }
}
