import Toybox.Lang;
import Toybox.Math;

// The page for one BMS (S3, D28). App only, so the glance never reaches Reading or Status.

class ScreenModel {
    var ringFill as Number;            // 0 to 100; 0 draws the track only
    var ringColor as Number;
    var name as String or Null;        // only with 2 or more saved BMSes
    var top as String or Null;         // "Live", "Updated 20 min ago", "Last seen 3 h ago"
    var liveDot as Boolean;
    var soc as String or Null;         // "37"; the view draws the "%"
    var socColor as Number;
    var center as String or Null;      // "No BMS yet", "No BMS found", "No data yet"; replaces soc and lines
    var word as String or Null;        // "Discharging", "Charging", "Full", "Disconnected"
    var wordColor as Number;
    var rest as String or Null;        // "197 W", or "20:00" on a run-out screen
    var join as String;                // " · ", or " at " on a run-out screen
    var restColor as Number;
    var triangle as Triangle;
    var alone as Boolean;              // R27
    var line2 as String or Null;       // "6 h 7 min left", "Projected empty at 21:42"
    var line2Color as Number;
    var foot as String or Null;        // "26.08 V · 7.54 A", "BMS not found", "Cell undervoltage"
    var footColor as Number;
    var footBold as Boolean;
    var action as String or Null;      // "Tap to reconnect", "Press START to scan", "Discharge off"
    var actionColor as Number;
    var pages as Number;               // dots drawn only when 2 or more
    var page as Number;

    // An empty page, which Pages.page fills in.
    function initialize() {
        ringFill = 0;
        ringColor = Palette.TRACK;
        liveDot = false;
        socColor = Palette.LABEL;
        wordColor = Palette.LABEL;
        join = " · ";
        restColor = Palette.LABEL;
        triangle = TRIANGLE_NONE;
        alone = false;
        line2Color = Palette.LABEL;
        footColor = Palette.LABEL;
        footBold = false;
        actionColor = Palette.ACTION;
        pages = 1;
        page = 0;
    }
}

module Pages {

    // S3, by the lowest set bit of Reading.protection.
    const PROTECTIONS = ["Cell overvoltage", "Cell undervoltage", "Pack overvoltage", "Pack undervoltage",
        "Charge overheat", "Charge too cold", "Discharge overheat", "Discharge too cold", "Charge overcurrent",
        "Discharge overcurrent", "Short circuit", "BMS chip error", "Outputs locked"] as Array<String>;

    // pages is 0 when nothing is saved (D28). The status picks the foot and the action; the data picks the rest,
    // live only with both a reading and the session's snapshot.
    function page(status as Status, reading as Reading or Null, live as Snapshot or Null, cycle as Array<Snapshot>,
            now as Number, tzOffset as Number, is24h as Boolean, name as String or Null, pages as Number,
            page as Number) as ScreenModel {
        var model = new ScreenModel();
        model.name = pages >= 2 ? name : null;
        model.pages = pages;
        model.page = page;
        // R4 and D28: the session's snapshot so far joins the cycle, live or not.
        var estimate = Cycle.estimate(live == null ? cycle : Cycle.append(cycle, live), now);
        if (status == STATUS_LIVE && reading != null && live != null) {
            showLive(model, reading, Cycle.stateOf(live.current, reading.soc), estimate);
            return model;
        }
        if (estimate != null) {
            showEstimate(model, estimate, now, tzOffset, is24h);
        } else if (pages == 0) {
            model.center = status == STATUS_NONE_FOUND ? "No BMS found" : "No BMS yet";
        } else {
            model.center = "No data yet";
        }
        showStatus(model, status);
        return model;
    }

    // The helpers below are public only because Monkey C modules can't hold private functions.

    // R4 and D16: the SoC and watts from the reading, the state from the session's mean current and the latest
    // SoC, and the time left from the cycle with the session's snapshot.
    function showLive(model as ScreenModel, reading as Reading, state as State, estimate as Estimate or Null)
            as Void {
        model.top = "Live";
        model.liveDot = true;
        showSoc(model, Cycle.shown(reading.soc), TIER_LIVE);
        showWord(model, state, false, TIER_LIVE);
        if (!model.alone) {
            // W from 10 mA and 10 mV; both are 16-bit, so their product fits in a Number.
            model.rest = Format.watts(Math.round(reading.current.abs() * reading.voltage / 10000.0).toNumber());
            if (estimate != null && estimate.state == state) {
                model.line2 = Glances.timeLeft(estimate);
            }
        }
        model.restColor = Palette.number(TIER_LIVE);
        model.line2Color = Palette.number(TIER_LIVE);
        showAlerts(model, reading);
    }

    // R17: a run-out names the snapshot's time after the word and what it ran out with on line 2, all in gray.
    function showEstimate(model as ScreenModel, estimate as Estimate, now as Number, tzOffset as Number,
            is24h as Boolean) as Void {
        var tier = Cycle.tierOf(estimate, now);
        var ranOut = estimate.runOut != RUN_OUT_NONE;
        model.top = Glances.top(estimate, now);
        showSoc(model, estimate.soc, tier);
        showWord(model, estimate.state, ranOut, tier);
        if (ranOut && !model.alone) {
            model.join = " at ";
            model.rest = Format.clock(estimate.last.time, tzOffset, is24h);
        } else {
            var watts = estimate.watts;
            model.rest = watts == null ? null : Format.watts(watts);
        }
        model.restColor = Palette.number(tier);
        model.line2 = Glances.line2(estimate, tzOffset, is24h);
        model.line2Color = Palette.number(tier);
    }

    function showSoc(model as ScreenModel, soc as Number, tier as Tier) as Void {
        model.soc = soc.toString();
        model.socColor = Palette.number(tier);
        model.ringFill = soc;
        model.ringColor = Palette.zone(soc, tier);
    }

    function showWord(model as ScreenModel, state as State, ranOut as Boolean, tier as Tier) as Void {
        model.word = Glances.word(state);
        model.wordColor = Palette.state(state, tier);
        model.triangle = Glances.triangle(state, ranOut);
        model.alone = Glances.alone(state);
    }

    // R16 and D28: a protection label, or else a switched-off output, replaces the volts and amps in bold ALERT.
    function showAlerts(model as ScreenModel, reading as Reading) as Void {
        var output = outputOff(reading);
        var protection = protectionOf(reading.protection);
        if (protection != null) {
            model.foot = protection;
            model.action = output;
            model.actionColor = Palette.LABEL;
        } else if (output != null) {
            model.foot = output;
        } else {
            model.foot = Format.voltsAmps(reading.voltage, reading.current);
            return;
        }
        model.footColor = Palette.ALERT;
        model.footBold = true;
    }

    // S3: the switched-off output, or null when both are on.
    function outputOff(reading as Reading) as String or Null {
        if (!reading.chargeOn && !reading.dischargeOn) {
            return "Outputs off";
        }
        if (!reading.dischargeOn) {
            return "Discharge off";
        }
        return reading.chargeOn ? null : "Charge off";
    }

    // The label of the lowest set bit from 0 to 12, or null when none is set.
    function protectionOf(bits as Number) as String or Null {
        for (var bit = 0; bit < PROTECTIONS.size(); bit++) {
            if ((bits & (1 << bit)) != 0) {
                return PROTECTIONS[bit];
            }
        }
        return null;
    }

    // The foot and action outside a live session (S3, D1).
    function showStatus(model as ScreenModel, status as Status) as Void {
        if (status == STATUS_SCANNING) {
            model.foot = "Scanning...";
        } else if (status == STATUS_NONE_FOUND) {
            model.action = "Press START to scan";
        } else if (status == STATUS_CONNECTING) {
            model.foot = "Connecting...";
        } else if (status == STATUS_NOT_FOUND) {
            model.foot = "BMS not found";
            model.action = "Tap to reconnect";
        } else if (status == STATUS_LOST) {
            model.foot = "Connection lost";
            model.action = "Tap to reconnect";
        }
    }
}
