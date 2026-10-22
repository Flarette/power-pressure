import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

(:test)
function appHandsOutOneGlance(logger as Logger) as Boolean {
    var glance = (Application.getApp() as PowerPressureApp).getGlanceView();
    if (glance == null) {
        logger.error("getGlanceView returned null");
        return false;
    }
    if (glance.size() != 1) {
        logger.error("getGlanceView returned " + glance.size() + " elements, expected 1");
        return false;
    }
    return true;
}

(:test)
function appIgnoresCallbacksBeforeItHasASession(logger as Logger) as Boolean {
    var app = new PowerPressureApp();
    app.onTick();
    app.onActive(null);
    app.onInactive(null);
    app.openList();
    app.rescan();
    app.choose(0);
    app.onStop(null);
    return CycleCases.equal(logger, app.closeList(), false);
}

(:test)
function appIgnoresAnOnActiveAtLaunch(logger as Logger) as Boolean {
    var box = new Sandbox();
    var app = new PowerPressureApp();
    try {
        SessionCases.seed(1);
        var link = new FakeLink();
        app.start(link, new BmsStore(), new SessionClock(), new FakeNavigator());
        link.events().onRegistered(true);
        var ok = CycleCases.equal(logger, link.take(), "scan on");
        app.onActive(null);
        return CycleCases.equal(logger, link.take(), "") && ok;
    } finally {
        app.onStop(null);
        box.restore();
    }
}

// R33
(:test)
function appClosesTheListOnlyOverThePages(logger as Logger) as Boolean {
    var box = new Sandbox();
    var first = new PowerPressureApp();
    var later = new PowerPressureApp();
    try {
        var navigator = new FakeNavigator();
        first.start(new FakeLink(), new BmsStore(), new SessionClock(), navigator);
        var ok = CycleCases.equal(logger, first.closeList(), false);
        ok = CycleCases.equal(logger, navigator.take(), "") && ok;
        SessionCases.seed(1);
        later.start(new FakeLink(), new BmsStore(), new SessionClock(), navigator);
        later.openList();
        ok = CycleCases.equal(logger, later.closeList(), true) && ok;
        return CycleCases.equal(logger, navigator.take(), "push, pop") && ok;
    } finally {
        first.onStop(null);
        later.onStop(null);
        box.restore();
    }
}
