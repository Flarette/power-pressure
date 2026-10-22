import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Test;

// The views and delegates driven as the system drives them, on a session over FakeLink (SessionRun).
(:test)
module ViewCases {

    // An off-screen Dc to draw on. The views draw from the session alone, and drawing past its edges is clipped.
    function dc() as Dc {
        var bitmap = Graphics.createBufferedBitmap({:width => 8, :height => 8}).get() as BufferedBitmap;
        return bitmap.getDc();
    }
}

// D43: a tap refers to the rows the last draw showed. Slot 0 is the first row's rectangle, from (62, 120).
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

// R14: a swipe up or down on either page switches to the other one.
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
