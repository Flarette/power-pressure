import Toybox.Lang;
import Toybox.Math;

// Snapshots, the cycles they form, and the estimates projected from a cycle. Times are UTC seconds, passed in (D3).

// The values are stored in cycle-<key> (D6): keep the members in this order, and add new ones last.
(:glance, :background)
enum State {
    STATE_DISCHARGING,
    STATE_CHARGING,
    STATE_FULL,
    STATE_DISCONNECTED,
    STATE_EMPTY
}

(:glance, :background)
enum Tier {
    TIER_LIVE,
    TIER_FULL_COLOR,
    TIER_MUTED,
    TIER_GRAY
}

// One BLE session (R1), in the BMS's integer units (D2).
(:glance, :background)
class Snapshot {
    var time as Number;       // UTC s
    var remaining as Number;  // 10 mAh
    var nominal as Number;    // 10 mAh
    var soc as Number;        // %
    var current as Number;    // session mean, 10 mA
    var voltage as Number;    // 10 mV
    var state as State;

    function initialize(time as Number, remaining as Number, nominal as Number, soc as Number, current as Number,
            voltage as Number, state as State) {
        self.time = time;
        self.remaining = remaining;
        self.nominal = nominal;
        self.soc = soc;
        self.current = current;
        self.voltage = voltage;
        self.state = state;
    }

    // The fields in declaration order, as cycle-<key> stores them.
    function toArray() as Array<Number> {
        return [time, remaining, nominal, soc, current, voltage, state as Number] as Array<Number>;
    }

    // Null for anything but an array of 7 Numbers with a positive nominal capacity and a State last (D6, D25).
    static function fromArray(value as Object or Null) as Snapshot or Null {
        if (!(value instanceof Array) || value.size() != 7) {
            return null;
        }
        for (var i = 0; i < 7; i++) {
            if (!(value[i] instanceof Number)) {
                return null;
            }
        }
        var fields = value as Array<Number>;
        if (fields[2] <= 0 || fields[6] < STATE_DISCHARGING || fields[6] > STATE_EMPTY) {
            return null;
        }
        return new Snapshot(fields[0], fields[1], fields[2], fields[3], fields[4], fields[5], fields[6] as State);
    }
}

// What a cycle projects at one time.
(:glance, :background)
class Estimate {
    var soc as Number;                 // displayed (R25)
    var state as State;
    var watts as Number or Null;
    var timeLeft as Number or Null;    // s to empty or full
    var ratePerHour as Float or Null;  // % of nominal per hour, signed (R24)
    var stopped as Boolean;            // R17 and D32
    var last as Snapshot;

    function initialize(soc as Number, state as State, watts as Number or Null, timeLeft as Number or Null,
            ratePerHour as Float or Null, stopped as Boolean, last as Snapshot) {
        self.soc = soc;
        self.state = state;
        self.watts = watts;
        self.timeLeft = timeLeft;
        self.ratePerHour = ratePerHour;
        self.stopped = stopped;
        self.last = last;
    }
}

(:glance, :background)
module Cycle {

    // R3: ±0.5 A, in 10 mA.
    const DEAD_BAND = 50;
    // R18 and R25
    const FULL_SOC = 99;
    // R9, R17, and D32
    const CAP = 12 * 3600;
    // R9
    const FRESH = 3600;
    // D12
    const MIN_SPAN = 600;
    // D14
    const MAX_SNAPSHOTS = 32;

    function stateOf(meanCurrent as Number, soc as Number) as State {
        if (meanCurrent > DEAD_BAND) {
            return soc >= FULL_SOC ? STATE_FULL : STATE_CHARGING;
        }
        // R34
        if (soc <= 0) {
            return STATE_EMPTY;
        }
        if (meanCurrent < -DEAD_BAND) {
            return STATE_DISCHARGING;
        }
        return soc >= FULL_SOC ? STATE_FULL : STATE_DISCONNECTED;
    }

    // A new array: D7 appends to the same cycle again every 60 s, so the input never changes (D24).
    function append(cycle as Array<Snapshot>, snapshot as Snapshot) as Array<Snapshot> {
        if (startsCycle(cycle, snapshot)) {
            return [snapshot] as Array<Snapshot>;
        }
        var kept = cycle.slice(0, null);
        if (kept.size() >= MAX_SNAPSHOTS) {
            // D14
            kept = ([cycle[0]] as Array<Snapshot>).addAll(cycle.slice(cycle.size() - MAX_SNAPSHOTS + 2, null));
        }
        kept.add(snapshot);
        return kept;
    }

    // 10 mA, negative while discharging (D12, D22). The cycle is not empty.
    function rate(cycle as Array<Snapshot>) as Float {
        var first = cycle[0];
        var last = cycle[cycle.size() - 1];
        var span = last.time - first.time;
        if (span >= MIN_SPAN) {
            var slope = (last.remaining - first.remaining) * 3600.0 / span;
            // D22
            var fallsBack = slope.abs() < DEAD_BAND || (last.state == STATE_DISCHARGING && slope > 0)
                || (last.state == STATE_CHARGING && slope < 0);
            if (!fallsBack) {
                return slope;
            }
        }
        // D25
        return last.current.toFloat();
    }

    // Null for an empty cycle or a nominal capacity of 0 or less (R17, D25, D32).
    function estimate(cycle as Array<Snapshot>, now as Number) as Estimate or Null {
        if (cycle.size() == 0) {
            return null;
        }
        var last = cycle[cycle.size() - 1];
        if (last.nominal <= 0) {
            return null;
        }
        var elapsed = now - last.time;
        var stopped = elapsed >= CAP;
        if (stopped) {
            elapsed = CAP;
        }
        var state = last.state;
        // D25
        var flow = rate(cycle);
        if ((state == STATE_DISCHARGING && flow < 0) || (state == STATE_CHARGING && flow > 0)) {
            var target = state == STATE_DISCHARGING ? 0 : last.nominal;
            var toEnd = Math.round((target - last.remaining) * 3600.0 / flow).toNumber();
            // R21 and R34
            if (elapsed >= toEnd) {
                return state == STATE_DISCHARGING
                    ? new Estimate(0, STATE_EMPTY, null, null, null, stopped, last)
                    : new Estimate(100, STATE_FULL, null, null, null, stopped, last);
            }
            var soc = shown(last.soc + flow * elapsed / 36.0 / last.nominal);
            if (stopped) {
                return new Estimate(soc, state, null, null, null, true, last);
            }
            var watts = Math.round(flow.abs() * last.voltage / 10000.0).toNumber();
            return new Estimate(soc, state, watts, toEnd - elapsed, flow * 100 / last.nominal, false, last);
        }
        return new Estimate(shown(last.soc), state, null, null, null, stopped, last);
    }

    // D23
    function tierOf(estimate as Estimate, now as Number) as Tier {
        if (estimate.stopped) {
            return TIER_GRAY;
        }
        return now - estimate.last.time < FRESH ? TIER_FULL_COLOR : TIER_MUTED;
    }

    // The helpers below are public only because Monkey C modules can't hold private functions.

    function startsCycle(cycle as Array<Snapshot>, snapshot as Snapshot) as Boolean {
        if (cycle.size() == 0) {
            return true;
        }
        var last = cycle[cycle.size() - 1];
        if (snapshot.time - last.time > CAP || snapshot.state != last.state) {
            return true;
        }
        // D13
        var rise = (snapshot.remaining - last.remaining) * 100;
        return (snapshot.state == STATE_DISCHARGING && rise > snapshot.nominal)
            || (snapshot.state == STATE_CHARGING && -rise > snapshot.nominal);
    }

    // The displayed SoC (R25).
    function shown(soc as Numeric) as Number {
        var rounded = Math.round(soc).toNumber();
        if (rounded >= FULL_SOC) {
            return 100;
        }
        return rounded < 0 ? 0 : rounded;
    }
}
