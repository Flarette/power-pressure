import Toybox.Lang;
import Toybox.Test;

// The page states of S3 and D28, on the battery of S2's worked example (CycleCases), with a zero time zone offset
// and the 24-hour clock. Expected text comes from S3 and S6, and colors are S1's values, not the code under test's.
(:test)
module ModelCases {
    const NAME = "JBD-SP16S020-L8S";

    // S1's full, muted, and gray columns.
    const GREEN = 0x34C759;
    const GREEN_MUTED = 0x2C6A45;
    const ORANGE = 0xFF9F0A;
    const ORANGE_MUTED = 0x8A5A1C;
    const RED = 0xFF453A;
    const RING_GRAY = 0x4A4A50;
    const BLUE = 0x40C8FF;
    const BLUE_MUTED = 0x3B7D99;
    const VIOLET = 0xBF9BFF;
    const VIOLET_MUTED = 0x7D6CA3;
    const BLUE_GRAY = 0x9AA7B4;
    const WHITE = 0xFFFFFF;
    const WHITE_MUTED = 0xA4A4AA;
    const GRAY = 0x6E6E74;
    const LABEL = 0x9A9AA0;
    const ACTION = 0xD8D8DC;
    const ALERT = 0xFF453A;

    // A reading of S2's battery with no protection bit and both outputs on.
    function reading(voltage as Number, current as Number, remaining as Number, soc as Number) as Reading {
        return new Reading(voltage, current, remaining, CycleCases.NOMINAL, soc, 0, true, true, 0, 0, 0,
            [] as Array<Number>);
    }

    // Pages.page for one saved BMS, whose name the page must not show (R14).
    function onePage(status as Status, reading as Reading or Null, live as Snapshot or Null,
            cycle as Array<Snapshot>, now as Number) as ScreenModel {
        return Pages.page(status, reading, live, cycle, now, 0, true, NAME, 1, 0);
    }

    // Pages.page with nothing saved: no name and no BMS page (D28).
    function noPage(status as Status) as ScreenModel {
        return Pages.page(status, null, null, [] as Array<Snapshot>, CycleCases.MON, 0, true, null, 0, 0);
    }

    // Live with the session's snapshot so far and no earlier cycle.
    function livePage(reading as Reading, live as Snapshot) as ScreenModel {
        return onePage(STATUS_LIVE, reading, live, [] as Array<Snapshot>, live.time);
    }

    function pageFields(model as ScreenModel) as Dictionary<String, Object or Null> {
        return {
            "ringFill" => model.ringFill, "ringColor" => model.ringColor, "name" => model.name, "top" => model.top,
            "liveDot" => model.liveDot, "soc" => model.soc, "socColor" => model.socColor, "center" => model.center,
            "word" => model.word, "wordColor" => model.wordColor, "rest" => model.rest, "join" => model.join,
            "restColor" => model.restColor, "triangle" => model.triangle, "alone" => model.alone,
            "line2" => model.line2, "line2Color" => model.line2Color, "foot" => model.foot,
            "footColor" => model.footColor, "footBold" => model.footBold, "action" => model.action,
            "actionColor" => model.actionColor, "pages" => model.pages, "page" => model.page
        } as Dictionary<String, Object or Null>;
    }

    function glanceFields(model as GlanceModel) as Dictionary<String, Object or Null> {
        return {
            "title" => model.title, "empty" => model.empty, "barFill" => model.barFill, "barColor" => model.barColor,
            "soc" => model.soc, "socColor" => model.socColor, "rate" => model.rate, "triangle" => model.triangle,
            "triangleColor" => model.triangleColor, "line" => model.line, "lineColor" => model.lineColor,
            "age" => model.age
        } as Dictionary<String, Object or Null>;
    }

    // Every field that expected names, by its name in the model.
    function check(logger as Logger, actual as Dictionary<String, Object or Null>,
            expected as Dictionary<String, Object or Null>) as Boolean {
        var names = expected.keys();
        var ok = true;
        for (var i = 0; i < names.size(); i++) {
            var name = names[i] as String;
            if (!actual.hasKey(name)) {
                logger.error(name + ": no such field");
                ok = false;
                continue;
            }
            var want = expected[name];
            var got = actual[name];
            if (want == null ? got != null : !want.equals(got)) {
                logger.error(name + ": expected <" + shown(name, want) + "> got <" + shown(name, got) + ">");
                ok = false;
            }
        }
        return ok;
    }

    function checkPage(logger as Logger, model as ScreenModel, expected as Dictionary<String, Object or Null>)
            as Boolean {
        return check(logger, pageFields(model), expected);
    }

    // Colors in hex, as S1 gives them.
    function shown(name as String, value as Object or Null) as String {
        if (value instanceof Number && name.find("Color") != null) {
            return "0x" + value.format("%06X");
        }
        return value == null ? "null" : value.toString();
    }

    // S3's P3: step 1's live discharge, on one saved BMS.
    function p3() as Dictionary<String, Object or Null> {
        return {
            "name" => null, "pages" => 1, "page" => 0, "center" => null,
            "top" => "Live", "liveDot" => true, "soc" => "37", "socColor" => WHITE,
            "ringFill" => 37, "ringColor" => ORANGE,
            "word" => "Discharging", "wordColor" => VIOLET, "join" => " · ", "rest" => "197 W", "restColor" => WHITE,
            "triangle" => TRIANGLE_DOWN, "alone" => false,
            "line2" => "6 h 7 min left", "line2Color" => WHITE,
            "foot" => "26.08 V · 7.54 A", "footColor" => LABEL, "footBold" => false, "action" => null
        } as Dictionary<String, Object or Null>;
    }

    // S3's P10: step 1's estimate just after its session.
    function p10() as Dictionary<String, Object or Null> {
        return {
            "name" => null, "pages" => 1, "center" => null,
            "top" => "Updated just now", "liveDot" => false, "soc" => "37", "socColor" => WHITE,
            "ringFill" => 37, "ringColor" => ORANGE,
            "word" => "Discharging", "wordColor" => VIOLET, "join" => " · ", "rest" => "197 W", "restColor" => WHITE,
            "triangle" => TRIANGLE_DOWN, "alone" => false,
            "line2" => "6 h 7 min left", "line2Color" => WHITE,
            "foot" => "Connection lost", "footColor" => LABEL, "footBold" => false,
            "action" => "Tap to reconnect", "actionColor" => ACTION
        } as Dictionary<String, Object or Null>;
    }

    // A saved BMS with no snapshot yet (D28).
    function noData() as Dictionary<String, Object or Null> {
        return {
            "name" => null, "pages" => 1, "ringFill" => 0, "top" => null, "liveDot" => false,
            "soc" => null, "center" => "No data yet", "word" => null, "rest" => null, "triangle" => TRIANGLE_NONE,
            "line2" => null
        } as Dictionary<String, Object or Null>;
    }
}

(:test)
function s3P1ShowsNoBmsYetWhileScanningWithNothingSaved(logger as Logger) as Boolean {
    return ModelCases.checkPage(logger, ModelCases.noPage(STATUS_SCANNING), {
        "name" => null, "pages" => 0, "ringFill" => 0, "top" => null, "liveDot" => false,
        "soc" => null, "center" => "No BMS yet", "word" => null, "rest" => null, "triangle" => TRIANGLE_NONE,
        "line2" => null, "foot" => "Scanning...", "footColor" => ModelCases.LABEL, "footBold" => false,
        "action" => null
    } as Dictionary<String, Object or Null>);
}

(:test)
function s3P2ShowsNoBmsFoundOverPressStartAfterAnEmptyScan(logger as Logger) as Boolean {
    return ModelCases.checkPage(logger, ModelCases.noPage(STATUS_NONE_FOUND), {
        "name" => null, "pages" => 0, "ringFill" => 0, "top" => null, "liveDot" => false,
        "soc" => null, "center" => "No BMS found", "word" => null, "rest" => null, "triangle" => TRIANGLE_NONE,
        "line2" => null, "foot" => null, "action" => "Press START to scan", "actionColor" => ModelCases.ACTION
    } as Dictionary<String, Object or Null>);
}

// R4: the prior cycle is empty, so the time left exists only with the session's snapshot appended.
(:test)
function s3P3ShowsALiveDischarge(logger as Logger) as Boolean {
    var model = ModelCases.livePage(ModelCases.reading(2608, -754, 4612, 37), CycleCases.a());
    return ModelCases.checkPage(logger, model, ModelCases.p3());
}

// Step 7's cycle [D] is still stored; the charging snapshot E starts a new one (R20).
(:test)
function s3P4ShowsALiveCharge(logger as Logger) as Boolean {
    var e = CycleCases.e();
    var model = ModelCases.onePage(STATUS_LIVE, ModelCases.reading(2740, 2000, 7500, 60), e,
        CycleCases.cycleAfter(4), e.time);
    return ModelCases.checkPage(logger, model, {
        "name" => null, "pages" => 1, "center" => null,
        "top" => "Live", "liveDot" => true, "soc" => "60", "socColor" => ModelCases.WHITE,
        "ringFill" => 60, "ringColor" => ModelCases.GREEN,
        "word" => "Charging", "wordColor" => ModelCases.BLUE, "join" => " · ", "rest" => "548 W",
        "restColor" => ModelCases.WHITE, "triangle" => TRIANGLE_UP, "alone" => false,
        "line2" => "Full in 2 h 30 min", "line2Color" => ModelCases.WHITE,
        "foot" => "27.40 V · 20.00 A", "footColor" => ModelCases.LABEL, "footBold" => false, "action" => null
    } as Dictionary<String, Object or Null>);
}

// R18 and R27
(:test)
function s3P5ShowsLiveFullAlone(logger as Logger) as Boolean {
    var live = CycleCases.snapshot(CycleCases.at(0, 9, 0), 12500, 100, 14, 2840);
    var model = ModelCases.livePage(ModelCases.reading(2840, 14, 12500, 100), live);
    return ModelCases.checkPage(logger, model, {
        "name" => null, "pages" => 1, "center" => null,
        "top" => "Live", "liveDot" => true, "soc" => "100", "socColor" => ModelCases.WHITE,
        "ringFill" => 100, "ringColor" => ModelCases.GREEN,
        "word" => "Full", "wordColor" => ModelCases.BLUE, "alone" => true, "rest" => null,
        "triangle" => TRIANGLE_NONE, "line2" => null,
        "foot" => "28.40 V · 0.14 A", "footColor" => ModelCases.LABEL, "footBold" => false, "action" => null
    } as Dictionary<String, Object or Null>);
}

// R19 and R27
(:test)
function s3P6ShowsLiveDisconnectedAlone(logger as Logger) as Boolean {
    var live = CycleCases.snapshot(CycleCases.at(0, 9, 0), 8000, 64, 0, 2640);
    var model = ModelCases.livePage(ModelCases.reading(2640, 0, 8000, 64), live);
    return ModelCases.checkPage(logger, model, {
        "name" => null, "pages" => 1, "center" => null,
        "top" => "Live", "liveDot" => true, "soc" => "64", "socColor" => ModelCases.WHITE,
        "ringFill" => 64, "ringColor" => ModelCases.GREEN,
        "word" => "Disconnected", "wordColor" => ModelCases.BLUE_GRAY, "alone" => true, "rest" => null,
        "triangle" => TRIANGLE_NONE, "line2" => null,
        "foot" => "26.40 V · 0.00 A", "footColor" => ModelCases.LABEL, "footBold" => false, "action" => null
    } as Dictionary<String, Object or Null>);
}

(:test)
function s3P7ShowsALiveDischargeInTheRedZone(logger as Logger) as Boolean {
    var model = ModelCases.livePage(ModelCases.reading(2560, -880, 1500, 12), CycleCases.l());
    return ModelCases.checkPage(logger, model, {
        "name" => null, "pages" => 1, "center" => null,
        "top" => "Live", "liveDot" => true, "soc" => "12", "socColor" => ModelCases.WHITE,
        "ringFill" => 12, "ringColor" => ModelCases.RED,
        "word" => "Discharging", "wordColor" => ModelCases.VIOLET, "join" => " · ", "rest" => "225 W",
        "restColor" => ModelCases.WHITE, "triangle" => TRIANGLE_DOWN, "alone" => false,
        "line2" => "1 h 42 min left", "line2Color" => ModelCases.WHITE,
        "foot" => "25.60 V · 8.80 A", "footColor" => ModelCases.LABEL, "footBold" => false, "action" => null
    } as Dictionary<String, Object or Null>);
}

(:test)
function s3P8ShowsAFreshEstimateWhenNotFound(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_NOT_FOUND, null, null, CycleCases.cycleAfter(1), CycleCases.at(0, 9, 22));
    return ModelCases.checkPage(logger, model, {
        "name" => null, "pages" => 1, "center" => null,
        "top" => "Updated 20 min ago", "liveDot" => false, "soc" => "35", "socColor" => ModelCases.WHITE,
        "ringFill" => 35, "ringColor" => ModelCases.ORANGE,
        "word" => "Discharging", "wordColor" => ModelCases.VIOLET, "join" => " · ", "rest" => "197 W",
        "restColor" => ModelCases.WHITE, "triangle" => TRIANGLE_DOWN, "alone" => false,
        "line2" => "5 h 47 min left", "line2Color" => ModelCases.WHITE,
        "foot" => "BMS not found", "footColor" => ModelCases.LABEL, "footBold" => false,
        "action" => "Tap to reconnect", "actionColor" => ModelCases.ACTION
    } as Dictionary<String, Object or Null>);
}

(:test)
function s3P9ShowsAMutedEstimateWhileConnecting(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_CONNECTING, null, null, CycleCases.cycleAfter(1), CycleCases.at(0, 11, 2));
    return ModelCases.checkPage(logger, model, {
        "name" => null, "pages" => 1, "center" => null,
        "top" => "Updated 2 h ago", "liveDot" => false, "soc" => "25", "socColor" => ModelCases.WHITE_MUTED,
        "ringFill" => 25, "ringColor" => ModelCases.ORANGE_MUTED,
        "word" => "Discharging", "wordColor" => ModelCases.VIOLET_MUTED, "join" => " · ", "rest" => "197 W",
        "restColor" => ModelCases.WHITE_MUTED, "triangle" => TRIANGLE_DOWN, "alone" => false,
        "line2" => "4 h 7 min left", "line2Color" => ModelCases.WHITE_MUTED,
        "foot" => "Connecting...", "footColor" => ModelCases.LABEL, "footBold" => false, "action" => null
    } as Dictionary<String, Object or Null>);
}

// 10 s after A, its time left still rounds to 6 h 7 min.
(:test)
function s3P10ShowsTheEstimateJustAfterALostSession(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_LOST, null, null, CycleCases.cycleAfter(1), CycleCases.a().time + 10);
    return ModelCases.checkPage(logger, model, ModelCases.p10());
}

// R21: the charge projection reached full at 14:30.
(:test)
function s3P11ShowsAProjectedFullMutedAndAlone(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_NOT_FOUND, null, null, CycleCases.cycleAfter(5), CycleCases.at(1, 20, 0));
    return ModelCases.checkPage(logger, model, {
        "name" => null, "pages" => 1, "center" => null,
        "top" => "Updated 8 h ago", "liveDot" => false, "soc" => "100", "socColor" => ModelCases.WHITE_MUTED,
        "ringFill" => 100, "ringColor" => ModelCases.GREEN_MUTED,
        "word" => "Full", "wordColor" => ModelCases.BLUE_MUTED, "alone" => true, "rest" => null,
        "triangle" => TRIANGLE_NONE, "line2" => null,
        "foot" => "BMS not found", "footColor" => ModelCases.LABEL, "footBold" => false,
        "action" => "Tap to reconnect", "actionColor" => ModelCases.ACTION
    } as Dictionary<String, Object or Null>);
}

// R17: X2 ran out at 21:42.
(:test)
function s3P12ShowsTheProjectedEmptyTimeInGray(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_NOT_FOUND, null, null, [CycleCases.l()] as Array<Snapshot>,
        CycleCases.at(0, 23, 0));
    return ModelCases.checkPage(logger, model, {
        "name" => null, "pages" => 1, "center" => null,
        "top" => "Last seen 3 h ago", "liveDot" => false, "soc" => "12", "socColor" => ModelCases.GRAY,
        "ringFill" => 12, "ringColor" => ModelCases.RING_GRAY,
        "word" => "Discharging", "wordColor" => ModelCases.GRAY, "join" => " at ", "rest" => "20:00",
        "restColor" => ModelCases.GRAY, "triangle" => TRIANGLE_NONE, "alone" => false,
        "line2" => "Projected empty at 21:42", "line2Color" => ModelCases.GRAY,
        "foot" => "BMS not found", "footColor" => ModelCases.LABEL, "footBold" => false,
        "action" => "Tap to reconnect", "actionColor" => ModelCases.ACTION
    } as Dictionary<String, Object or Null>);
}

// R17: 12 h 1 min after E.
(:test)
function s3P13ShowsNoEstimateAfter12hInGray(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_NOT_FOUND, null, null, CycleCases.cycleAfter(5), CycleCases.at(2, 0, 1));
    return ModelCases.checkPage(logger, model, {
        "name" => null, "pages" => 1, "center" => null,
        "top" => "Last seen 12 h ago", "liveDot" => false, "soc" => "60", "socColor" => ModelCases.GRAY,
        "ringFill" => 60, "ringColor" => ModelCases.RING_GRAY,
        "word" => "Charging", "wordColor" => ModelCases.GRAY, "join" => " at ", "rest" => "12:00",
        "restColor" => ModelCases.GRAY, "triangle" => TRIANGLE_NONE, "alone" => false,
        "line2" => "No estimate after 12 h", "line2Color" => ModelCases.GRAY,
        "foot" => "BMS not found", "footColor" => ModelCases.LABEL, "footBold" => false,
        "action" => "Tap to reconnect", "actionColor" => ModelCases.ACTION
    } as Dictionary<String, Object or Null>);
}

// R16: protection bit 1 with the discharge output off.
(:test)
function s3P14ShowsAProtectionAndTheOutputOffWhileLive(logger as Logger) as Boolean {
    var live = CycleCases.snapshot(CycleCases.at(0, 9, 0), 250, 2, 0, 2510);
    var reading = new Reading(2510, 0, 250, CycleCases.NOMINAL, 2, 0x02, true, false, 0, 0, 0, [] as Array<Number>);
    return ModelCases.checkPage(logger, ModelCases.livePage(reading, live), {
        "name" => null, "pages" => 1, "center" => null,
        "top" => "Live", "liveDot" => true, "soc" => "2", "socColor" => ModelCases.WHITE,
        "ringFill" => 2, "ringColor" => ModelCases.RED,
        "word" => "Disconnected", "wordColor" => ModelCases.BLUE_GRAY, "alone" => true, "rest" => null,
        "triangle" => TRIANGLE_NONE, "line2" => null,
        "foot" => "Cell undervoltage", "footColor" => ModelCases.ALERT, "footBold" => true,
        "action" => "Discharge off", "actionColor" => ModelCases.LABEL
    } as Dictionary<String, Object or Null>);
}

// R14
(:test)
function s3P15NamesTheBmsWithTwoSaved(logger as Logger) as Boolean {
    var a = CycleCases.a();
    var model = Pages.page(STATUS_LIVE, ModelCases.reading(2608, -754, 4612, 37), a, [] as Array<Snapshot>, a.time, 0,
        true, ModelCases.NAME, 2, 0);
    var expected = ModelCases.p3();
    expected.put("name", ModelCases.NAME);
    expected.put("pages", 2);
    return ModelCases.checkPage(logger, model, expected);
}

// S3's protection labels, by the lowest set bit. Bit 12 is set in every case, so it names only its own.
(:test)
function pageNamesTheLowestSetProtectionBit(logger as Logger) as Boolean {
    var labels = ["Cell overvoltage", "Cell undervoltage", "Pack overvoltage", "Pack undervoltage", "Charge overheat",
        "Charge too cold", "Discharge overheat", "Discharge too cold", "Charge overcurrent", "Discharge overcurrent",
        "Short circuit", "BMS chip error", "Outputs locked"] as Array<String>;
    var live = CycleCases.snapshot(CycleCases.at(0, 9, 0), 8000, 64, 0, 2640);
    var ok = true;
    for (var bit = 0; bit < labels.size(); bit++) {
        var reading = new Reading(2640, 0, 8000, CycleCases.NOMINAL, 64, (1 << bit) | (1 << 12), true, true, 0, 0, 0,
            [] as Array<Number>);
        var model = ModelCases.livePage(reading, live);
        if (!labels[bit].equals(model.foot) || model.footColor != ModelCases.ALERT || !model.footBold
                || model.action != null) {
            logger.error("bit " + bit + ": got <" + model.foot + "> in 0x" + model.footColor.format("%06X")
                + (model.footBold ? " bold" : "") + " over <" + model.action + ">");
            ok = false;
        }
    }
    return ok;
}

// D28
(:test)
function pageShowsNoDataYetForASavedBmsWithNoSnapshotWhileConnecting(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_CONNECTING, null, null, [] as Array<Snapshot>, CycleCases.MON);
    var expected = ModelCases.noData();
    expected.put("foot", "Connecting...");
    expected.put("footColor", ModelCases.LABEL);
    expected.put("action", null);
    return ModelCases.checkPage(logger, model, expected);
}

// D28
(:test)
function pageShowsNoDataYetForASavedBmsWithNoSnapshotWhenNotFound(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_NOT_FOUND, null, null, [] as Array<Snapshot>, CycleCases.MON);
    var expected = ModelCases.noData();
    expected.put("foot", "BMS not found");
    expected.put("footColor", ModelCases.LABEL);
    expected.put("action", "Tap to reconnect");
    expected.put("actionColor", ModelCases.ACTION);
    return ModelCases.checkPage(logger, model, expected);
}

// D28 and R27: X4 runs out with the cap, and Disconnected stays alone.
(:test)
function pageShowsACappedDisconnectedAloneInGray(logger as Logger) as Boolean {
    var m = CycleCases.snapshot(CycleCases.at(0, 9, 0), 8000, 64, 20, 2650);
    var model = ModelCases.onePage(STATUS_NOT_FOUND, null, null, [m] as Array<Snapshot>, m.time + 12 * 3600 + 60);
    return ModelCases.checkPage(logger, model, {
        "name" => null, "pages" => 1, "center" => null,
        "top" => "Last seen 12 h ago", "liveDot" => false, "soc" => "64", "socColor" => ModelCases.GRAY,
        "ringFill" => 64, "ringColor" => ModelCases.RING_GRAY,
        "word" => "Disconnected", "wordColor" => ModelCases.GRAY, "alone" => true, "rest" => null,
        "triangle" => TRIANGLE_NONE, "line2" => "No estimate after 12 h", "line2Color" => ModelCases.GRAY,
        "foot" => "BMS not found", "footColor" => ModelCases.LABEL, "footBold" => false,
        "action" => "Tap to reconnect", "actionColor" => ModelCases.ACTION
    } as Dictionary<String, Object or Null>);
}

// S3 and D28: with no protection bit, the switched-off output is the foot, in bold ALERT, and there's no action.
(:test)
function pageShowsAnOutputOffAloneAsABoldAlert(logger as Logger) as Boolean {
    // [chargeOn, dischargeOn, foot]
    var cases = [
        [true, false, "Discharge off"],
        [false, true, "Charge off"],
        [false, false, "Outputs off"]
    ] as Array<[Boolean, Boolean, String]>;
    var live = CycleCases.snapshot(CycleCases.at(0, 9, 0), 8000, 64, 0, 2640);
    var ok = true;
    for (var i = 0; i < cases.size(); i++) {
        var row = cases[i];
        var model = ModelCases.livePage(new Reading(2640, 0, 8000, CycleCases.NOMINAL, 64, 0, row[0], row[1], 0, 0, 0,
            [] as Array<Number>), live);
        if (!ModelCases.checkPage(logger, model, {
            "foot" => row[2], "footColor" => ModelCases.ALERT, "footBold" => true, "action" => null
        } as Dictionary<String, Object or Null>)) {
            logger.error("for " + row[2]);
            ok = false;
        }
    }
    return ok;
}

// D28: the session's snapshot counts whatever the status, so a lost session that the stored cycle lacks still shows.
(:test)
function pageKeepsTheLiveSnapshotAfterTheConnectionIsLost(logger as Logger) as Boolean {
    var a = CycleCases.a();
    var model = ModelCases.onePage(STATUS_LOST, null, a, [] as Array<Snapshot>, a.time + 10);
    return ModelCases.checkPage(logger, model, ModelCases.p10());
}

// R4 and D16 with sources that disagree: the reading charges at 2.00 A while the session's mean is -210, and the
// cycle [A, B] projects -252.1 (S2's step 4), against B's -210 alone.
(:test)
function pageTakesEachLiveValueFromItsSource(logger as Logger) as Boolean {
    var a = new Snapshot(0, 4612, 12500, 37, -754, 2608, STATE_DISCHARGING);
    var b = new Snapshot(14280, 3612, 12500, 29, -210, 2595, STATE_DISCHARGING);
    var reading = new Reading(2595, 200, 3612, 12500, 29, 0, true, true, 0, 0, 0, [] as Array<Number>);
    var model = Pages.page(STATUS_LIVE, reading, b, [a] as Array<Snapshot>, 14280, 0, true, null, 1, 0);
    return ModelCases.checkPage(logger, model, {
        // Not Charging, from the reading's +200.
        "word" => "Discharging", "triangle" => TRIANGLE_DOWN,
        // 2.00 A at 25.95 V, not the estimate's 65 W.
        "rest" => "52 W",
        // 51579 s from the cycle's slope, not 17 h 12 min from B's mean current.
        "line2" => "14 h 20 min left",
        "soc" => "29"
    } as Dictionary<String, Object or Null>);
}

// R4: the SoC is the reading's 37 even 1 h after the session's snapshot, when the cycle projects 31.
(:test)
function pageTakesTheLiveSocFromTheReading(logger as Logger) as Boolean {
    var a = CycleCases.a();
    var model = ModelCases.onePage(STATUS_LIVE, ModelCases.reading(2608, -754, 4612, 37), a, [] as Array<Snapshot>,
        a.time + 3600);
    return ModelCases.checkPage(logger, model, {
        "soc" => "37", "ringFill" => 37
    } as Dictionary<String, Object or Null>);
}
