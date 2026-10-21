import Toybox.Lang;
import Toybox.Math;

// Snapshots, the cycles they form, and the estimates projected from a cycle. The glance reads all of it,
// so everything here is (:glance). Times are UTC seconds, passed in (D3).

// The values are stored in cycle-<key> (D6): keep the members in this order.
(:glance)
enum State {
    STATE_DISCHARGING,
    STATE_CHARGING,
    STATE_FULL,
    STATE_DISCONNECTED
}

(:glance)
enum Tier {
    TIER_LIVE,
    TIER_FULL_COLOR,
    TIER_MUTED,
    TIER_GRAY
}

(:glance)
enum RunOut {
    RUN_OUT_NONE,
    RUN_OUT_EMPTY,
    RUN_OUT_CAP
}

// One BLE session (R1), in the BMS's integer units (D2).
(:glance)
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
        // The estimate divides by the nominal capacity; State members run from their first value to their last.
        if (fields[2] <= 0 || fields[6] < STATE_DISCHARGING || fields[6] > STATE_DISCONNECTED) {
            return null;
        }
        return new Snapshot(fields[0], fields[1], fields[2], fields[3], fields[4], fields[5], fields[6] as State);
    }
}

// What a cycle projects at one time.
(:glance)
class Estimate {
    var soc as Number;                 // displayed: 99 or more reads 100
    var state as State;
    var watts as Number or Null;       // null for Full, Disconnected, and run-out
    var timeLeft as Number or Null;    // s to empty or full; null for Full, Disconnected, run-out
    var ratePerHour as Float or Null;  // % of nominal per hour, signed; null when hidden (R24)
    var runOut as RunOut;
    var runOutAt as Number or Null;    // UTC s of the projected empty time; RUN_OUT_EMPTY only
    var last as Snapshot;

    function initialize(soc as Number, state as State, watts as Number or Null, timeLeft as Number or Null,
            ratePerHour as Float or Null, runOut as RunOut, runOutAt as Number or Null, last as Snapshot) {
        self.soc = soc;
        self.state = state;
        self.watts = watts;
        self.timeLeft = timeLeft;
        self.ratePerHour = ratePerHour;
        self.runOut = runOut;
        self.runOutAt = runOutAt;
        self.last = last;
    }
}

(:glance)
module Cycle {

    // R3: ±0.5 A, in 10 mA.
    const DEAD_BAND = 50;
    // R18: the SoC from which a battery that isn't discharging is Full; R25: the displayed SoC that reads 100.
    const FULL_SOC = 99;
    // R9 and R17: a longer gap starts a new cycle, and a projection runs out this long after its snapshot.
    const CAP = 12 * 3600;
    // R9: colors are full this long after the snapshot.
    const FRESH = 3600;
    // D12: a shorter cycle projects at the last snapshot's mean current.
    const MIN_SPAN = 600;
    // D14
    const MAX_SNAPSHOTS = 32;

    function stateOf(meanCurrent as Number, soc as Number) as State {
        if (meanCurrent < -DEAD_BAND) {
            return STATE_DISCHARGING;
        }
        if (soc >= FULL_SOC) {
            return STATE_FULL;
        }
        return meanCurrent > DEAD_BAND ? STATE_CHARGING : STATE_DISCONNECTED;
    }

    // A new array: D7 appends to the same cycle again every 60 s, so the input never changes (D24).
    function append(cycle as Array<Snapshot>, snapshot as Snapshot) as Array<Snapshot> {
        if (startsCycle(cycle, snapshot)) {
            return [snapshot] as Array<Snapshot>;
        }
        var kept = cycle.slice(0, null);
        if (kept.size() >= MAX_SNAPSHOTS) {
            // The oldest stays, as the rate's span starts there.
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
            // A slope inside the dead band, or one against the state, falls back.
            var fallsBack = slope.abs() < DEAD_BAND || (last.state == STATE_DISCHARGING && slope > 0)
                || (last.state == STATE_CHARGING && slope < 0);
            if (!fallsBack) {
                return slope;
            }
        }
        // stateOf keeps this below -50 while discharging and above +50 while charging, but a stored snapshot
        // can disagree (D25).
        return last.current.toFloat();
    }

    // Null for an empty cycle or a nominal capacity of 0 or less, as the projection divides by it (D25).
    // A projection that reaches empty within the cap runs out there for good; otherwise it runs out past the
    // cap (R17).
    function estimate(cycle as Array<Snapshot>, now as Number) as Estimate or Null {
        if (cycle.size() == 0) {
            return null;
        }
        var last = cycle[cycle.size() - 1];
        if (last.nominal <= 0) {
            return null;
        }
        var elapsed = now - last.time;
        var state = last.state;
        // Full and Disconnected project flat, and so does a rate of 0 or one against the state, which only a
        // stored snapshot whose state disagrees with its current leaves (D25).
        var flow = rate(cycle);
        if ((state == STATE_DISCHARGING && flow < 0) || (state == STATE_CHARGING && flow > 0)) {
            // Seconds from the snapshot to empty or to the nominal capacity; a whole number, so runOutAt
            // doesn't go through a Float, which can't hold a UTC time to the second.
            var target = state == STATE_DISCHARGING ? 0 : last.nominal;
            var toEnd = Math.round((target - last.remaining) * 3600.0 / flow).toNumber();
            if (state == STATE_DISCHARGING && toEnd <= CAP && elapsed >= toEnd) {
                return ranOut(last, RUN_OUT_EMPTY, last.time + toEnd);
            }
            if (elapsed > CAP) {
                return ranOut(last, RUN_OUT_CAP, null);
            }
            // Only a charge gets here at its end. R21: it's Full until the cap.
            if (elapsed >= toEnd) {
                return new Estimate(100, STATE_FULL, null, null, null, RUN_OUT_NONE, null, last);
            }
            var soc = last.soc + flow * elapsed / 36.0 / last.nominal;
            var watts = Math.round(flow.abs() * last.voltage / 10000.0).toNumber();
            return new Estimate(shown(soc), state, watts, toEnd - elapsed, flow * 100 / last.nominal, RUN_OUT_NONE,
                null, last);
        }
        if (elapsed > CAP) {
            return ranOut(last, RUN_OUT_CAP, null);
        }
        return new Estimate(shown(last.soc), state, null, null, null, RUN_OUT_NONE, null, last);
    }

    // D23: gray once the estimate has run out, whenever that was; otherwise by the snapshot's age.
    function tierOf(estimate as Estimate, now as Number) as Tier {
        if (estimate.runOut != RUN_OUT_NONE) {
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
        // D13: the tolerance is 1% of the nominal capacity, compared at 100 times so it isn't rounded.
        var rise = (snapshot.remaining - last.remaining) * 100;
        return (snapshot.state == STATE_DISCHARGING && rise > snapshot.nominal)
            || (snapshot.state == STATE_CHARGING && -rise > snapshot.nominal);
    }

    // A run-out keeps the last snapshot's SoC and state (R17, D24).
    function ranOut(last as Snapshot, runOut as RunOut, runOutAt as Number or Null) as Estimate {
        return new Estimate(shown(last.soc), last.state, null, null, null, runOut, runOutAt, last);
    }

    // The displayed SoC: rounded, from 0 to 100, and 100 from 99 on (R25).
    function shown(soc as Numeric) as Number {
        var rounded = Math.round(soc).toNumber();
        if (rounded >= FULL_SOC) {
            return 100;
        }
        return rounded < 0 ? 0 : rounded;
    }
}
