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
