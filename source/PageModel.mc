import Toybox.Lang;
import Toybox.Math;

// The main page, the Details page, and the BMS list (S3).

class ScreenModel {
    var connecting as Boolean;         // R38 and D39
    var ringFill as Number;            // 0 to 100
    var ringColor as Number;
    var name as String or Null;        // R14
    var dot as Number or Null;         // R35
    var top as String or Null;
    var soc as String or Null;         // the view draws the "%"
    var socColor as Number;
    var word as String or Null;
    var wordColor as Number;
    var rest as String or Null;
    var restColor as Number;
    var triangle as Triangle;
    var alone as Boolean;              // R27 and D36
    var line2 as String or Null;
    var line2Color as Number;
    var foot as String or Null;
    var footColor as Number;
    var footBold as Boolean;
    var action as String or Null;      // the line under an ALERT foot
    var actionColor as Number;
    var page as Number;                // 0 main, 1 Details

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
    var connecting as Boolean;         // R38 and D39
    var ringFill as Number;
    var ringColor as Number;
    var dot as Number or Null;
    var top as String or Null;
    var temperatures as String or Null;  // D41
    var capacity as String or Null;
    var cycles as String or Null;
    var balancing as String or Null;
    var balancingCount as String or Null;  // R41: drawn when balancing is too wide for its column
    var charge as String or Null;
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
    var signal as String;
    var current as Boolean;

    function initialize(name as String, signal as String, current as Boolean) {
        self.name = name;
        self.signal = signal;
        self.current = current;
    }
}

class ListModel {
    var rows as Array<ListRow>;        // D35
    var empty as String or Null;
    var emptyColor as Number;
    var empty2 as String or Null;

    function initialize() {
        rows = [] as Array<ListRow>;
        emptyColor = Palette.LABEL;
    }
}

module Pages {

    // S3
    const PROTECTIONS = ["Cell overvoltage", "Cell undervoltage", "Pack overvoltage", "Pack undervoltage",
        "Charge overheat", "Charge too cold", "Discharge overheat", "Discharge too cold", "Charge overcurrent",
        "Discharge overcurrent", "Short circuit", "BMS chip error", "Outputs locked"] as Array<String>;

    // name is null with one chosen BMS (R14, R35, R38, D16, D39).
    function page(status as Status, reading as Reading or Null, live as Snapshot or Null, cycle as Array<Snapshot>,
            now as Number, name as String or Null) as ScreenModel {
        var model = new ScreenModel();
        if (reading != null && live != null) {
            // R4 and R35
            var frozen = Cycle.estimate(Cycle.append(cycle, live), live.time);
            showLive(model, reading, Cycle.stateOf(live.current, reading.soc), frozen);
            showFoot(model, status, reading);
        } else {
            // D28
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

    // R37 and R38
    function details(status as Status, reading as Reading or Null, live as Snapshot or Null,
            cycle as Array<Snapshot>, now as Number) as DetailsModel {
        var model = new DetailsModel();
        if (reading == null || live == null) {
            // D39
            model.connecting = true;
            model.dot = dot(status, true);
            return model;
        }
        // S3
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
        var balancing = Format.balancing(reading.balancing, reading.cells);
        model.balancing = balancing;
        // R41
        model.balancingCount = balancing.equals("Off") ? null : Format.balancingCount(reading.balancing, reading.cells);
        model.charge = Format.onOff(reading.chargeOn);
        model.discharge = Format.onOff(reading.dischargeOn);
        return model;
    }

    // entries are [name, rssi, current] for each BMS advertising now; waited is 10 s with none (D8, R33).
    function list(entries as Array<[String, Number, Boolean]>, waited as Boolean) as ListModel {
        var model = new ListModel();
        // D35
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
            // S1
            model.emptyColor = Palette.number(TIER_LIVE);
            model.empty2 = "Still searching";
        } else {
            model.empty = "Searching...";
        }
        return model;
    }

    // The helpers below are public only because Monkey C modules can't hold private functions.

    // R4 and D16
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

    // R17 and D36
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

    // reading is null unless the page shows it (R8, R16, R32, D28, D40).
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

    // [the protection label, the switched-off output], [the output, null], or null (R16, S3).
    function alertOf(reading as Reading) as [String, String or Null] or Null {
        var output = outputOff(reading);
        var protection = protectionOf(reading.protection);
        if (protection != null) {
            return [protection, output] as [String, String or Null];
        }
        return output == null ? null : [output, null] as [String, String or Null];
    }

    // S3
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

    // R35 and D39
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
