import Toybox.Lang;
import Toybox.Test;

// The main page, Details, and list states of S3 and D28, on the battery of S2's worked example (CycleCases). Expected
// text comes from S3 and S6, and colors are S1's values, not the code under test's.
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
    const ALERT = 0xFF453A;
    const DOT_LIVE = 0x34C759;
    const DOT_TRYING = 0xFF9F0A;
    const DOT_LOST = 0xFF453A;

    // A reading of S2's battery with no protection bit and both outputs on.
    function reading(voltage as Number, current as Number, remaining as Number, soc as Number) as Reading {
        return new Reading(voltage, current, remaining, CycleCases.NOMINAL, soc, 0, true, true, 0, 0, 0,
            [] as Array<Number>);
    }

    // Step 1's reading, which P2 shows.
    function readingA() as Reading {
        return reading(2608, -754, 4612, 37);
    }

    // Pages.page for one chosen BMS, whose name the page must not show (R14).
    function onePage(status as Status, reading as Reading or Null, live as Snapshot or Null,
            cycle as Array<Snapshot>, now as Number) as ScreenModel {
        return Pages.page(status, reading, live, cycle, now, null);
    }

    // The session's reading and snapshot so far, with no earlier cycle, at the snapshot's time.
    function livePage(status as Status, reading as Reading, live as Snapshot) as ScreenModel {
        return onePage(status, reading, live, [] as Array<Snapshot>, live.time);
    }

    // A chosen BMS with no snapshot and no reading (R38).
    function noDataPage(status as Status) as ScreenModel {
        return onePage(status, null, null, [] as Array<Snapshot>, CycleCases.MON);
    }

    function pageFields(model as ScreenModel) as Dictionary<String, Object or Null> {
        return {
            "connecting" => model.connecting, "ringFill" => model.ringFill, "ringColor" => model.ringColor,
            "name" => model.name, "dot" => model.dot, "top" => model.top, "soc" => model.soc,
            "socColor" => model.socColor, "word" => model.word, "wordColor" => model.wordColor, "rest" => model.rest,
            "restColor" => model.restColor, "triangle" => model.triangle, "alone" => model.alone,
            "line2" => model.line2, "line2Color" => model.line2Color, "foot" => model.foot,
            "footColor" => model.footColor, "footBold" => model.footBold, "action" => model.action,
            "actionColor" => model.actionColor, "page" => model.page
        } as Dictionary<String, Object or Null>;
    }

    function detailsFields(model as DetailsModel) as Dictionary<String, Object or Null> {
        return {
            "connecting" => model.connecting, "ringFill" => model.ringFill, "ringColor" => model.ringColor,
            "dot" => model.dot, "top" => model.top, "temperatures" => model.temperatures,
            "capacity" => model.capacity, "cycles" => model.cycles, "balancing" => model.balancing,
            "charge" => model.charge, "discharge" => model.discharge, "valueColor" => model.valueColor
        } as Dictionary<String, Object or Null>;
    }

    // The rows by count; ListCases checks each one.
    function listFields(model as ListModel) as Dictionary<String, Object or Null> {
        return {
            "rows" => model.rows.size(), "empty" => model.empty, "emptyColor" => model.emptyColor,
            "empty2" => model.empty2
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

    // S3: every main page has page 0.
    function checkPage(logger as Logger, model as ScreenModel, expected as Dictionary<String, Object or Null>)
            as Boolean {
        expected.put("page", 0);
        return check(logger, pageFields(model), expected);
    }

    function checkDetails(logger as Logger, model as DetailsModel, expected as Dictionary<String, Object or Null>)
            as Boolean {
        return check(logger, detailsFields(model), expected);
    }

    // Colors in hex, as S1 gives them.
    function shown(name as String, value as Object or Null) as String {
        if (value instanceof Number && (name.find("Color") != null || name.equals("dot"))) {
            return "0x" + value.format("%06X");
        }
        return value == null ? "null" : value.toString();
    }

    // S3's P2: step 1's reading, live, on one chosen BMS.
    function p2() as Dictionary<String, Object or Null> {
        return {
            "connecting" => false, "name" => null,
            "dot" => DOT_LIVE, "top" => "Live", "soc" => "37", "socColor" => WHITE,
            "ringFill" => 37, "ringColor" => GREEN,
            "word" => "Discharging", "wordColor" => VIOLET, "rest" => "197 W", "restColor" => WHITE,
            "triangle" => TRIANGLE_DOWN, "alone" => false,
            "line2" => "6 h 7 min left", "line2Color" => WHITE,
            "foot" => "26.08 V · 7.54 A", "footColor" => LABEL, "footBold" => false, "action" => null
        } as Dictionary<String, Object or Null>;
    }

    // S3's P10: step 2's estimate, from the stored cycle [A], with the BMS out of reach.
    function p10() as Dictionary<String, Object or Null> {
        return {
            "connecting" => false, "name" => null,
            "dot" => DOT_LOST, "top" => "Updated 20 min ago", "soc" => "35", "socColor" => WHITE,
            "ringFill" => 35, "ringColor" => GREEN,
            "word" => "Discharging", "wordColor" => VIOLET, "rest" => "197 W", "restColor" => WHITE,
            "triangle" => TRIANGLE_DOWN, "alone" => false,
            "line2" => "5 h 47 min left", "line2Color" => WHITE,
            "foot" => null, "action" => null
        } as Dictionary<String, Object or Null>;
    }

    // R38: Connecting... and nothing else; D39 adds the dot and STUCK's lines.
    function connecting() as Dictionary<String, Object or Null> {
        return {
            "connecting" => true, "name" => null, "dot" => null, "top" => null, "soc" => null, "ringFill" => 0,
            "word" => null, "rest" => null, "triangle" => TRIANGLE_NONE, "alone" => false, "line2" => null,
            "foot" => null, "action" => null
        } as Dictionary<String, Object or Null>;
    }

    // An estimate that stopped at 12 h (R17, D36): gray, its word alone, and nothing that changes.
    function stopped(soc as Number, word as String) as Dictionary<String, Object or Null> {
        return {
            "connecting" => false, "name" => null, "dot" => DOT_LOST, "top" => "Last seen 12 h ago",
            "soc" => soc.toString(), "socColor" => GRAY, "ringFill" => soc,
            "word" => word, "wordColor" => GRAY, "alone" => true, "rest" => null,
            "triangle" => TRIANGLE_NONE, "line2" => null, "foot" => null, "action" => null
        } as Dictionary<String, Object or Null>;
    }
}

// The Details page of S3: E1's battery is not S2's.
(:test)
module DetailsCases {
    const TEMPERATURES = [357, 334, 337] as Array<Number>;

    // E1's reading, discharging at 5.00 A, which S3 doesn't name.
    function reading(balancing as Number, temperatures as Array<Number>, chargeOn as Boolean) as Reading {
        return new Reading(2650, -500, 10040, 14000, 80, 0, chargeOn, true, 16, balancing, 8, temperatures);
    }

    // Pages.details with E1's session snapshot whenever there's a reading.
    function details(status as Status, reading as Reading or Null) as DetailsModel {
        var now = CycleCases.at(0, 9, 0);
        var live = reading == null ? null : new Snapshot(now, 10040, 14000, 80, -500, 2650, STATE_DISCHARGING);
        return Pages.details(status, reading, live, [] as Array<Snapshot>, now);
    }

    // S3's E1.
    function e1() as Dictionary<String, Object or Null> {
        return {
            "connecting" => false, "dot" => ModelCases.DOT_LIVE, "top" => "Live",
            "ringFill" => 80, "ringColor" => ModelCases.GREEN,
            "temperatures" => "35.7 · 33.4 · 33.7 °C", "capacity" => "100.4 / 140.0 Ah", "cycles" => "16",
            "balancing" => "Off", "charge" => "On", "discharge" => "On", "valueColor" => ModelCases.WHITE
        } as Dictionary<String, Object or Null>;
    }

    // R38: Connecting... and nothing else; D39 adds the dot.
    function connecting(dot as Number or Null) as Dictionary<String, Object or Null> {
        return {
            "connecting" => true, "dot" => dot, "top" => null, "ringFill" => 0, "temperatures" => null,
            "capacity" => null, "cycles" => null, "balancing" => null, "charge" => null, "discharge" => null
        } as Dictionary<String, Object or Null>;
    }
}

(:test)
module ListCases {
    function checkList(logger as Logger, model as ListModel, expected as Dictionary<String, Object or Null>)
            as Boolean {
        return ModelCases.check(logger, ModelCases.listFields(model), expected);
    }

    function checkRow(logger as Logger, row as ListRow, name as String, signal as String, current as Boolean)
            as Boolean {
        return ModelCases.check(logger, {"name" => row.name, "signal" => row.signal, "current" => row.current}
            as Dictionary<String, Object or Null>, {"name" => name, "signal" => signal, "current" => current}
            as Dictionary<String, Object or Null>);
    }
}

(:test)
function s3P1ShowsOnlyConnectingWithNoData(logger as Logger) as Boolean {
    return ModelCases.checkPage(logger, ModelCases.noDataPage(STATUS_TRYING), ModelCases.connecting());
}

// R4: the prior cycle is empty, so the time left exists only with the session's snapshot appended.
(:test)
function s3P2ShowsALiveDischarge(logger as Logger) as Boolean {
    var model = ModelCases.livePage(STATUS_LIVE, ModelCases.readingA(), CycleCases.a());
    return ModelCases.checkPage(logger, model, ModelCases.p2());
}

// Step 7's cycle [D] is still stored; the charging snapshot E starts a new one (R20).
(:test)
function s3P3ShowsALiveCharge(logger as Logger) as Boolean {
    var e = CycleCases.e();
    var model = ModelCases.onePage(STATUS_LIVE, ModelCases.reading(2740, 2000, 7500, 60), e,
        CycleCases.cycleAfter(4), e.time);
    return ModelCases.checkPage(logger, model, {
        "connecting" => false, "name" => null,
        "dot" => ModelCases.DOT_LIVE, "top" => "Live", "soc" => "60", "socColor" => ModelCases.WHITE,
        "ringFill" => 60, "ringColor" => ModelCases.GREEN,
        "word" => "Charging", "wordColor" => ModelCases.BLUE, "rest" => "548 W", "restColor" => ModelCases.WHITE,
        "triangle" => TRIANGLE_UP, "alone" => false,
        "line2" => "Full in 2 h 30 min", "line2Color" => ModelCases.WHITE,
        "foot" => "27.40 V · 20.00 A", "footColor" => ModelCases.LABEL, "footBold" => false, "action" => null
    } as Dictionary<String, Object or Null>);
}

// R18 and R27
(:test)
function s3P4ShowsLiveFullAlone(logger as Logger) as Boolean {
    var live = CycleCases.snapshot(CycleCases.at(0, 9, 0), 12500, 100, 14, 2840);
    var model = ModelCases.livePage(STATUS_LIVE, ModelCases.reading(2840, 14, 12500, 100), live);
    return ModelCases.checkPage(logger, model, {
        "connecting" => false, "name" => null,
        "dot" => ModelCases.DOT_LIVE, "top" => "Live", "soc" => "100", "socColor" => ModelCases.WHITE,
        "ringFill" => 100, "ringColor" => ModelCases.GREEN,
        "word" => "Full", "wordColor" => ModelCases.BLUE, "alone" => true, "rest" => null,
        "triangle" => TRIANGLE_NONE, "line2" => null,
        "foot" => "28.40 V · 0.14 A", "footColor" => ModelCases.LABEL, "footBold" => false, "action" => null
    } as Dictionary<String, Object or Null>);
}

// R19 and R27
(:test)
function s3P5ShowsLiveDisconnectedAlone(logger as Logger) as Boolean {
    var live = CycleCases.snapshot(CycleCases.at(0, 9, 0), 8000, 64, 0, 2640);
    var model = ModelCases.livePage(STATUS_LIVE, ModelCases.reading(2640, 0, 8000, 64), live);
    return ModelCases.checkPage(logger, model, {
        "connecting" => false, "name" => null,
        "dot" => ModelCases.DOT_LIVE, "top" => "Live", "soc" => "64", "socColor" => ModelCases.WHITE,
        "ringFill" => 64, "ringColor" => ModelCases.GREEN,
        "word" => "Disconnected", "wordColor" => ModelCases.BLUE_GRAY, "alone" => true, "rest" => null,
        "triangle" => TRIANGLE_NONE, "line2" => null,
        "foot" => "26.40 V · 0.00 A", "footColor" => ModelCases.LABEL, "footBold" => false, "action" => null
    } as Dictionary<String, Object or Null>);
}

// R10: SoC 8 is red. 1000 at 880 is 4091 s.
(:test)
function s3P6ShowsALiveDischargeInTheRedZone(logger as Logger) as Boolean {
    var live = CycleCases.snapshot(CycleCases.at(0, 9, 0), 1000, 8, -880, 2560);
    var model = ModelCases.livePage(STATUS_LIVE, ModelCases.reading(2560, -880, 1000, 8), live);
    return ModelCases.checkPage(logger, model, {
        "connecting" => false, "name" => null,
        "dot" => ModelCases.DOT_LIVE, "top" => "Live", "soc" => "8", "socColor" => ModelCases.WHITE,
        "ringFill" => 8, "ringColor" => ModelCases.RED,
        "word" => "Discharging", "wordColor" => ModelCases.VIOLET, "rest" => "225 W",
        "restColor" => ModelCases.WHITE, "triangle" => TRIANGLE_DOWN, "alone" => false,
        "line2" => "1 h 8 min left", "line2Color" => ModelCases.WHITE,
        "foot" => "25.60 V · 8.80 A", "footColor" => ModelCases.LABEL, "footBold" => false, "action" => null
    } as Dictionary<String, Object or Null>);
}

// R35: 2 replies missed; 10 min on, every value, the time left included, stays on the latest reading.
(:test)
function s3P7ShowsTheFrozenReadingWhileTrying(logger as Logger) as Boolean {
    var a = CycleCases.a();
    var model = ModelCases.onePage(STATUS_TRYING, ModelCases.readingA(), a, [] as Array<Snapshot>, a.time + 600);
    var expected = ModelCases.p2();
    expected.put("dot", ModelCases.DOT_TRYING);
    return ModelCases.checkPage(logger, model, expected);
}

// R35: a drop not back after 10 s of trying; 10 min on, every value stays on the latest reading.
(:test)
function s3P8ShowsTheFrozenReadingWhenLost(logger as Logger) as Boolean {
    var a = CycleCases.a();
    var model = ModelCases.onePage(STATUS_LOST, ModelCases.readingA(), a, [] as Array<Snapshot>, a.time + 600);
    var expected = ModelCases.p2();
    expected.put("dot", ModelCases.DOT_LOST);
    return ModelCases.checkPage(logger, model, expected);
}

(:test)
function s3P9ShowsAMutedEstimateWhileTrying(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_TRYING, null, null, CycleCases.cycleAfter(1), CycleCases.at(0, 11, 2));
    return ModelCases.checkPage(logger, model, {
        "connecting" => false, "name" => null,
        "dot" => ModelCases.DOT_TRYING, "top" => "Updated 2 h ago", "soc" => "25",
        "socColor" => ModelCases.WHITE_MUTED, "ringFill" => 25, "ringColor" => ModelCases.ORANGE_MUTED,
        "word" => "Discharging", "wordColor" => ModelCases.VIOLET_MUTED, "rest" => "197 W",
        "restColor" => ModelCases.WHITE_MUTED, "triangle" => TRIANGLE_DOWN, "alone" => false,
        "line2" => "4 h 7 min left", "line2Color" => ModelCases.WHITE_MUTED, "foot" => null, "action" => null
    } as Dictionary<String, Object or Null>);
}

(:test)
function s3P10ShowsAFreshEstimateWhenLost(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_LOST, null, null, CycleCases.cycleAfter(1), CycleCases.at(0, 9, 22));
    return ModelCases.checkPage(logger, model, ModelCases.p10());
}

// R21: the charge projection reached full at 14:30.
(:test)
function s3P11ShowsAProjectedFullMutedAndAlone(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_LOST, null, null, CycleCases.cycleAfter(5), CycleCases.at(1, 20, 0));
    return ModelCases.checkPage(logger, model, {
        "connecting" => false, "name" => null,
        "dot" => ModelCases.DOT_LOST, "top" => "Updated 8 h ago", "soc" => "100",
        "socColor" => ModelCases.WHITE_MUTED, "ringFill" => 100, "ringColor" => ModelCases.GREEN_MUTED,
        "word" => "Full", "wordColor" => ModelCases.BLUE_MUTED, "alone" => true, "rest" => null,
        "triangle" => TRIANGLE_NONE, "line2" => null, "foot" => null, "action" => null
    } as Dictionary<String, Object or Null>);
}

// R34: X2's projection reached empty at 21:42.
(:test)
function s3P12ShowsAProjectedEmptyMutedAndAlone(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_LOST, null, null, [CycleCases.l()] as Array<Snapshot>,
        CycleCases.at(0, 23, 0));
    return ModelCases.checkPage(logger, model, {
        "connecting" => false, "name" => null,
        "dot" => ModelCases.DOT_LOST, "top" => "Updated 3 h ago", "soc" => "0", "socColor" => ModelCases.WHITE_MUTED,
        "ringFill" => 0, "word" => "Empty", "wordColor" => ModelCases.VIOLET_MUTED, "alone" => true, "rest" => null,
        "triangle" => TRIANGLE_NONE, "line2" => null, "foot" => null, "action" => null
    } as Dictionary<String, Object or Null>);
}

// D32: exactly 12 h after E.
(:test)
function s3P13ShowsAStoppedFullInGray(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_LOST, null, null, CycleCases.cycleAfter(5), CycleCases.at(2, 0, 0));
    var expected = ModelCases.stopped(100, "Full");
    expected.put("ringColor", ModelCases.RING_GRAY);
    return ModelCases.checkPage(logger, model, expected);
}

// R16 and R34: protection bit 1 with the discharge output off, at SoC 0 with no current.
(:test)
function s3P14ShowsAProtectionAndTheOutputOffWhileLive(logger as Logger) as Boolean {
    var live = CycleCases.snapshot(CycleCases.at(0, 9, 0), 0, 0, 0, 2240);
    var reading = new Reading(2240, 0, 0, CycleCases.NOMINAL, 0, 0x02, true, false, 0, 0, 0, [] as Array<Number>);
    return ModelCases.checkPage(logger, ModelCases.livePage(STATUS_LIVE, reading, live), {
        "connecting" => false, "name" => null,
        "dot" => ModelCases.DOT_LIVE, "top" => "Live", "soc" => "0", "socColor" => ModelCases.WHITE,
        "ringFill" => 0, "word" => "Empty", "wordColor" => ModelCases.VIOLET, "alone" => true, "rest" => null,
        "triangle" => TRIANGLE_NONE, "line2" => null,
        "foot" => "Cell undervoltage", "footColor" => ModelCases.ALERT, "footBold" => true,
        "action" => "Discharge off", "actionColor" => ModelCases.LABEL
    } as Dictionary<String, Object or Null>);
}

// R32
(:test)
function s3P15ShowsBluetoothNotRespondingUnderAnEstimate(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_STUCK, null, null, CycleCases.cycleAfter(1), CycleCases.at(0, 9, 22));
    var expected = ModelCases.p10();
    expected.put("foot", "Bluetooth not responding");
    expected.put("footColor", ModelCases.ALERT);
    expected.put("footBold", true);
    expected.put("action", "Restart the watch");
    expected.put("actionColor", ModelCases.LABEL);
    return ModelCases.checkPage(logger, model, expected);
}

// R14
(:test)
function s3P16NamesTheBmsWithTwoChosen(logger as Logger) as Boolean {
    var a = CycleCases.a();
    var model = Pages.page(STATUS_LIVE, ModelCases.readingA(), a, [] as Array<Snapshot>, a.time, ModelCases.NAME);
    var expected = ModelCases.p2();
    expected.put("name", ModelCases.NAME);
    return ModelCases.checkPage(logger, model, expected);
}

// D36: X6 stops at 20:00, and the stopped word stands alone with no triangle, watts, or time left.
(:test)
function pageShowsAStoppedDischargeAloneInGray(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_LOST, null, null, [CycleCases.g()] as Array<Snapshot>,
        CycleCases.at(0, 20, 0));
    var expected = ModelCases.stopped(29, "Discharging");
    expected.put("ringColor", ModelCases.RING_GRAY);
    return ModelCases.checkPage(logger, model, expected);
}

// R34 and D32: X2 at exactly 12 h after L is still Empty, now stopped.
(:test)
function pageShowsAStoppedEmptyAloneInGray(logger as Logger) as Boolean {
    var model = ModelCases.onePage(STATUS_LOST, null, null, [CycleCases.l()] as Array<Snapshot>,
        CycleCases.at(1, 8, 0));
    return ModelCases.checkPage(logger, model, ModelCases.stopped(0, "Empty"));
}

// R17 and R27: X4 stops at 12 h, and Disconnected stays alone.
(:test)
function pageShowsAStoppedDisconnectedAloneInGray(logger as Logger) as Boolean {
    var m = CycleCases.snapshot(CycleCases.at(0, 9, 0), 8000, 64, 20, 2650);
    var model = ModelCases.onePage(STATUS_LOST, null, null, [m] as Array<Snapshot>, m.time + 12 * 3600);
    var expected = ModelCases.stopped(64, "Disconnected");
    expected.put("ringColor", ModelCases.RING_GRAY);
    return ModelCases.checkPage(logger, model, expected);
}

// D39: a page with no data still shows the connection as the red dot.
(:test)
function pageShowsTheRedDotAloneWithNoDataWhenLost(logger as Logger) as Boolean {
    var expected = ModelCases.connecting();
    expected.put("dot", ModelCases.DOT_LOST);
    return ModelCases.checkPage(logger, ModelCases.noDataPage(STATUS_LOST), expected);
}

// D39: STUCK adds R32's lines under Connecting...
(:test)
function pageShowsBluetoothNotRespondingWithNoData(logger as Logger) as Boolean {
    var expected = ModelCases.connecting();
    expected.put("dot", ModelCases.DOT_LOST);
    expected.put("foot", "Bluetooth not responding");
    expected.put("footColor", ModelCases.ALERT);
    expected.put("footBold", true);
    expected.put("action", "Restart the watch");
    expected.put("actionColor", ModelCases.LABEL);
    return ModelCases.checkPage(logger, ModelCases.noDataPage(STATUS_STUCK), expected);
}

// R38: nothing but Connecting..., so not the name either.
(:test)
function pageHidesTheNameWithNoData(logger as Logger) as Boolean {
    var model = Pages.page(STATUS_TRYING, null, null, [] as Array<Snapshot>, CycleCases.MON, ModelCases.NAME);
    return ModelCases.checkPage(logger, model, ModelCases.connecting());
}

// R32: STUCK's lines replace the volts and amps under the frozen reading, 10 min on.
(:test)
function pageShowsBluetoothNotRespondingUnderAReading(logger as Logger) as Boolean {
    var a = CycleCases.a();
    var model = ModelCases.onePage(STATUS_STUCK, ModelCases.readingA(), a, [] as Array<Snapshot>, a.time + 600);
    var expected = ModelCases.p2();
    expected.put("dot", ModelCases.DOT_LOST);
    expected.put("foot", "Bluetooth not responding");
    expected.put("footColor", ModelCases.ALERT);
    expected.put("footBold", true);
    expected.put("action", "Restart the watch");
    expected.put("actionColor", ModelCases.LABEL);
    return ModelCases.checkPage(logger, model, expected);
}

// S3: a protection alert outranks STUCK's lines.
(:test)
function pageShowsAProtectionOverBluetoothNotResponding(logger as Logger) as Boolean {
    var live = CycleCases.snapshot(CycleCases.at(0, 9, 0), 0, 0, 0, 2240);
    var reading = new Reading(2240, 0, 0, CycleCases.NOMINAL, 0, 0x02, true, false, 0, 0, 0, [] as Array<Number>);
    return ModelCases.checkPage(logger, ModelCases.livePage(STATUS_STUCK, reading, live), {
        "dot" => ModelCases.DOT_LOST, "top" => "Live",
        "foot" => "Cell undervoltage", "footColor" => ModelCases.ALERT, "footBold" => true,
        "action" => "Discharge off", "actionColor" => ModelCases.LABEL
    } as Dictionary<String, Object or Null>);
}

// D40: P14's reading with the protection bit cleared; the output off outranks STUCK's lines too.
(:test)
function pageShowsAnOutputOffOverBluetoothNotResponding(logger as Logger) as Boolean {
    var live = CycleCases.snapshot(CycleCases.at(0, 9, 0), 0, 0, 0, 2240);
    var reading = new Reading(2240, 0, 0, CycleCases.NOMINAL, 0, 0, true, false, 0, 0, 0, [] as Array<Number>);
    return ModelCases.checkPage(logger, ModelCases.livePage(STATUS_STUCK, reading, live), {
        "dot" => ModelCases.DOT_LOST, "top" => "Live",
        "foot" => "Discharge off", "footColor" => ModelCases.ALERT, "footBold" => true, "action" => null
    } as Dictionary<String, Object or Null>);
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
        var model = ModelCases.livePage(STATUS_LIVE, reading, live);
        if (!labels[bit].equals(model.foot) || model.footColor != ModelCases.ALERT || !model.footBold
                || model.action != null) {
            logger.error("bit " + bit + ": got <" + model.foot + "> in 0x" + model.footColor.format("%06X")
                + (model.footBold ? " bold" : "") + " over <" + model.action + ">");
            ok = false;
        }
    }
    return ok;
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
        var model = ModelCases.livePage(STATUS_LIVE, new Reading(2640, 0, 8000, CycleCases.NOMINAL, 64, 0, row[0],
            row[1], 0, 0, 0, [] as Array<Number>), live);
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
function pageKeepsTheLiveSnapshotWithNoReading(logger as Logger) as Boolean {
    var a = CycleCases.a();
    var model = ModelCases.onePage(STATUS_LOST, null, a, [] as Array<Snapshot>, a.time + 10);
    var expected = ModelCases.p10();
    expected.put("top", "Updated just now");
    expected.put("soc", "37");
    expected.put("ringFill", 37);
    expected.put("line2", "6 h 7 min left");
    return ModelCases.checkPage(logger, model, expected);
}

// R4 and D16 with sources that disagree: the reading charges at 2.00 A while the session's mean is -210, and the
// cycle [A, B] projects -252.1 (S2's step 4), against B's -210 alone.
(:test)
function pageTakesEachLiveValueFromItsSource(logger as Logger) as Boolean {
    var a = new Snapshot(0, 4612, 12500, 37, -754, 2608, STATE_DISCHARGING);
    var b = new Snapshot(14280, 3612, 12500, 29, -210, 2595, STATE_DISCHARGING);
    var reading = new Reading(2595, 200, 3612, 12500, 29, 0, true, true, 0, 0, 0, [] as Array<Number>);
    var model = Pages.page(STATUS_LIVE, reading, b, [a] as Array<Snapshot>, 14280, null);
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
    var model = ModelCases.onePage(STATUS_LIVE, ModelCases.readingA(), a, [] as Array<Snapshot>, a.time + 3600);
    return ModelCases.checkPage(logger, model, {
        "soc" => "37", "ringFill" => 37
    } as Dictionary<String, Object or Null>);
}

(:test)
function s3E1ShowsTheDetailsOfALiveReading(logger as Logger) as Boolean {
    var model = DetailsCases.details(STATUS_LIVE, DetailsCases.reading(0, DetailsCases.TEMPERATURES, true));
    return ModelCases.checkDetails(logger, model, DetailsCases.e1());
}

(:test)
function s3E2NamesTheBalancingCells(logger as Logger) as Boolean {
    var model = DetailsCases.details(STATUS_LIVE, DetailsCases.reading(0x14, DetailsCases.TEMPERATURES, true));
    var expected = DetailsCases.e1();
    expected.put("balancing", "Cells 3, 5");
    return ModelCases.checkDetails(logger, model, expected);
}

(:test)
function s3E3ShowsOnlyConnectingBeforeTheFirstReading(logger as Logger) as Boolean {
    return ModelCases.checkDetails(logger, DetailsCases.details(STATUS_TRYING, null), DetailsCases.connecting(null));
}

(:test)
function s3E4ShowsABelowZeroTemperatureAndTheChargeOff(logger as Logger) as Boolean {
    var model = DetailsCases.details(STATUS_LIVE, DetailsCases.reading(0, [-52, 334, 337] as Array<Number>, false));
    var expected = DetailsCases.e1();
    expected.put("temperatures", "-5.2 · 33.4 · 33.7 °C");
    expected.put("charge", "Off");
    return ModelCases.checkDetails(logger, model, expected);
}

// D41: with no sensors, the view leaves the temperatures out.
(:test)
function detailsHaveNoTemperaturesWithNoSensors(logger as Logger) as Boolean {
    var model = DetailsCases.details(STATUS_LIVE, DetailsCases.reading(0, [] as Array<Number>, true));
    var expected = DetailsCases.e1();
    expected.put("temperatures", null);
    return ModelCases.checkDetails(logger, model, expected);
}

// D39: the dot as on the main page, and no bottom lines, as Details has none.
(:test)
function detailsShowTheRedDotAloneBeforeTheFirstReading(logger as Logger) as Boolean {
    var ok = ModelCases.checkDetails(logger, DetailsCases.details(STATUS_LOST, null),
        DetailsCases.connecting(ModelCases.DOT_LOST));
    return ModelCases.checkDetails(logger, DetailsCases.details(STATUS_STUCK, null),
        DetailsCases.connecting(ModelCases.DOT_LOST)) && ok;
}

(:test)
function s3L1ShowsSearchingWithNoEntries(logger as Logger) as Boolean {
    return ListCases.checkList(logger, Pages.list([] as Array<[String, Number, Boolean]>, false), {
        "rows" => 0, "empty" => "Searching...", "emptyColor" => ModelCases.LABEL, "empty2" => null
    } as Dictionary<String, Object or Null>);
}

// D35: strongest first, whatever the order they came in.
(:test)
function s3L2ShowsTheStrongestFirstAndMarksTheCurrent(logger as Logger) as Boolean {
    var model = Pages.list([
        ["JBD-SP04S034-L4S", -81, false],
        ["JBD-SP16S020-L8S", -58, true]
    ] as Array<[String, Number, Boolean]>, false);
    var ok = ListCases.checkList(logger, model, {
        "rows" => 2, "empty" => null, "empty2" => null
    } as Dictionary<String, Object or Null>);
    if (model.rows.size() != 2) {
        return false;
    }
    ok = ListCases.checkRow(logger, model.rows[0], "JBD-SP16S020-L8S", "-58 dBm · current", true) && ok;
    return ListCases.checkRow(logger, model.rows[1], "JBD-SP04S034-L4S", "-81 dBm", false) && ok;
}

(:test)
function s3L3ShowsNoBmsFoundAfter10s(logger as Logger) as Boolean {
    return ListCases.checkList(logger, Pages.list([] as Array<[String, Number, Boolean]>, true), {
        "rows" => 0, "empty" => "No BMS found", "emptyColor" => ModelCases.WHITE, "empty2" => "Still searching"
    } as Dictionary<String, Object or Null>);
}
