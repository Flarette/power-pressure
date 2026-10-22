import Toybox.Lang;
import Toybox.Test;

// Expected colors come from S1, not from the code under test.
(:test)
module PaletteCases {
    const TIERS = [TIER_LIVE, TIER_FULL_COLOR, TIER_MUTED, TIER_GRAY] as Array<Tier>;
    const TIER_NAMES = ["live", "full color", "muted", "gray"] as Array<String>;

    function same(logger as Logger, label as String, actual as Number, expected as Number) as Boolean {
        var ok = actual == expected;
        if (!ok) {
            logger.error(label + ": expected 0x" + expected.format("%06X") + " got 0x" + actual.format("%06X"));
        }
        return ok;
    }

    // S1's full, muted, and gray cells of one row, as the four tiers see them: live takes the full color.
    function byTier(row as Array<Number>) as Array<Number> {
        return [row[0], row[0], row[1], row[2]] as Array<Number>;
    }

    function zoneRow(logger as Logger, socs as Array<Number>, row as Array<Number>) as Boolean {
        var expected = byTier(row);
        var ok = true;
        for (var i = 0; i < socs.size(); i++) {
            for (var t = 0; t < TIERS.size(); t++) {
                ok = same(logger, "SoC " + socs[i] + " " + TIER_NAMES[t], Palette.zone(socs[i], TIERS[t]), expected[t])
                    && ok;
            }
        }
        return ok;
    }

    function stateRow(logger as Logger, name as String, state as State, row as Array<Number>) as Boolean {
        var expected = byTier(row);
        var ok = true;
        for (var t = 0; t < TIERS.size(); t++) {
            ok = same(logger, name + " " + TIER_NAMES[t], Palette.state(state, TIERS[t]), expected[t]) && ok;
        }
        return ok;
    }
}

// R10: 31 is the first green.
(:test)
function paletteZoneIsGreenAbove30Percent(logger as Logger) as Boolean {
    return PaletteCases.zoneRow(logger, [31, 100] as Array<Number>, [0x34C759, 0x2C6A45, 0x4A4A50] as Array<Number>);
}

// R10: 10 and 30 are both orange.
(:test)
function paletteZoneIsOrangeFrom10To30Percent(logger as Logger) as Boolean {
    return PaletteCases.zoneRow(logger, [10, 30] as Array<Number>, [0xFF9F0A, 0x8A5A1C, 0x4A4A50] as Array<Number>);
}

(:test)
function paletteZoneIsRedBelow10Percent(logger as Logger) as Boolean {
    return PaletteCases.zoneRow(logger, [0, 9] as Array<Number>, [0xFF453A, 0x8C302B, 0x4A4A50] as Array<Number>);
}

// R11: Charging and Full share a row.
(:test)
function paletteStateIsBlueForChargingAndFull(logger as Logger) as Boolean {
    var row = [0x40C8FF, 0x3B7D99, 0x6E6E74] as Array<Number>;
    var ok = PaletteCases.stateRow(logger, "Charging", STATE_CHARGING, row);
    return PaletteCases.stateRow(logger, "Full", STATE_FULL, row) && ok;
}

// R11 and R34: Empty mirrors Full, in the discharging row.
(:test)
function paletteStateIsVioletForDischargingAndEmpty(logger as Logger) as Boolean {
    var row = [0xBF9BFF, 0x7D6CA3, 0x6E6E74] as Array<Number>;
    var ok = PaletteCases.stateRow(logger, "Discharging", STATE_DISCHARGING, row);
    return PaletteCases.stateRow(logger, "Empty", STATE_EMPTY, row) && ok;
}

(:test)
function paletteStateIsBlueGrayForDisconnected(logger as Logger) as Boolean {
    return PaletteCases.stateRow(logger, "Disconnected", STATE_DISCONNECTED,
        [0x9AA7B4, 0x66707A, 0x6E6E74] as Array<Number>);
}

// The SoC, the watts, line 2, and the Details values.
(:test)
function paletteNumberIsWhiteMutedOrGray(logger as Logger) as Boolean {
    var expected = PaletteCases.byTier([0xFFFFFF, 0xA4A4AA, 0x6E6E74] as Array<Number>);
    var ok = true;
    for (var t = 0; t < PaletteCases.TIERS.size(); t++) {
        ok = PaletteCases.same(logger, PaletteCases.TIER_NAMES[t], Palette.number(PaletteCases.TIERS[t]), expected[t])
            && ok;
    }
    return ok;
}

(:test)
function paletteConstantsMatchS1(logger as Logger) as Boolean {
    var ok = PaletteCases.same(logger, "LABEL", Palette.LABEL, 0x9A9AA0);
    ok = PaletteCases.same(logger, "ACTION", Palette.ACTION, 0xD8D8DC) && ok;
    ok = PaletteCases.same(logger, "ALERT", Palette.ALERT, 0xFF453A) && ok;
    ok = PaletteCases.same(logger, "TRACK", Palette.TRACK, 0x242428) && ok;
    ok = PaletteCases.same(logger, "LIVE_DOT", Palette.LIVE_DOT, 0x34C759) && ok;
    ok = PaletteCases.same(logger, "DOT_LIVE", Palette.DOT_LIVE, 0x34C759) && ok;
    ok = PaletteCases.same(logger, "DOT_TRYING", Palette.DOT_TRYING, 0xFF9F0A) && ok;
    ok = PaletteCases.same(logger, "DOT_LOST", Palette.DOT_LOST, 0xFF453A) && ok;
    ok = PaletteCases.same(logger, "ROW", Palette.ROW, 0x1C1C20) && ok;
    return PaletteCases.same(logger, "ROW_CURRENT", Palette.ROW_CURRENT, 0x34C759) && ok;
}
