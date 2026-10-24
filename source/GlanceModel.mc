import Toybox.Lang;

// The glance's lines for one BMS (R24, S4, D28), and the text the page shares with it.

(:glance)
enum Triangle {
    TRIANGLE_NONE,
    TRIANGLE_DOWN,
    TRIANGLE_UP
}

(:glance)
class GlanceModel {
    var title as String or Null;
    var empty as String or Null;
    var barFill as Number;
    var barColor as Number;
    var soc as String or Null;
    var socColor as Number;
    var rate as String or Null;
    var triangle as Triangle;
    var triangleColor as Number;
    var line as String or Null;
    var lineColor as Number;
    var age as String or Null;

    function initialize() {
        barFill = 0;
        barColor = Palette.TRACK;
        socColor = Palette.LABEL;
        triangle = TRIANGLE_NONE;
        triangleColor = Palette.LABEL;
        lineColor = Palette.LABEL;
    }
}

(:glance)
module Glances {

    // name is null only when nothing is chosen (D28).
    function glance(name as String or Null, cycle as Array<Snapshot>, now as Number) as GlanceModel {
        var model = new GlanceModel();
        model.title = name;
        var estimate = Cycle.estimate(cycle, now);
        if (estimate == null) {
            model.empty = name == null ? "No BMS yet" : "No data yet";
            return model;
        }
        var tier = Cycle.tierOf(estimate, now);
        var state = estimate.state;
        model.barFill = estimate.soc;
        model.barColor = Palette.zone(estimate.soc, tier);
        model.soc = Format.percent(estimate.soc);
        model.socColor = Palette.number(tier);
        // R24
        var rate = estimate.ratePerHour;
        model.rate = rate == null ? null : Format.rate(rate);
        model.triangle = triangle(state, estimate.stopped);
        model.triangleColor = Palette.state(state, tier);
        if (alone(state, estimate.stopped)) {
            model.line = word(state);
            model.lineColor = Palette.state(state, tier);
        } else {
            model.line = timeLeft(estimate);
            model.lineColor = Palette.number(tier);
        }
        model.age = top(estimate, now);
        return model;
    }

    // The helpers below are shared with Pages, and public only because Monkey C modules can't hold private
    // functions.

    function word(state as State) as String {
        if (state == STATE_DISCHARGING) {
            return "Discharging";
        }
        if (state == STATE_CHARGING) {
            return "Charging";
        }
        if (state == STATE_FULL) {
            return "Full";
        }
        return state == STATE_EMPTY ? "Empty" : "Disconnected";
    }

    // R27 and D36
    function alone(state as State, stopped as Boolean) as Boolean {
        return stopped || state == STATE_FULL || state == STATE_EMPTY || state == STATE_DISCONNECTED;
    }

    // R17
    function triangle(state as State, stopped as Boolean) as Triangle {
        if (stopped) {
            return TRIANGLE_NONE;
        }
        if (state == STATE_DISCHARGING) {
            return TRIANGLE_DOWN;
        }
        return state == STATE_CHARGING ? TRIANGLE_UP : TRIANGLE_NONE;
    }

    // D28
    function top(estimate as Estimate, now as Number) as String {
        var prefix = estimate.stopped ? "Last seen " : "Updated ";
        return prefix + Format.age(now - estimate.last.time);
    }

    // D25
    function timeLeft(estimate as Estimate) as String or Null {
        var seconds = estimate.timeLeft;
        if (seconds == null) {
            return null;
        }
        return estimate.state == STATE_CHARGING ? Format.fullIn(seconds) : Format.timeLeft(seconds);
    }
}
