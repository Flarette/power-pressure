import Toybox.Lang;
import Toybox.Math;

// The main page, the Details page, and the BMS list (S3). App only, so the glance never reaches Reading or Status.

class ScreenModel {
    var connecting as Boolean;         // R38: only "Connecting..." and the page dots; D39 adds the dot and R32's lines
    var ringFill as Number;            // 0 to 100; 0 draws the track only
    var ringColor as Number;
    var name as String or Null;        // only with 2 or more chosen BMSes
    var dot as Number or Null;         // the dot's color (R35)
    var top as String or Null;         // "Live", "Updated 20 min ago", "Last seen 12 h ago"
    var soc as String or Null;         // "37"; the view draws the "%"
    var socColor as Number;
    var word as String or Null;        // "Discharging", "Charging", "Full", "Empty", "Disconnected"
    var wordColor as Number;
    var rest as String or Null;        // "197 W"
    var restColor as Number;
    var triangle as Triangle;
    var alone as Boolean;              // R27 and D36
    var line2 as String or Null;       // "6 h 7 min left", "Full in 2 h 30 min"
    var line2Color as Number;
    var foot as String or Null;        // "26.08 V · 7.54 A", "Cell undervoltage", "Bluetooth not responding"
    var footColor as Number;
    var footBold as Boolean;
    var action as String or Null;      // the line under an ALERT foot: "Discharge off", "Restart the watch"
    var actionColor as Number;
    var page as Number;                // 0 main, 1 Details; there are always 2 page dots

    // An empty page, which Pages.page fills in.
    function initialize() {
        connecting = false;
        ringFill = 0;
        ringColor = Palette.TRACK;
        socColor = Palette.LABEL;
        wordColor = Palette.LABEL;
        restColor = Palette.LABEL;
        triangle = TRIANGLE_NONE;
        alone = false;
        line2Color = Palette.LABEL;
        footColor = Palette.LABEL;
        footBold = false;
        actionColor = Palette.LABEL;
        page = 0;
    }
}

class DetailsModel {
    var connecting as Boolean;         // R38: only "Connecting..." and the page dots; D39 adds the dot
    var ringFill as Number;
    var ringColor as Number;
    var dot as Number or Null;
    var top as String or Null;
    var temperatures as String or Null;  // null with no sensors (D41)
    var capacity as String or Null;
    var cycles as String or Null;
    var balancing as String or Null;
    var charge as String or Null;      // "On", "Off"
    var discharge as String or Null;
    var valueColor as Number;

    function initialize() {
        connecting = false;
        ringFill = 0;
        ringColor = Palette.TRACK;
        valueColor = Palette.LABEL;
    }
}

class ListRow {
    var name as String;
    var signal as String;              // "-58 dBm", or "-58 dBm · current"
    var current as Boolean;            // drawn with the ROW_CURRENT outline

    function initialize(name as String, signal as String, current as Boolean) {
        self.name = name;
        self.signal = signal;
        self.current = current;
    }
}

class ListModel {
    var rows as Array<ListRow>;        // strongest first (D35)
    var empty as String or Null;       // "Searching...", "No BMS found"
    var emptyColor as Number;
    var empty2 as String or Null;      // "Still searching"

    function initialize() {
        rows = [] as Array<ListRow>;
        emptyColor = Palette.LABEL;
    }
}

module Pages {

    // S3, by the lowest set bit of Reading.protection.
    const PROTECTIONS = ["Cell overvoltage", "Cell undervoltage", "Pack overvoltage", "Pack undervoltage",
        "Charge overheat", "Charge too cold", "Discharge overheat", "Discharge too cold", "Charge overcurrent",
        "Discharge overcurrent", "Short circuit", "BMS chip error", "Outputs locked"] as Array<String>;

    // name is null with one chosen BMS (R14). The data picks what the page shows: this session's reading, which
    // needs the session's snapshot for its state (D16), else the cycle's estimate, else Connecting... (R38). The
    // status picks the dot and STUCK's lines (R35, D39).
    function page(status as Status, reading as Reading or Null, live as Snapshot or Null, cycle as Array<Snapshot>,
            now as Number, name as String or Null) as ScreenModel {
        var model = new ScreenModel();
        if (reading != null && live != null) {
            // R4 and R35: the time left from the cycle with the session's snapshot, at the snapshot's time, so it
            // freezes on the latest reading with the other values.
            var frozen = Cycle.estimate(Cycle.append(cycle, live), live.time);
            showLive(model, reading, Cycle.stateOf(live.current, reading.soc), frozen);
            showFoot(model, status, reading);
        } else {
            // D28: the session's snapshot so far joins the cycle, whatever the status.
            var estimate = Cycle.estimate(live == null ? cycle : Cycle.append(cycle, live), now);
            if (estimate != null) {
                showEstimate(model, estimate, now);
            } else {
                model.connecting = true;
            }
            showFoot(model, status, null);
        }
        model.name = model.connecting ? null : name;
        model.dot = dot(status, model.connecting);
        return model;
    }

    // R37 and R38: this session's latest reading, shown when the main page shows it.
    function details(status as Status, reading as Reading or Null, live as Snapshot or Null,
            cycle as Array<Snapshot>, now as Number) as DetailsModel {
        var model = new DetailsModel();
        if (reading == null || live == null) {
            // D39: the dot, and no bottom lines, as this page has none.
            model.connecting = true;
            model.dot = dot(status, true);
            return model;
        }
        // S3: the dot, the top line, and the ring as on the main page, and the values in its SoC's color.
        var main = page(status, reading, live, cycle, now, null);
        model.dot = main.dot;
        model.top = main.top;
        model.ringFill = main.ringFill;
        model.ringColor = main.ringColor;
        model.valueColor = main.socColor;
        var temperatures = reading.temperatures;
        model.temperatures = temperatures.size() == 0 ? null : Format.temperatures(temperatures);
        model.capacity = Format.capacity(reading.remaining, reading.nominal);
        model.cycles = reading.cycles.toString();
        model.balancing = Format.balancing(reading.balancing, reading.cells);
        model.charge = Format.onOff(reading.chargeOn);
        model.discharge = Format.onOff(reading.dischargeOn);
        return model;
    }

    // entries are [name, rssi, current] for each BMS advertising now; waited is 10 s with none (D8, R33).
    function list(entries as Array<[String, Number, Boolean]>, waited as Boolean) as ListModel {
        var model = new ListModel();
        // D35: strongest first. Each entry goes after every one at least as strong, so equal signals keep their order.
        var sorted = [] as Array<[String, Number, Boolean]>;
        for (var i = 0; i < entries.size(); i++) {
            var at = sorted.size();
            while (at > 0 && sorted[at - 1][1] < entries[i][1]) {
                at--;
            }
            sorted = sorted.slice(0, at).add(entries[i]).addAll(sorted.slice(at, null));
        }
        for (var i = 0; i < sorted.size(); i++) {
            var entry = sorted[i];
            model.rows.add(new ListRow(entry[0], Format.signal(entry[1]) + (entry[2] ? " · current" : ""), entry[2]));
        }
        if (sorted.size() > 0) {
            return model;
        }
        if (waited) {
            model.empty = "No BMS found";
            // S1: white, as the full-color numbers are.
            model.emptyColor = Palette.number(TIER_LIVE);
            model.empty2 = "Still searching";
        } else {
            model.empty = "Searching...";
        }
        return model;
    }

    // The helpers below are public only because Monkey C modules can't hold private functions.

    // R4 and D16: the SoC and watts from the reading, the state from the session's mean current and the latest
    // SoC, and the time left from the cycle with the session's snapshot.
    function showLive(model as ScreenModel, reading as Reading, state as State, estimate as Estimate or Null)
            as Void {
        model.top = "Live";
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
    }

    // R17 and D36: a stopped estimate has no watts or time left, so its word stands alone, with no triangle.
    function showEstimate(model as ScreenModel, estimate as Estimate, now as Number) as Void {
        var tier = Cycle.tierOf(estimate, now);
        model.top = Glances.top(estimate, now);
        showSoc(model, estimate.soc, tier);
        showWord(model, estimate.state, estimate.stopped, tier);
        var watts = estimate.watts;
        model.rest = watts == null ? null : Format.watts(watts);
        model.restColor = Palette.number(tier);
        model.line2 = Glances.timeLeft(estimate);
        model.line2Color = Palette.number(tier);
    }

    function showSoc(model as ScreenModel, soc as Number, tier as Tier) as Void {
        model.soc = soc.toString();
        model.socColor = Palette.number(tier);
        model.ringFill = soc;
        model.ringColor = Palette.zone(soc, tier);
    }

    function showWord(model as ScreenModel, state as State, stopped as Boolean, tier as Tier) as Void {
        model.word = Glances.word(state);
        model.wordColor = Palette.state(state, tier);
        model.triangle = Glances.triangle(state, stopped);
        model.alone = Glances.alone(state, stopped);
    }

    // reading is null unless the page shows it. R8, R16, R32, D28, and D40: while the reading shows, an alert, else
    // STUCK's lines, else the volts and amps; with no reading, STUCK's lines or nothing. ALERT feet are bold.
    function showFoot(model as ScreenModel, status as Status, reading as Reading or Null) as Void {
        var alert = reading == null ? null : alertOf(reading);
        if (alert == null && status == STATUS_STUCK) {
            alert = ["Bluetooth not responding", "Restart the watch"] as [String, String or Null];
        }
        if (alert != null) {
            model.foot = alert[0];
            model.footColor = Palette.ALERT;
            model.footBold = true;
            model.action = alert[1];
        } else if (reading != null) {
            model.foot = Format.voltsAmps(reading.voltage, reading.current);
        }
    }

    // R16 and S3: [the protection label, the switched-off output], or [the output, null] with no protection bit, or
    // null with neither.
    function alertOf(reading as Reading) as [String, String or Null] or Null {
        var output = outputOff(reading);
        var protection = protectionOf(reading.protection);
        if (protection != null) {
            return [protection, output] as [String, String or Null];
        }
        return output == null ? null : [output, null] as [String, String or Null];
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

    // R35 and D39: STUCK is red, as LOST is, and a page with no data shows no dot while TRYING.
    function dot(status as Status, connecting as Boolean) as Number or Null {
        if (status == STATUS_LIVE) {
            return Palette.DOT_LIVE;
        }
        if (status == STATUS_TRYING) {
            return connecting ? null : Palette.DOT_TRYING;
        }
        return Palette.DOT_LOST;
    }
}
