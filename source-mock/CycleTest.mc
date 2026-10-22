import Toybox.Lang;
import Toybox.Test;

// The battery of the plan's worked example (S2): nominal capacity 12500, times from a Monday at
// 00:00 with a zero time zone offset. Expected values come from S2, not from the code under test.
(:test)
module CycleCases {
    const NOMINAL = 12500;
    // Mon 19 October 2026 00:00 UTC.
    const MON = 1792368000;

    function at(day as Number, hour as Number, minute as Number) as Number {
        return MON + day * 86400 + hour * 3600 + minute * 60;
    }

    // A snapshot of this battery, in the state stateOf gives it.
    function snapshot(time as Number, remaining as Number, soc as Number, current as Number,
            voltage as Number) as Snapshot {
        return new Snapshot(time, remaining, NOMINAL, soc, current, voltage, Cycle.stateOf(current, soc));
    }

    function a() as Snapshot {
        return snapshot(at(0, 9, 2), 4612, 37, -754, 2608);
    }

    function b() as Snapshot {
        return snapshot(at(0, 13, 0), 3612, 29, -210, 2595);
    }

    function c() as Snapshot {
        return snapshot(at(0, 18, 0), 6250, 50, -300, 2630);
    }

    function d() as Snapshot {
        return snapshot(at(1, 9, 0), 5200, 42, -350, 2620);
    }

    function e() as Snapshot {
        return snapshot(at(1, 12, 0), 7500, 60, 2000, 2740);
    }

    // X2's L.
    function l() as Snapshot {
        return snapshot(at(0, 20, 0), 1500, 12, -880, 2560);
    }

    // X6's G.
    function g() as Snapshot {
        return snapshot(at(0, 8, 0), 6000, 48, -200, 2600);
    }

    // The cycle after S2's first count events, A to E, each passed through append in order.
    function cycleAfter(count as Number) as Array<Snapshot> {
        var events = [a(), b(), c(), d(), e()] as Array<Snapshot>;
        var cycle = [] as Array<Snapshot>;
        for (var i = 0; i < count; i++) {
            cycle = Cycle.append(cycle, events[i]);
        }
        return cycle;
    }

    function cycleOf(snapshots as Array<Snapshot>) as Array<Snapshot> {
        var cycle = [] as Array<Snapshot>;
        for (var i = 0; i < snapshots.size(); i++) {
            cycle = Cycle.append(cycle, snapshots[i]);
        }
        return cycle;
    }

    function equal(logger as Logger, actual as Object or Null, expected as Object or Null) as Boolean {
        var ok = expected == null ? actual == null : expected.equals(actual);
        if (!ok) {
            logger.error("expected <" + expected + "> got <" + actual + ">");
        }
        return ok;
    }

    function near(logger as Logger, actual as Float or Null, expected as Float, tolerance as Float) as Boolean {
        var ok = actual != null && (actual - expected).abs() <= tolerance;
        if (!ok) {
            logger.error("expected <" + expected + "> within " + tolerance + " got <" + actual + ">");
        }
        return ok;
    }

    function estimateAt(logger as Logger, cycle as Array<Snapshot>, now as Number) as Estimate or Null {
        var estimate = Cycle.estimate(cycle, now);
        if (estimate == null) {
            logger.error("no estimate");
        }
        return estimate;
    }

    // S2's columns: the cycle's length, then the estimate's SoC, state, time left in minutes rounded to the
    // nearest, watts, and tier. None of these estimates has stopped.
    function step(logger as Logger, cycle as Array<Snapshot>, now as Number, length as Number, soc as Number,
            state as State, minutesLeft as Number or Null, watts as Number or Null, tier as Tier) as Boolean {
        var ok = equal(logger, cycle.size(), length);
        var estimate = estimateAt(logger, cycle, now);
        if (estimate == null) {
            return false;
        }
        ok = equal(logger, estimate.stopped, false) && ok;
        ok = equal(logger, estimate.soc, soc) && ok;
        ok = equal(logger, estimate.state, state) && ok;
        var timeLeft = estimate.timeLeft;
        ok = equal(logger, timeLeft == null ? null : (timeLeft + 30) / 60, minutesLeft) && ok;
        ok = equal(logger, estimate.watts, watts) && ok;
        return equal(logger, Cycle.tierOf(estimate, now), tier) && ok;
    }

    // An estimate that shows nothing that changes: Full, Empty, Disconnected, a flat projection, or a stopped
    // one, with no watts, time left, or rate per hour (D24, D25).
    function flat(logger as Logger, cycle as Array<Snapshot>, now as Number, soc as Number, state as State,
            stopped as Boolean, tier as Tier) as Boolean {
        var estimate = estimateAt(logger, cycle, now);
        if (estimate == null) {
            return false;
        }
        var ok = equal(logger, estimate.soc, soc);
        ok = equal(logger, estimate.state, state) && ok;
        ok = equal(logger, estimate.stopped, stopped) && ok;
        ok = equal(logger, estimate.watts, null) && ok;
        ok = equal(logger, estimate.timeLeft, null) && ok;
        ok = equal(logger, estimate.ratePerHour, null) && ok;
        return equal(logger, Cycle.tierOf(estimate, now), tier) && ok;
    }

    // D25: a stored snapshot at SoC 37 whose state its current disagrees with projects flat, showing nothing
    // that changes, and stops at exactly 12 h (D32).
    function storedProjectsFlat(logger as Logger, current as Number, state as State) as Boolean {
        var start = at(0, 9, 0);
        var stored = Snapshot.fromArray([start, 4612, NOMINAL, 37, current, 2608, state as Number]);
        if (stored == null) {
            logger.error("fromArray rejected the snapshot");
            return false;
        }
        var cycle = [stored] as Array<Snapshot>;
        var capped = start + 12 * 3600;
        var ok = flat(logger, cycle, capped - 1, 37, state, false, TIER_MUTED);
        return flat(logger, cycle, capped, 37, state, true, TIER_GRAY) && ok;
    }

    // [mean current, SoC, state] rows for stateOf.
    function states(logger as Logger, cases as Array<[Number, Number, State]>) as Boolean {
        var ok = true;
        for (var i = 0; i < cases.size(); i++) {
            var row = cases[i];
            var state = Cycle.stateOf(row[0], row[1]);
            if (state != row[2]) {
                logger.error(row[0].toString() + " at " + row[1] + "%: expected " + row[2] + " got " + state);
                ok = false;
            }
        }
        return ok;
    }
}

(:test)
function s2Step1ProjectsASingleSnapshotAtItsMeanCurrent(logger as Logger) as Boolean {
    return CycleCases.step(logger, CycleCases.cycleAfter(1), CycleCases.at(0, 9, 2), 1, 37, STATE_DISCHARGING,
        6 * 60 + 7, 197, TIER_FULL_COLOR);
}

(:test)
function s2Step2ProjectsTwentyMinutesOn(logger as Logger) as Boolean {
    return CycleCases.step(logger, CycleCases.cycleAfter(1), CycleCases.at(0, 9, 22), 1, 35, STATE_DISCHARGING,
        5 * 60 + 47, 197, TIER_FULL_COLOR);
}

(:test)
function s2Step3MutesAfterAnHour(logger as Logger) as Boolean {
    return CycleCases.step(logger, CycleCases.cycleAfter(1), CycleCases.at(0, 11, 2), 1, 25, STATE_DISCHARGING,
        4 * 60 + 7, 197, TIER_MUTED);
}

(:test)
function s2Step4JoinsBAndProjectsTheCycleSlope(logger as Logger) as Boolean {
    var cycle = CycleCases.cycleAfter(2);
    var now = CycleCases.at(0, 13, 0);
    var ok = CycleCases.step(logger, cycle, now, 2, 29, STATE_DISCHARGING, 14 * 60 + 20, 65, TIER_FULL_COLOR);
    // (3612 - 4612) / 3 h 58 min, which is -2.02%/h.
    ok = CycleCases.near(logger, Cycle.rate(cycle), -252.1, 0.05) && ok;
    var estimate = CycleCases.estimateAt(logger, cycle, now);
    return estimate != null && CycleCases.near(logger, estimate.ratePerHour, -2.02, 0.005) && ok;
}

(:test)
function s2Step5ProjectsTheSlopeFourHoursOn(logger as Logger) as Boolean {
    return CycleCases.step(logger, CycleCases.cycleAfter(2), CycleCases.at(0, 17, 0), 2, 21, STATE_DISCHARGING,
        10 * 60 + 20, 65, TIER_MUTED);
}

(:test)
function s2Step6StartsACycleWhenCapacityRisesPastTheTolerance(logger as Logger) as Boolean {
    return CycleCases.step(logger, CycleCases.cycleAfter(3), CycleCases.at(0, 18, 0), 1, 50, STATE_DISCHARGING,
        20 * 60 + 50, 79, TIER_FULL_COLOR);
}

(:test)
function s2Step7StartsACycleAfterAFifteenHourGap(logger as Logger) as Boolean {
    return CycleCases.step(logger, CycleCases.cycleAfter(4), CycleCases.at(1, 9, 0), 1, 42, STATE_DISCHARGING,
        14 * 60 + 51, 92, TIER_FULL_COLOR);
}

(:test)
function s2Step8StartsACycleWhenTheStateChanges(logger as Logger) as Boolean {
    return CycleCases.step(logger, CycleCases.cycleAfter(5), CycleCases.at(1, 12, 0), 1, 60, STATE_CHARGING,
        2 * 60 + 30, 548, TIER_FULL_COLOR);
}

// R21: the projection reached full at 14:30.
(:test)
function s2Step9ShowsFullOnceTheChargeProjectionFills(logger as Logger) as Boolean {
    var cycle = CycleCases.cycleAfter(5);
    var ok = CycleCases.equal(logger, cycle.size(), 1);
    return CycleCases.flat(logger, cycle, CycleCases.at(1, 20, 0), 100, STATE_FULL, false, TIER_MUTED) && ok;
}

// R17 and D32: exactly 12 h after E the projection stops at the Full it had reached.
(:test)
function s2Step10StopsAtFullExactly12hAfterE(logger as Logger) as Boolean {
    var cycle = CycleCases.cycleAfter(5);
    var ok = CycleCases.equal(logger, cycle.size(), 1);
    return CycleCases.flat(logger, cycle, CycleCases.at(2, 0, 0), 100, STATE_FULL, true, TIER_GRAY) && ok;
}

(:test)
function x1StartsACycleWhenFullTurnsToDischarging(logger as Logger) as Boolean {
    var f = CycleCases.snapshot(CycleCases.at(0, 8, 0), 12500, 100, 10, 2840);
    var dPrime = CycleCases.snapshot(CycleCases.at(0, 15, 0), 11750, 94, -754, 2600);
    var ok = CycleCases.equal(logger, f.state, STATE_FULL);
    var cycle = CycleCases.cycleOf([f, dPrime] as Array<Snapshot>);
    var now = CycleCases.at(0, 15, 0);
    ok = CycleCases.step(logger, cycle, now, 1, 94, STATE_DISCHARGING, 15 * 60 + 35, 196, TIER_FULL_COLOR) && ok;
    ok = CycleCases.equal(logger, Cycle.rate(cycle), -754.0) && ok;
    var estimate = CycleCases.estimateAt(logger, cycle, now);
    ok = estimate != null && CycleCases.near(logger, estimate.ratePerHour, -6.03, 0.005) && ok;
    // Keeping F would have given -0.86%/h.
    return CycleCases.near(logger, Cycle.rate([f, dPrime] as Array<Snapshot>) * 100 / CycleCases.NOMINAL, -0.86,
        0.005) && ok;
}

(:test)
function x2ProjectsFortyTwoMinutesLeftAfterAnHour(logger as Logger) as Boolean {
    var cycle = CycleCases.cycleOf([CycleCases.l()] as Array<Snapshot>);
    return CycleCases.step(logger, cycle, CycleCases.at(0, 21, 0), 1, 5, STATE_DISCHARGING, 42, 225, TIER_MUTED);
}

// R34: 20:00 + 6136 s is 21:42. A second before, it still discharges, at a displayed 0% with 1 s left.
(:test)
function x2ReachesEmptyAt2142(logger as Logger) as Boolean {
    var l = CycleCases.l();
    var cycle = [l] as Array<Snapshot>;
    var ok = CycleCases.step(logger, cycle, l.time + 6135, 1, 0, STATE_DISCHARGING, 0, 225, TIER_MUTED);
    return CycleCases.flat(logger, cycle, l.time + 6136, 0, STATE_EMPTY, false, TIER_MUTED) && ok;
}

(:test)
function x2ShowsEmptyMutedAt2300(logger as Logger) as Boolean {
    return CycleCases.flat(logger, [CycleCases.l()] as Array<Snapshot>, CycleCases.at(0, 23, 0), 0, STATE_EMPTY,
        false, TIER_MUTED);
}

// R17 and D32: Tue 08:00 is exactly 12 h after L.
(:test)
function x2StopsAtEmptyExactly12hAfterL(logger as Logger) as Boolean {
    return CycleCases.flat(logger, [CycleCases.l()] as Array<Snapshot>, CycleCases.at(1, 8, 0), 0, STATE_EMPTY,
        true, TIER_GRAY);
}

(:test)
function x3KeepsARiseWithinTheTolerance(logger as Logger) as Boolean {
    var cycle = CycleCases.cycleOf([
        CycleCases.snapshot(CycleCases.at(0, 9, 0), 5000, 40, -400, 2600),
        CycleCases.snapshot(CycleCases.at(0, 9, 30), 5100, 41, -400, 2600)
    ] as Array<Snapshot>);
    return CycleCases.equal(logger, cycle.size(), 2);
}

(:test)
function x4ProjectsDisconnectedFlatUntilItStopsAt12h(logger as Logger) as Boolean {
    var m = CycleCases.snapshot(CycleCases.at(0, 9, 0), 8000, 64, 20, 2650);
    var ok = CycleCases.equal(logger, m.state, STATE_DISCONNECTED);
    var cycle = [m] as Array<Snapshot>;
    var capped = m.time + 12 * 3600;
    ok = CycleCases.flat(logger, cycle, capped - 1, 64, STATE_DISCONNECTED, false, TIER_MUTED) && ok;
    return CycleCases.flat(logger, cycle, capped, 64, STATE_DISCONNECTED, true, TIER_GRAY) && ok;
}

// R34
(:test)
function x5MakesSoc0EmptyUnlessCharging(logger as Logger) as Boolean {
    return CycleCases.states(logger, [
        [0, 0, STATE_EMPTY], [-100, 0, STATE_EMPTY], [100, 0, STATE_CHARGING], [0, 1, STATE_DISCONNECTED]
    ] as Array<[Number, Number, State]>);
}

// R17: 6000 at 2.00 A would last 30 h, so the projection stops short of empty, at what it had at 12 h. Uncapped,
// Tue 08:00 would read 10.
(:test)
function x6StopsMidProjectionAt12h(logger as Logger) as Boolean {
    var cycle = [CycleCases.g()] as Array<Snapshot>;
    var ok = CycleCases.step(logger, cycle, CycleCases.at(0, 19, 59), 1, 29, STATE_DISCHARGING, 18 * 60 + 1, 52,
        TIER_MUTED);
    ok = CycleCases.flat(logger, cycle, CycleCases.at(0, 20, 0), 29, STATE_DISCHARGING, true, TIER_GRAY) && ok;
    return CycleCases.flat(logger, cycle, CycleCases.at(1, 8, 0), 29, STATE_DISCHARGING, true, TIER_GRAY) && ok;
}

// R9 and D32: C's 20 h 50 min, 11 h 59 min on, is still a muted projection; at 12 h it stops in gray.
(:test)
function tierMutesAt11h59MinAndGraysAt12h(logger as Logger) as Boolean {
    var cycle = CycleCases.cycleAfter(3);
    var capped = CycleCases.c().time + 12 * 3600;
    var ok = CycleCases.step(logger, cycle, capped - 60, 1, 21, STATE_DISCHARGING, 8 * 60 + 51, 79, TIER_MUTED);
    return CycleCases.flat(logger, cycle, capped, 21, STATE_DISCHARGING, true, TIER_GRAY) && ok;
}

// R34: Empty projects flat, even with a discharging current from the dead band's edge.
(:test)
function estimateProjectsEmptyFlat(logger as Logger) as Boolean {
    var empty = CycleCases.snapshot(CycleCases.at(0, 9, 0), 0, 0, -100, 2240);
    var ok = CycleCases.equal(logger, empty.state, STATE_EMPTY);
    var cycle = [empty] as Array<Snapshot>;
    ok = CycleCases.flat(logger, cycle, empty.time + 30 * 60, 0, STATE_EMPTY, false, TIER_FULL_COLOR) && ok;
    return CycleCases.flat(logger, cycle, empty.time + 12 * 3600, 0, STATE_EMPTY, true, TIER_GRAY) && ok;
}

(:test)
function estimateIsNullForAnEmptyCycle(logger as Logger) as Boolean {
    return CycleCases.equal(logger, Cycle.estimate([] as Array<Snapshot>, CycleCases.MON), null);
}

// D25: the estimate never divides by a nominal capacity of 0.
(:test)
function estimateIsNullForANominalCapacityOf0(logger as Logger) as Boolean {
    var start = CycleCases.at(0, 9, 0);
    var snapshot = new Snapshot(start, 4612, 0, 37, -754, 2608, Cycle.stateOf(-754, 37));
    return CycleCases.equal(logger, Cycle.estimate([snapshot] as Array<Snapshot>, start + 600), null);
}

// D25: a stored state that its current disagrees with leaves a rate of 0, which projects flat.
(:test)
function estimateProjectsAStoredDischargeWithNoCurrentFlat(logger as Logger) as Boolean {
    return CycleCases.storedProjectsFlat(logger, 0, STATE_DISCHARGING);
}

// D25: so does a rate against the state.
(:test)
function estimateProjectsAStoredDischargeThatChargesFlat(logger as Logger) as Boolean {
    return CycleCases.storedProjectsFlat(logger, 400, STATE_DISCHARGING);
}

(:test)
function estimateProjectsAStoredChargeThatDischargesFlat(logger as Logger) as Boolean {
    return CycleCases.storedProjectsFlat(logger, -400, STATE_CHARGING);
}

// R25 while discharging: 99% reads 100 and stays Discharging. At its own time the SoC is the stored one.
(:test)
function estimateShows99PercentAs100WhileDischarging(logger as Logger) as Boolean {
    var start = CycleCases.at(0, 9, 0);
    var at99 = CycleCases.snapshot(start, 12375, 99, -400, 2700);
    var ok = CycleCases.equal(logger, at99.state, STATE_DISCHARGING);
    var shown99 = CycleCases.estimateAt(logger, [at99] as Array<Snapshot>, start);
    ok = shown99 != null && CycleCases.equal(logger, shown99.soc, 100)
        && CycleCases.equal(logger, shown99.state, STATE_DISCHARGING) && ok;
    var at98 = CycleCases.snapshot(start, 12250, 98, -400, 2700);
    var shown98 = CycleCases.estimateAt(logger, [at98] as Array<Snapshot>, start);
    return shown98 != null && CycleCases.equal(logger, shown98.soc, 98)
        && CycleCases.equal(logger, shown98.state, STATE_DISCHARGING) && ok;
}

// D12: a span of 10 min or more uses the slope, here -600 against a mean current of -400.
(:test)
function rateUsesTheSlopeFromASpanOf600s(logger as Logger) as Boolean {
    var start = CycleCases.at(0, 9, 0);
    var first = CycleCases.snapshot(start, 5000, 40, -400, 2600);
    var shorter = CycleCases.cycleOf([first, CycleCases.snapshot(start + 599, 4900, 39, -400, 2600)]
        as Array<Snapshot>);
    var spanned = CycleCases.cycleOf([first, CycleCases.snapshot(start + 600, 4900, 39, -400, 2600)]
        as Array<Snapshot>);
    var ok = CycleCases.equal(logger, shorter.size(), 2) && CycleCases.equal(logger, spanned.size(), 2);
    ok = CycleCases.equal(logger, Cycle.rate(shorter), -400.0) && ok;
    return CycleCases.equal(logger, Cycle.rate(spanned), -600.0) && ok;
}

// D22: a slope of 0 or of the wrong sign falls back to the last snapshot's mean current.
(:test)
function rateFallsBackToTheMeanCurrentOnAFlatOrWrongWaySlope(logger as Logger) as Boolean {
    var start = CycleCases.at(0, 9, 0);
    var later = CycleCases.at(0, 9, 30);
    var cases = {
        "discharging flat" => [CycleCases.snapshot(start, 5000, 40, -400, 2600),
            CycleCases.snapshot(later, 5000, 40, -400, 2600)],
        "discharging rising" => [CycleCases.snapshot(start, 5000, 40, -400, 2600),
            CycleCases.snapshot(later, 5100, 41, -400, 2600)],
        "charging falling" => [CycleCases.snapshot(start, 8000, 64, 1500, 2700),
            CycleCases.snapshot(later, 7900, 63, 1500, 2700)]
    } as Dictionary<String, Array<Snapshot>>;
    var names = cases.keys();
    var ok = true;
    for (var i = 0; i < names.size(); i++) {
        var cycle = CycleCases.cycleOf(cases[names[i]] as Array<Snapshot>);
        if (cycle.size() != 2 || !CycleCases.equal(logger, Cycle.rate(cycle), cycle[1].current.toFloat())) {
            logger.error(names[i] + ": no fallback on a cycle of " + cycle.size());
            ok = false;
        }
    }
    // 5100 at 4.00 A is 12 h 45 min.
    var rising = CycleCases.cycleOf(cases["discharging rising"] as Array<Snapshot>);
    var estimate = CycleCases.estimateAt(logger, rising, later);
    return estimate != null && CycleCases.equal(logger, estimate.timeLeft, 45900) && ok;
}

// D22: a slope inside the 50 dead band falls back too, so a nearly flat cycle keeps a realistic time left.
(:test)
function rateFallsBackToTheMeanCurrentOnASlopeInsideTheDeadBand(logger as Logger) as Boolean {
    var start = CycleCases.at(0, 9, 0);
    var first = CycleCases.snapshot(start, 5000, 40, -400, 2600);
    // [name, last, expected rate]
    var cases = [
        ["1 over 10 min", CycleCases.snapshot(start + 600, 4999, 40, -400, 2600), -400.0],
        ["49 over 1 h", CycleCases.snapshot(start + 3600, 4951, 40, -400, 2600), -400.0],
        ["50 over 1 h", CycleCases.snapshot(start + 3600, 4950, 40, -400, 2600), -50.0]
    ] as Array<[String, Snapshot, Float]>;
    var ok = true;
    for (var i = 0; i < cases.size(); i++) {
        var row = cases[i];
        var cycle = CycleCases.cycleOf([first, row[1]] as Array<Snapshot>);
        var rate = Cycle.rate(cycle);
        if (cycle.size() != 2 || rate != row[2]) {
            logger.error(row[0] + ": expected " + row[2] + " got " + rate + " on a cycle of " + cycle.size());
            ok = false;
        }
    }
    return ok;
}

// D23: Empty in full color until 60 min after the snapshot, then muted (R34).
(:test)
function tierKeepsADischargeThatEmptiesWithin60MinInFullColor(logger as Logger) as Boolean {
    // 300 at 7.54 A empties in 1432 s.
    var n = CycleCases.snapshot(CycleCases.at(0, 10, 0), 300, 2, -754, 2500);
    var cycle = [n] as Array<Snapshot>;
    var ok = CycleCases.flat(logger, cycle, n.time + 30 * 60, 0, STATE_EMPTY, false, TIER_FULL_COLOR);
    return CycleCases.flat(logger, cycle, n.time + 60 * 60, 0, STATE_EMPTY, false, TIER_MUTED) && ok;
}

// D23: Full in full color until 60 min after the snapshot, then muted (R21).
(:test)
function tierKeepsAChargeThatFillsWithin60MinInFullColor(logger as Logger) as Boolean {
    // 625 short of full at 20.00 A fills in 1125 s.
    var g = CycleCases.snapshot(CycleCases.at(0, 10, 0), 11875, 95, 2000, 2800);
    var cycle = [g] as Array<Snapshot>;
    var ok = CycleCases.step(logger, cycle, g.time + 30 * 60, 1, 100, STATE_FULL, null, null, TIER_FULL_COLOR);
    return CycleCases.step(logger, cycle, g.time + 60 * 60, 1, 100, STATE_FULL, null, null, TIER_MUTED) && ok;
}

// R34's table: Empty at 0% unless charging.
(:test)
function stateOfSplitsAtTheDeadBand0And99Percent(logger as Logger) as Boolean {
    return CycleCases.states(logger, [
        [-51, 0, STATE_EMPTY], [-51, 1, STATE_DISCHARGING], [-51, 50, STATE_DISCHARGING], [-51, 100, STATE_DISCHARGING],
        [-50, 0, STATE_EMPTY], [-50, 1, STATE_DISCONNECTED], [-50, 98, STATE_DISCONNECTED], [-50, 99, STATE_FULL],
        [50, 0, STATE_EMPTY], [50, 1, STATE_DISCONNECTED], [50, 98, STATE_DISCONNECTED], [50, 99, STATE_FULL],
        [51, 0, STATE_CHARGING], [51, 98, STATE_CHARGING], [51, 99, STATE_FULL]
    ] as Array<[Number, Number, State]>);
}

// The gap and the tolerance (125 here) start a new cycle only when exceeded.
(:test)
function appendStartsACycleOnlyPastTheGapAndTheTolerance(logger as Logger) as Boolean {
    var start = CycleCases.at(0, 9, 0);
    var later = CycleCases.at(0, 9, 30);
    var discharging = CycleCases.snapshot(start, 5000, 40, -400, 2600);
    var charging = CycleCases.snapshot(start, 5000, 40, 1500, 2700);
    // [name, last, next, expected length]
    var cases = [
        ["gap of 12 h", discharging, CycleCases.snapshot(start + 12 * 3600, 4000, 32, -400, 2600), 2],
        ["gap of 12 h 1 s", discharging, CycleCases.snapshot(start + 12 * 3600 + 1, 4000, 32, -400, 2600), 1],
        ["discharging up 125", discharging, CycleCases.snapshot(later, 5125, 41, -400, 2600), 2],
        ["discharging up 126", discharging, CycleCases.snapshot(later, 5126, 41, -400, 2600), 1],
        ["charging down 125", charging, CycleCases.snapshot(later, 4875, 39, 1500, 2700), 2],
        ["charging down 126", charging, CycleCases.snapshot(later, 4874, 39, 1500, 2700), 1]
    ] as Array<[String, Snapshot, Snapshot, Number]>;
    var ok = true;
    for (var i = 0; i < cases.size(); i++) {
        var row = cases[i];
        var size = Cycle.append([row[1]] as Array<Snapshot>, row[2]).size();
        if (size != row[3]) {
            logger.error(row[0] + ": expected " + row[3] + " snapshots got " + size);
            ok = false;
        }
    }
    return ok;
}

// D14: the first snapshot stays, as the rate's span starts there.
(:test)
function appendDropsTheSecondOldestOfThirtyThree(logger as Logger) as Boolean {
    var cycle = [] as Array<Snapshot>;
    for (var i = 0; i < 32; i++) {
        cycle = Cycle.append(cycle, CycleCases.snapshot(CycleCases.MON + i * 600, 10000 - 10 * i, 80, -600, 2600));
    }
    var ok = CycleCases.equal(logger, cycle.size(), 32);
    var full = Cycle.append(cycle, CycleCases.snapshot(CycleCases.MON + 32 * 600, 9680, 77, -600, 2600));
    ok = CycleCases.equal(logger, full.size(), 32) && ok;
    ok = CycleCases.equal(logger, full[0].time, CycleCases.MON) && ok;
    ok = CycleCases.equal(logger, full[1].time, CycleCases.MON + 2 * 600) && ok;
    return CycleCases.equal(logger, full[31].time, CycleCases.MON + 32 * 600) && ok;
}

// D7 appends the session's snapshot to the same cycle every 60 s, so append must copy.
(:test)
function appendNeverChangesItsInput(logger as Logger) as Boolean {
    var one = [CycleCases.a()] as Array<Snapshot>;
    Cycle.append(one, CycleCases.b());
    var ok = CycleCases.equal(logger, one.size(), 1);
    var full = [] as Array<Snapshot>;
    for (var i = 0; i < 32; i++) {
        full.add(CycleCases.snapshot(CycleCases.MON + i * 600, 10000 - 10 * i, 80, -600, 2600));
    }
    Cycle.append(full, CycleCases.snapshot(CycleCases.MON + 32 * 600, 9680, 77, -600, 2600));
    ok = CycleCases.equal(logger, full.size(), 32) && ok;
    return CycleCases.equal(logger, full[1].time, CycleCases.MON + 600) && ok;
}

// The cycle-<key> Storage format (D6): the fields in declaration order.
(:test)
function snapshotRoundTripsThroughItsStorageArray(logger as Logger) as Boolean {
    var a = CycleCases.a();
    var array = a.toArray();
    var expected = [a.time, 4612, 12500, 37, -754, 2608, STATE_DISCHARGING as Number] as Array<Number>;
    var ok = CycleCases.equal(logger, array.size(), expected.size());
    for (var i = 0; i < expected.size() && i < array.size(); i++) {
        ok = CycleCases.equal(logger, array[i], expected[i]) && ok;
    }
    var back = Snapshot.fromArray(array);
    if (back == null) {
        logger.error("fromArray rejected toArray's output");
        return false;
    }
    var fields = [back.time, back.remaining, back.nominal, back.soc, back.current, back.voltage,
        back.state as Number] as Array<Number>;
    for (var i = 0; i < expected.size(); i++) {
        ok = CycleCases.equal(logger, fields[i], expected[i]) && ok;
    }
    return ok;
}

(:test)
function snapshotFromArrayRejectsBadValues(logger as Logger) as Boolean {
    var cases = {
        "null" => null,
        "a string" => "snapshot",
        "6 numbers" => [1792400520, 4612, 12500, 37, -754, 2608],
        "8 numbers" => [1792400520, 4612, 12500, 37, -754, 2608, 0, 0],
        "a string field" => [1792400520, "4612", 12500, 37, -754, 2608, 0],
        "state 5" => [1792400520, 4612, 12500, 37, -754, 2608, 5],
        "nominal 0" => [1792400520, 4612, 0, 37, -754, 2608, 0]
    } as Dictionary<String, Object or Null>;
    var names = cases.keys();
    var ok = true;
    for (var i = 0; i < names.size(); i++) {
        if (Snapshot.fromArray(cases[names[i]]) != null) {
            logger.error(names[i] + ": accepted");
            ok = false;
        }
    }
    return ok;
}

// R34: Empty is stored as 4, after the states stored before it (D6).
(:test)
function snapshotFromArrayAcceptsTheEmptyState(logger as Logger) as Boolean {
    var ok = CycleCases.equal(logger, STATE_EMPTY as Number, 4);
    var back = Snapshot.fromArray([1792400520, 0, 12500, 0, 0, 2240, 4]);
    if (back == null) {
        logger.error("fromArray rejected state 4");
        return false;
    }
    return CycleCases.equal(logger, back.state, STATE_EMPTY) && ok;
}
