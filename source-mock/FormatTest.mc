import Toybox.Lang;
import Toybox.Test;

// Expected strings come from S6, D11, D26, and D27, not from the code under test.
(:test)
module FormatCases {
    function same(logger as Logger, label as String, actual as String, expected as String) as Boolean {
        var ok = expected.equals(actual);
        if (!ok) {
            logger.error(label + ": expected <" + expected + "> got <" + actual + ">");
        }
        return ok;
    }

    // S6: time to full follows the time left's rules.
    function durations(logger as Logger, label as String, seconds as Number, span as String) as Boolean {
        var ok = same(logger, label + " left", Format.timeLeft(seconds), span + " left");
        return same(logger, label + " to full", Format.fullIn(seconds), "Full in " + span) && ok;
    }

    function measure() as Method(text as String) as Number {
        return new FakeWidth().method(:widthOf) as Method(text as String) as Number;
    }
}

// 10 px a character, like a monospaced font.
(:test)
class FakeWidth {
    function initialize() {
    }

    function widthOf(text as String) as Number {
        return text.length() * 10;
    }
}

// D26: a floor of 1 min.
(:test)
function durationsReadAtLeast1Min(logger as Logger) as Boolean {
    var ok = FormatCases.durations(logger, "0 s", 0, "1 min");
    ok = FormatCases.durations(logger, "29 s", 29, "1 min") && ok;
    return FormatCases.durations(logger, "30 s", 30, "1 min") && ok;
}

// D26: under 24 h, rounded to the nearest minute; a rounding that reaches the next unit moves to it.
(:test)
function durationsRoundToTheNearestMinuteUnder24h(logger as Logger) as Boolean {
    var ok = FormatCases.durations(logger, "89 s", 89, "1 min");
    ok = FormatCases.durations(logger, "90 s", 90, "2 min") && ok;
    ok = FormatCases.durations(logger, "59 min 29 s", 59 * 60 + 29, "59 min") && ok;
    ok = FormatCases.durations(logger, "59 min 30 s", 59 * 60 + 30, "1 h") && ok;
    ok = FormatCases.durations(logger, "23 h 59 min 29 s", 23 * 3600 + 59 * 60 + 29, "23 h 59 min") && ok;
    return FormatCases.durations(logger, "23 h 59 min 30 s", 23 * 3600 + 59 * 60 + 30, "1 d") && ok;
}

// D26: from 24 h, rounded to the nearest hour.
(:test)
function durationsRoundToTheNearestHourFrom24h(logger as Logger) as Boolean {
    var ok = FormatCases.durations(logger, "2 d 3 h 29 min", 51 * 3600 + 29 * 60, "2 d 3 h");
    ok = FormatCases.durations(logger, "2 d 3 h 30 min", 51 * 3600 + 30 * 60, "2 d 4 h") && ok;
    return FormatCases.durations(logger, "2 d 23 h 30 min", 71 * 3600 + 30 * 60, "3 d") && ok;
}

// D27
(:test)
function durationsDoNotOverflowAtTheLargestNumber(logger as Logger) as Boolean {
    return FormatCases.durations(logger, "2147483647 s", 2147483647, "24855 d 3 h");
}

(:test)
function timeLeftShowsMinutesUnder1h(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "42 min", Format.timeLeft(42 * 60), "42 min left");
    return FormatCases.same(logger, "59 min", Format.timeLeft(59 * 60), "59 min left") && ok;
}

(:test)
function timeLeftShowsHoursAndMinutesUnder24h(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "1 h", Format.timeLeft(3600), "1 h left");
    ok = FormatCases.same(logger, "6 h 7 min", Format.timeLeft(6 * 3600 + 7 * 60), "6 h 7 min left") && ok;
    ok = FormatCases.same(logger, "13 h 0 min", Format.timeLeft(13 * 3600), "13 h left") && ok;
    return FormatCases.same(logger, "23 h 59 min", Format.timeLeft(23 * 3600 + 59 * 60), "23 h 59 min left") && ok;
}

// D26: the minutes are rounded into the hours from 24 h on.
(:test)
function timeLeftShowsDaysAndHoursFrom24h(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "24 h", Format.timeLeft(24 * 3600), "1 d left");
    ok = FormatCases.same(logger, "2 d 3 h", Format.timeLeft(51 * 3600), "2 d 3 h left") && ok;
    ok = FormatCases.same(logger, "2 d 3 h 50 min", Format.timeLeft(51 * 3600 + 50 * 60), "2 d 4 h left") && ok;
    ok = FormatCases.same(logger, "2 d", Format.timeLeft(48 * 3600), "2 d left") && ok;
    return FormatCases.same(logger, "2 d 29 min", Format.timeLeft(48 * 3600 + 29 * 60), "2 d left") && ok;
}

(:test)
function fullInFollowsTheTimeLeftRules(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "59 min", Format.fullIn(59 * 60), "Full in 59 min");
    ok = FormatCases.same(logger, "59 min 30 s", Format.fullIn(59 * 60 + 30), "Full in 1 h") && ok;
    ok = FormatCases.same(logger, "1 h", Format.fullIn(3600), "Full in 1 h") && ok;
    ok = FormatCases.same(logger, "2 h 30 min", Format.fullIn(2 * 3600 + 30 * 60), "Full in 2 h 30 min") && ok;
    ok = FormatCases.same(logger, "13 h 0 min", Format.fullIn(13 * 3600), "Full in 13 h") && ok;
    ok = FormatCases.same(logger, "23 h 59 min", Format.fullIn(23 * 3600 + 59 * 60), "Full in 23 h 59 min") && ok;
    ok = FormatCases.same(logger, "24 h", Format.fullIn(24 * 3600), "Full in 1 d") && ok;
    ok = FormatCases.same(logger, "2 d 3 h", Format.fullIn(51 * 3600), "Full in 2 d 3 h") && ok;
    return FormatCases.same(logger, "2 d", Format.fullIn(48 * 3600), "Full in 2 d") && ok;
}

// D11
(:test)
function ageReadsJustNowUnder1Min(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "0 s", Format.age(0), "just now");
    return FormatCases.same(logger, "59 s", Format.age(59), "just now") && ok;
}

// D11: rounded down.
(:test)
function ageRoundsMinutesHoursAndDaysDown(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "60 s", Format.age(60), "1 min ago");
    ok = FormatCases.same(logger, "5 min 59 s", Format.age(5 * 60 + 59), "5 min ago") && ok;
    ok = FormatCases.same(logger, "59 min 59 s", Format.age(3599), "59 min ago") && ok;
    ok = FormatCases.same(logger, "60 min", Format.age(3600), "1 h ago") && ok;
    ok = FormatCases.same(logger, "3 h 59 min", Format.age(3 * 3600 + 59 * 60), "3 h ago") && ok;
    ok = FormatCases.same(logger, "23 h 59 min 59 s", Format.age(86399), "23 h ago") && ok;
    ok = FormatCases.same(logger, "24 h", Format.age(86400), "1 d ago") && ok;
    return FormatCases.same(logger, "2 d 23 h", Format.age(71 * 3600), "2 d ago") && ok;
}

(:test)
function wattsEndInW(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "197", Format.watts(197), "197 W");
    ok = FormatCases.same(logger, "0", Format.watts(0), "0 W") && ok;
    return FormatCases.same(logger, "1234", Format.watts(1234), "1234 W") && ok;
}

// S6: two decimals, amps without a sign; the inputs are in 10 mV and 10 mA (D2).
(:test)
function voltsAmpsShowTwoDecimalsAndAmpsWithoutASign(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "discharging", Format.voltsAmps(2608, -754), "26.08 V · 7.54 A");
    ok = FormatCases.same(logger, "charging", Format.voltsAmps(2608, 754), "26.08 V · 7.54 A") && ok;
    ok = FormatCases.same(logger, "small", Format.voltsAmps(2600, -5), "26.00 V · 0.05 A") && ok;
    ok = FormatCases.same(logger, "no current", Format.voltsAmps(1305, 0), "13.05 V · 0.00 A") && ok;
    return FormatCases.same(logger, "large", Format.voltsAmps(2740, 2000), "27.40 V · 20.00 A") && ok;
}

// S6: one decimal and a sign.
(:test)
function rateShowsOneDecimalAndASign(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "-6.0", Format.rate(-6.0), "-6.0%/h");
    ok = FormatCases.same(logger, "+16.0", Format.rate(16.0), "+16.0%/h") && ok;
    ok = FormatCases.same(logger, "+0.5", Format.rate(0.5), "+0.5%/h") && ok;
    return FormatCases.same(logger, "-2.02", Format.rate(-2.02), "-2.0%/h") && ok;
}

(:test)
function rateRoundsToTheNearestTenth(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "-6.03", Format.rate(-6.03), "-6.0%/h");
    ok = FormatCases.same(logger, "-6.07", Format.rate(-6.07), "-6.1%/h") && ok;
    ok = FormatCases.same(logger, "+6.03", Format.rate(6.03), "+6.0%/h") && ok;
    ok = FormatCases.same(logger, "+6.07", Format.rate(6.07), "+6.1%/h") && ok;
    ok = FormatCases.same(logger, "+9.96", Format.rate(9.96), "+10.0%/h") && ok;
    return FormatCases.same(logger, "-9.96", Format.rate(-9.96), "-10.0%/h") && ok;
}

// D27: 6.25 and 62.5 are exact in a Float, so these are true ties.
(:test)
function rateRoundsHalfAwayFromZero(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "+6.25", Format.rate(6.25), "+6.3%/h");
    return FormatCases.same(logger, "-6.25", Format.rate(-6.25), "-6.3%/h") && ok;
}

// D27
(:test)
function rateReadsZeroWithoutASign(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "+0.01", Format.rate(0.01), "0.0%/h");
    ok = FormatCases.same(logger, "-0.01", Format.rate(-0.01), "0.0%/h") && ok;
    return FormatCases.same(logger, "0.0", Format.rate(0.0), "0.0%/h") && ok;
}

(:test)
function ellipsizeKeepsTextThatFits(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "exact", Format.ellipsize("JBD-SP16S020", 120, FormatCases.measure()),
        "JBD-SP16S020");
    return FormatCases.same(logger, "roomy", Format.ellipsize("JBD-SP16S020", 300, FormatCases.measure()),
        "JBD-SP16S020") && ok;
}

// D1: the longest start of the name that fits with "..." after it.
(:test)
function ellipsizeCutsTheNameToFitWithDots(logger as Logger) as Boolean {
    var name = "JBD-SP16S020-L8S";
    var ok = FormatCases.same(logger, "159 px", Format.ellipsize(name, 159, FormatCases.measure()),
        "JBD-SP16S020...");
    ok = FormatCases.same(logger, "100 px", Format.ellipsize(name, 100, FormatCases.measure()), "JBD-SP1...") && ok;
    ok = FormatCases.same(logger, "99 px", Format.ellipsize(name, 99, FormatCases.measure()), "JBD-SP...") && ok;
    return FormatCases.same(logger, "40 px", Format.ellipsize(name, 40, FormatCases.measure()), "J...") && ok;
}

// D27: even when the dots are wider than the space; they measure 30 px here.
(:test)
function ellipsizeGivesDotsAloneWhenNothingElseFits(logger as Logger) as Boolean {
    var name = "JBD-SP16S020-L8S";
    var ok = FormatCases.same(logger, "39 px", Format.ellipsize(name, 39, FormatCases.measure()), "...");
    ok = FormatCases.same(logger, "30 px", Format.ellipsize(name, 30, FormatCases.measure()), "...") && ok;
    ok = FormatCases.same(logger, "29 px", Format.ellipsize(name, 29, FormatCases.measure()), "...") && ok;
    return FormatCases.same(logger, "0 px", Format.ellipsize(name, 0, FormatCases.measure()), "...") && ok;
}

// S6: one decimal, joined by " · ", then " °C"; the inputs are in tenths of a degree (D34).
(:test)
function temperaturesShowOneDecimalJoinedByDots(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "one", Format.temperatures([357] as Array<Number>), "35.7 °C");
    ok = FormatCases.same(logger, "three", Format.temperatures([357, 334, 337] as Array<Number>),
        "35.7 · 33.4 · 33.7 °C") && ok;
    return FormatCases.same(logger, "zero", Format.temperatures([0, 250] as Array<Number>), "0.0 · 25.0 °C") && ok;
}

// S6: below zero, -5.2; the sign stays when the whole degrees are 0.
(:test)
function temperaturesKeepTheSignBelowZero(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "-5.2", Format.temperatures([-52] as Array<Number>), "-5.2 °C");
    ok = FormatCases.same(logger, "-0.5", Format.temperatures([-5] as Array<Number>), "-0.5 °C") && ok;
    return FormatCases.same(logger, "mixed", Format.temperatures([357, -52, -5] as Array<Number>),
        "35.7 · -5.2 · -0.5 °C") && ok;
}

// S6: one decimal; the inputs are in 10 mAh (D2).
(:test)
function capacityShowsAmpHoursWithOneDecimal(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "100.4 / 140.0", Format.capacity(10040, 14000), "100.4 / 140.0 Ah");
    return FormatCases.same(logger, "0.0 / 140.0", Format.capacity(0, 14000), "0.0 / 140.0 Ah") && ok;
}

// The hundredths round to the nearest tenth, half up, as rate rounds (D27).
(:test)
function capacityRoundsToTheNearestTenth(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "100.44", Format.capacity(10044, 14000), "100.4 / 140.0 Ah");
    ok = FormatCases.same(logger, "100.45", Format.capacity(10045, 14000), "100.5 / 140.0 Ah") && ok;
    return FormatCases.same(logger, "139.96", Format.capacity(13996, 13996), "140.0 / 140.0 Ah") && ok;
}

(:test)
function balancingReadsOffWithNoBitSet(logger as Logger) as Boolean {
    return FormatCases.same(logger, "none", Format.balancing(0, 16), "Off");
}

// S6's example: bit 0 is cell 1 (D34), so cells 3 and 5 are bits 2 and 4.
(:test)
function balancingNamesTheCellsOfTheSetBits(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "cells 3 and 5", Format.balancing(0x14, 16), "Cells 3, 5");
    ok = FormatCases.same(logger, "bits 3 and 5", Format.balancing(0x28, 16), "Cells 4, 6") && ok;
    ok = FormatCases.same(logger, "cell 1", Format.balancing(0x01, 16), "Cells 1") && ok;
    return FormatCases.same(logger, "cell 32", Format.balancing(1 << 31, 32), "Cells 32") && ok;
}

// S6: only bits below the cell count count; D34 numbers cells 1 to 32.
(:test)
function balancingIgnoresBitsFromTheCellCountOn(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "bit 16 of 16", Format.balancing(1 << 16, 16), "Off");
    ok = FormatCases.same(logger, "bits 15 and 16 of 16", Format.balancing((1 << 15) | (1 << 16), 16), "Cells 16")
        && ok;
    ok = FormatCases.same(logger, "cells 3 and 5 and bit 20 of 16", Format.balancing(0x14 | (1 << 20), 16),
        "Cells 3, 5") && ok;
    return FormatCases.same(logger, "cell 1 of 40", Format.balancing(0x01, 40), "Cells 1") && ok;
}

(:test)
function onOffReadsOnOrOff(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "on", Format.onOff(true), "On");
    return FormatCases.same(logger, "off", Format.onOff(false), "Off") && ok;
}

(:test)
function signalEndsInDbm(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "-58", Format.signal(-58), "-58 dBm");
    return FormatCases.same(logger, "-100", Format.signal(-100), "-100 dBm") && ok;
}

(:test)
function percentEndsInAPercentSign(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "0", Format.percent(0), "0%");
    ok = FormatCases.same(logger, "8", Format.percent(8), "8%") && ok;
    return FormatCases.same(logger, "100", Format.percent(100), "100%") && ok;
}
