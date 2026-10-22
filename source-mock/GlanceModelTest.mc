import Toybox.Lang;
import Toybox.Test;

// The glance states of S4 and D28 for the BMS named JBD-SP16S020-L8S, on S2's battery (CycleCases). ModelCases holds
// S1's colors.
(:test)
module GlanceCases {
    function glance(cycle as Array<Snapshot>, now as Number) as GlanceModel {
        return Glances.glance(ModelCases.NAME, cycle, now);
    }

    function checkGlance(logger as Logger, model as GlanceModel, expected as Dictionary<String, Object or Null>)
            as Boolean {
        return ModelCases.check(logger, ModelCases.glanceFields(model), expected);
    }
}

(:test)
function s4G1ShowsAFreshDischarge(logger as Logger) as Boolean {
    var model = GlanceCases.glance(CycleCases.cycleAfter(1), CycleCases.at(0, 9, 22));
    return GlanceCases.checkGlance(logger, model, {
        "title" => ModelCases.NAME, "empty" => null,
        "barFill" => 35, "barColor" => ModelCases.GREEN, "soc" => "35%", "socColor" => ModelCases.WHITE,
        "rate" => "-6.0%/h", "triangle" => TRIANGLE_DOWN, "triangleColor" => ModelCases.VIOLET,
        "line" => "5 h 47 min left", "lineColor" => ModelCases.WHITE, "age" => "Updated 20 min ago"
    } as Dictionary<String, Object or Null>);
}

(:test)
function s4G2ShowsAMutedDischargeAtTheCycleSlope(logger as Logger) as Boolean {
    var model = GlanceCases.glance(CycleCases.cycleAfter(2), CycleCases.at(0, 17, 0));
    return GlanceCases.checkGlance(logger, model, {
        "title" => ModelCases.NAME, "empty" => null,
        "barFill" => 21, "barColor" => ModelCases.ORANGE_MUTED, "soc" => "21%", "socColor" => ModelCases.WHITE_MUTED,
        "rate" => "-2.0%/h", "triangle" => TRIANGLE_DOWN, "triangleColor" => ModelCases.VIOLET_MUTED,
        "line" => "10 h 20 min left", "lineColor" => ModelCases.WHITE_MUTED, "age" => "Updated 4 h ago"
    } as Dictionary<String, Object or Null>);
}

(:test)
function s4G3ShowsACharge20MinOn(logger as Logger) as Boolean {
    var model = GlanceCases.glance(CycleCases.cycleAfter(5), CycleCases.at(1, 12, 20));
    return GlanceCases.checkGlance(logger, model, {
        "title" => ModelCases.NAME, "empty" => null,
        "barFill" => 65, "barColor" => ModelCases.GREEN, "soc" => "65%", "socColor" => ModelCases.WHITE,
        "rate" => "+16.0%/h", "triangle" => TRIANGLE_UP, "triangleColor" => ModelCases.BLUE,
        "line" => "Full in 2 h 10 min", "lineColor" => ModelCases.WHITE, "age" => "Updated 20 min ago"
    } as Dictionary<String, Object or Null>);
}

// R21 and R24: no rate for Full.
(:test)
function s4G4ShowsAProjectedFullMuted(logger as Logger) as Boolean {
    var model = GlanceCases.glance(CycleCases.cycleAfter(5), CycleCases.at(1, 20, 0));
    return GlanceCases.checkGlance(logger, model, {
        "title" => ModelCases.NAME, "empty" => null,
        "barFill" => 100, "barColor" => ModelCases.GREEN_MUTED, "soc" => "100%", "socColor" => ModelCases.WHITE_MUTED,
        "rate" => null, "triangle" => TRIANGLE_NONE,
        "line" => "Full", "lineColor" => ModelCases.BLUE_MUTED, "age" => "Updated 8 h ago"
    } as Dictionary<String, Object or Null>);
}

// R24 and R34: no rate for Empty; a bar of 0 draws the track only.
(:test)
function s4G5ShowsAProjectedEmptyMuted(logger as Logger) as Boolean {
    var model = GlanceCases.glance([CycleCases.l()] as Array<Snapshot>, CycleCases.at(0, 23, 0));
    return GlanceCases.checkGlance(logger, model, {
        "title" => ModelCases.NAME, "empty" => null,
        "barFill" => 0, "soc" => "0%", "socColor" => ModelCases.WHITE_MUTED,
        "rate" => null, "triangle" => TRIANGLE_NONE,
        "line" => "Empty", "lineColor" => ModelCases.VIOLET_MUTED, "age" => "Updated 3 h ago"
    } as Dictionary<String, Object or Null>);
}

// D32: exactly 12 h after E.
(:test)
function s4G6ShowsAStoppedFullInGray(logger as Logger) as Boolean {
    var model = GlanceCases.glance(CycleCases.cycleAfter(5), CycleCases.at(2, 0, 0));
    return GlanceCases.checkGlance(logger, model, {
        "title" => ModelCases.NAME, "empty" => null,
        "barFill" => 100, "barColor" => ModelCases.RING_GRAY, "soc" => "100%", "socColor" => ModelCases.GRAY,
        "rate" => null, "triangle" => TRIANGLE_NONE,
        "line" => "Full", "lineColor" => ModelCases.GRAY, "age" => "Last seen 12 h ago"
    } as Dictionary<String, Object or Null>);
}

(:test)
function s4G7ShowsNoBmsYetWithNothingChosen(logger as Logger) as Boolean {
    var model = Glances.glance(null, [] as Array<Snapshot>, CycleCases.MON);
    return GlanceCases.checkGlance(logger, model, {
        "title" => null, "empty" => "No BMS yet", "barFill" => 0, "soc" => null, "rate" => null,
        "triangle" => TRIANGLE_NONE, "line" => null, "age" => null
    } as Dictionary<String, Object or Null>);
}

// D28
(:test)
function s4G8ShowsNoDataYetForAChosenBmsWithNoSnapshot(logger as Logger) as Boolean {
    var model = GlanceCases.glance([] as Array<Snapshot>, CycleCases.MON);
    return GlanceCases.checkGlance(logger, model, {
        "title" => ModelCases.NAME, "empty" => "No data yet", "barFill" => 0, "soc" => null, "rate" => null,
        "triangle" => TRIANGLE_NONE, "line" => null, "age" => null
    } as Dictionary<String, Object or Null>);
}

// R34 and D32: X2 at exactly 12 h after L is still Empty, now stopped.
(:test)
function glanceShowsAStoppedEmptyInGray(logger as Logger) as Boolean {
    var model = GlanceCases.glance([CycleCases.l()] as Array<Snapshot>, CycleCases.at(1, 8, 0));
    return GlanceCases.checkGlance(logger, model, {
        "title" => ModelCases.NAME, "empty" => null,
        "barFill" => 0, "soc" => "0%", "socColor" => ModelCases.GRAY,
        "rate" => null, "triangle" => TRIANGLE_NONE,
        "line" => "Empty", "lineColor" => ModelCases.GRAY, "age" => "Last seen 12 h ago"
    } as Dictionary<String, Object or Null>);
}

// R17 and R24: X4 stops at 12 h; its word takes the line, with no rate.
(:test)
function glanceShowsAStoppedDisconnectedAsItsWordInGray(logger as Logger) as Boolean {
    var m = CycleCases.snapshot(CycleCases.at(0, 9, 0), 8000, 64, 20, 2650);
    var model = GlanceCases.glance([m] as Array<Snapshot>, m.time + 12 * 3600);
    return GlanceCases.checkGlance(logger, model, {
        "title" => ModelCases.NAME, "empty" => null,
        "barFill" => 64, "barColor" => ModelCases.RING_GRAY, "soc" => "64%", "socColor" => ModelCases.GRAY,
        "rate" => null, "triangle" => TRIANGLE_NONE,
        "line" => "Disconnected", "lineColor" => ModelCases.GRAY, "age" => "Last seen 12 h ago"
    } as Dictionary<String, Object or Null>);
}

// R17 and R24: X6 stops at 20:00; the word takes the time left's line, with no triangle and no rate.
(:test)
function glanceShowsAStoppedDischargeAsItsWordInGray(logger as Logger) as Boolean {
    var model = GlanceCases.glance([CycleCases.g()] as Array<Snapshot>, CycleCases.at(0, 20, 0));
    return GlanceCases.checkGlance(logger, model, {
        "title" => ModelCases.NAME, "empty" => null,
        "barFill" => 29, "barColor" => ModelCases.RING_GRAY, "soc" => "29%", "socColor" => ModelCases.GRAY,
        "rate" => null, "triangle" => TRIANGLE_NONE,
        "line" => "Discharging", "lineColor" => ModelCases.GRAY, "age" => "Last seen 12 h ago"
    } as Dictionary<String, Object or Null>);
}
