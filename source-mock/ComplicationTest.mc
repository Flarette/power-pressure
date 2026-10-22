import Toybox.Lang;
import Toybox.Test;

// D33: the complication's value for S4's glance states, for the BMS named JBD-SP16S020-L8S on S2's battery
// (CycleCases). It is the glance's SoC text, except that a stopped estimate publishes none.

(:test)
function s4G1PublishesTheGlanceSoc(logger as Logger) as Boolean {
    return CycleCases.equal(logger,
        Complication.value(ModelCases.NAME, CycleCases.cycleAfter(1), CycleCases.at(0, 9, 22)), "35%");
}

// R25: a projected Full reads 100%.
(:test)
function s4G4PublishesAProjectedFullAs100(logger as Logger) as Boolean {
    return CycleCases.equal(logger,
        Complication.value(ModelCases.NAME, CycleCases.cycleAfter(5), CycleCases.at(1, 20, 0)), "100%");
}

// R34: a projected Empty reads 0%.
(:test)
function s4G5PublishesAProjectedEmptyAs0(logger as Logger) as Boolean {
    return CycleCases.equal(logger,
        Complication.value(ModelCases.NAME, [CycleCases.l()] as Array<Snapshot>, CycleCases.at(0, 23, 0)), "0%");
}

// R40 and D32: exactly 12 h after E the estimate has stopped, so the glance's gray 100% isn't published.
(:test)
function s4G6PublishesNothingOnceTheEstimateStops(logger as Logger) as Boolean {
    return CycleCases.equal(logger,
        Complication.value(ModelCases.NAME, CycleCases.cycleAfter(5), CycleCases.at(2, 0, 0)), null);
}

// Null with nothing chosen, as the glance's empty cycle gives, and even with a cycle.
(:test)
function s4G7PublishesNothingWithNothingChosen(logger as Logger) as Boolean {
    var ok = CycleCases.equal(logger, Complication.value(null, [] as Array<Snapshot>, CycleCases.MON), null);
    return CycleCases.equal(logger, Complication.value(null, CycleCases.cycleAfter(1), CycleCases.at(0, 9, 22)), null)
        && ok;
}

(:test)
function s4G8PublishesNothingForAChosenBmsWithNoSnapshot(logger as Logger) as Boolean {
    return CycleCases.equal(logger, Complication.value(ModelCases.NAME, [] as Array<Snapshot>, CycleCases.MON), null);
}

// The app with its one call to Complications recorded rather than made.
(:test)
class RecordingApp extends PowerPressureApp {
    var values as Array<String or Null> = [] as Array<String or Null>;

    function initialize() {
        PowerPressureApp.initialize();
    }

    protected function send(value as String or Null) as Void {
        values.add(value);
    }
}

// R40 on the app, over FakeLink with BMS 1 current: JbdFrames.REPLY's SoC is 72%.
(:test)
module PublishCases {
    // What follows the reply: a tick, or one of the three calls that end the session, with no tick before it.
    const TICK = 0;
    const INACTIVE = 1;
    const STOP = 2;
    const LIST = 3;

    // The values the app published once a reply arrived and then next happened, joined by ", ". After TICK, two ticks
    // and then leaving the screen, the values at each, as "<after the ticks> | <after leaving>".
    function after(next as Number) as String {
        var box = new Sandbox();
        var app = new RecordingApp();
        try {
            SessionCases.seed(1);
            var link = new FakeLink();
            app.start(link, new BmsStore(), new SessionClock(), new FakeNavigator());
            link.events().onRegistered(true);
            link.events().onFound("JBD-1", -60, "h1");
            link.events().onConnected();
            link.events().onReady();
            // In notifications of at most 20 bytes, as the watch delivers it (probe Q6).
            var frame = JbdFrames.REPLY;
            for (var at = 0; at < frame.size(); at += 20) {
                link.events().onChunk(frame.slice(at, at + 20 < frame.size() ? at + 20 : null));
            }
            if (next == TICK) {
                app.onTick();
                app.onTick();
                var ticked = joined(app);
                app.onInactive(null);
                return ticked + " | " + joined(app);
            } else if (next == INACTIVE) {
                app.onInactive(null);
            } else if (next == STOP) {
                app.onStop(null);
            } else {
                app.openList();
            }
            return joined(app);
        } finally {
            app.onStop(null);
            box.restore();
        }
    }

    function joined(app as RecordingApp) as String {
        var text = "";
        for (var i = 0; i < app.values.size(); i++) {
            text += (i > 0 ? ", " : "") + app.values[i];
        }
        return text;
    }
}

// A reading is published at the next tick, and only once, however many ticks and session ends follow.
(:test)
function appPublishesAReadingOnceFromTheTick(logger as Logger) as Boolean {
    return CycleCases.equal(logger, PublishCases.after(PublishCases.TICK), "72% | 72%");
}

// A reply between ticks makes its BMS current, so leaving the screen publishes it before the session drops it.
(:test)
function appPublishesAnUnpublishedReadingWhenLeavingTheScreen(logger as Logger) as Boolean {
    return CycleCases.equal(logger, PublishCases.after(PublishCases.INACTIVE), "72%");
}

(:test)
function appPublishesAnUnpublishedReadingWhenClosing(logger as Logger) as Boolean {
    return CycleCases.equal(logger, PublishCases.after(PublishCases.STOP), "72%");
}

(:test)
function appPublishesAnUnpublishedReadingWhenOpeningTheList(logger as Logger) as Boolean {
    return CycleCases.equal(logger, PublishCases.after(PublishCases.LIST), "72%");
}
