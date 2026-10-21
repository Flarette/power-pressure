import Toybox.Lang;

// The glance's lines for one BMS (R24, S4, D28), and the text the page shares with it. The glance builds this, so
// everything here is (:glance) and refers to no Reading, Status, or Pages.

(:glance)
enum Triangle {
    TRIANGLE_NONE,
    TRIANGLE_DOWN,
    TRIANGLE_UP
}

(:glance)
class GlanceModel {
    var title as String or Null;       // the BMS name
    var empty as String or Null;       // "No BMS yet", "No data yet"; replaces everything below
    var barFill as Number;
    var barColor as Number;
    var soc as String or Null;         // "35%"
    var socColor as Number;
    var rate as String or Null;        // "-6.0%/h"
    var triangle as Triangle;
    var triangleColor as Number;
    var line as String or Null;        // "5 h 47 min left", "Full", "Projected empty at 21:42"
    var lineColor as Number;
    var age as String or Null;         // "Updated 20 min ago", "Last seen 3 h ago"

    // An empty glance, which Glances.glance fills in.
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

    // name is null only when nothing is saved (D28).
    function glance(name as String or Null, cycle as Array<Snapshot>, now as Number, tzOffset as Number,
            is24h as Boolean) as GlanceModel {
        var model = new GlanceModel();
        model.title = name;
        var estimate = Cycle.estimate(cycle, now);
        if (estimate == null) {
            model.empty = name == null ? "No BMS yet" : "No data yet";
            return model;
        }
        var tier = Cycle.tierOf(estimate, now);
        var state = estimate.state;
        var ranOut = estimate.runOut != RUN_OUT_NONE;
        model.barFill = estimate.soc;
        model.barColor = Palette.zone(estimate.soc, tier);
        model.soc = estimate.soc + "%";
        model.socColor = Palette.number(tier);
        // R24: the estimate leaves it null for Full, Disconnected, and a run-out.
        var rate = estimate.ratePerHour;
        model.rate = rate == null ? null : Format.rate(rate);
        model.triangle = triangle(state, ranOut);
        model.triangleColor = Palette.state(state, tier);
        // The glance has no state word, so Full and Disconnected take the line, unless the run-out line does.
        if (!ranOut && alone(state)) {
            model.line = word(state);
            model.lineColor = Palette.state(state, tier);
        } else {
            model.line = line2(estimate, tzOffset, is24h);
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
        return state == STATE_FULL ? "Full" : "Disconnected";
    }

    // R27
    function alone(state as State) as Boolean {
        return state == STATE_FULL || state == STATE_DISCONNECTED;
    }

    // Down while discharging and up while charging; none on a run-out screen (P12, P13).
    function triangle(state as State, ranOut as Boolean) as Triangle {
        if (ranOut) {
            return TRIANGLE_NONE;
        }
        if (state == STATE_DISCHARGING) {
            return TRIANGLE_DOWN;
        }
        return state == STATE_CHARGING ? TRIANGLE_UP : TRIANGLE_NONE;
    }

    // D28: "Last seen" exactly when the estimate has run out.
    function top(estimate as Estimate, now as Number) as String {
        var prefix = estimate.runOut == RUN_OUT_NONE ? "Updated " : "Last seen ";
        return prefix + Format.age(now - estimate.last.time);
    }

    // The time to empty or to full, or what a run-out adds (R17); null when the estimate has neither.
    function line2(estimate as Estimate, tzOffset as Number, is24h as Boolean) as String or Null {
        var at = estimate.runOutAt;
        if (estimate.runOut == RUN_OUT_EMPTY && at != null) {
            return "Projected empty at " + Format.clock(at, tzOffset, is24h);
        }
        if (estimate.runOut == RUN_OUT_CAP) {
            return "No estimate after 12 h";
        }
        return timeLeft(estimate);
    }

    // Null for Full, Disconnected, a run-out, and a flat projection (D25).
    function timeLeft(estimate as Estimate) as String or Null {
        var seconds = estimate.timeLeft;
        if (seconds == null) {
            return null;
        }
        return estimate.state == STATE_CHARGING ? Format.fullIn(seconds) : Format.timeLeft(seconds);
    }
}
