import Toybox.Lang;
import Toybox.Test;

// Expected strings come from S6, D11, D26, and D27, not from the code under test.
(:test)
module FormatCases {
    // Mon 19 October 2026 00:00 UTC.
    const MON = 1792368000;

    function at(hour as Number, minute as Number) as Number {
        return MON + hour * 3600 + minute * 60;
    }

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
function clockReads24HourTimesWithTwoDigitHours(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "00:00", Format.clock(FormatCases.at(0, 0), 0, true), "00:00");
    ok = FormatCases.same(logger, "09:42", Format.clock(FormatCases.at(9, 42), 0, true), "09:42") && ok;
    ok = FormatCases.same(logger, "12:00", Format.clock(FormatCases.at(12, 0), 0, true), "12:00") && ok;
    return FormatCases.same(logger, "21:42", Format.clock(FormatCases.at(21, 42), 0, true), "21:42") && ok;
}

(:test)
function clockReads12HourTimesWithAmOrPm(logger as Logger) as Boolean {
    var ok = FormatCases.same(logger, "00:00", Format.clock(FormatCases.at(0, 0), 0, false), "12:00 AM");
    ok = FormatCases.same(logger, "09:42", Format.clock(FormatCases.at(9, 42), 0, false), "9:42 AM") && ok;
    ok = FormatCases.same(logger, "12:00", Format.clock(FormatCases.at(12, 0), 0, false), "12:00 PM") && ok;
    return FormatCases.same(logger, "21:42", Format.clock(FormatCases.at(21, 42), 0, false), "9:42 PM") && ok;
}

(:test)
function clockAddsTheOffsetAndDropsTheSeconds(logger as Logger) as Boolean {
    // S2's X2: 20:00 + 6136 s is 21:42:16.
    var empty = FormatCases.at(20, 0) + 6136;
    var ok = FormatCases.same(logger, "21:42:16", Format.clock(empty, 0, true), "21:42");
    ok = FormatCases.same(logger, "21:42:16 12 h", Format.clock(empty, 0, false), "9:42 PM") && ok;
    // 02:00 UTC at -5 h is 21:00 the day before.
    var early = FormatCases.at(2, 0);
    ok = FormatCases.same(logger, "02:00 at -5 h", Format.clock(early, -5 * 3600, true), "21:00") && ok;
    ok = FormatCases.same(logger, "02:00 at -5 h 12 h", Format.clock(early, -5 * 3600, false), "9:00 PM") && ok;
    // 20:00 UTC at +5 h 30 min is 01:30 the day after.
    var late = FormatCases.at(20, 0);
    ok = FormatCases.same(logger, "20:00 at +5 h 30 min", Format.clock(late, 19800, true), "01:30") && ok;
    return FormatCases.same(logger, "20:00 at +5 h 30 min 12 h", Format.clock(late, 19800, false), "1:30 AM") && ok;
}

// D27: 2147483647 is 03:14:07 UTC.
(:test)
function clockDoesNotOverflowAtTheLargestNumber(logger as Logger) as Boolean {
    return FormatCases.same(logger, "2147483647 at +1 h", Format.clock(2147483647, 3600, true), "04:14");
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
