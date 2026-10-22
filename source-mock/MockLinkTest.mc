import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

// The mock scenarios (WP9): S3's rows P1 to P16, E1 to E4, and L1 to L3, then S4's G1 to G8, numbered from 0.
// Expected values come from S2 to S4, not from the scenario files.
(:test)
module MockCases {
    const P2 = 1;
    const P3 = 2;
    const P7 = 6;
    const P8 = 7;
    const P15 = 14;
    const P16 = 15;
    const G2 = 24;
    const G7 = 29;
    const G8 = 30;
    const NAME = "JBD-SP16S020-L8S";
    // The launch that seeds are placed before: S2's Monday at 00:00.
    const LAUNCH = 1792368000;

    // Rows that show a reading: the current BMS advertises and answers.
    function live() as Array<Number> {
        return [1, 2, 3, 4, 5, 6, 7, 13, 15, 16, 17, 19, 21] as Array<Number>;
    }

    // Rows with no reading: a BMS that advertised would go live and overwrite the seeded cycle (D7).
    function quiet() as Array<Number> {
        return [0, 8, 9, 10, 11, 12, 14, 18, 20, 22, 23, 24, 25, 26, 27, 28, 29, 30] as Array<Number>;
    }

    function load(logger as Logger, index as Number) as MockScenario or Null {
        var scenario = MockScenario.load(index);
        if (scenario == null) {
            logger.error("scenario " + index + " doesn't parse");
        }
        return scenario;
    }

    // Replays scenario for 60 s with a ReplayListener that sends up to requests requests.
    function replay(scenario as MockScenario, requests as Number) as ReplayListener {
        var link = new MockLink(scenario, false);
        var listener = new ReplayListener(link, requests);
        link.setListener(listener);
        link.scan(true);
        link.run(60000);
        return listener;
    }
}

// Acts as the session does (R13): connects to the first BMS found, stops the scan once connected, and sends the next
// request when a frame completes. It records what the link hands it, and a frame as the sizes of its chunks.
(:test)
class ReplayListener {
    var link as MockLink;
    var events as Array<String> = [] as Array<String>;
    var frames as Array<ByteArray> = [] as Array<ByteArray>;
    private var buffer as FrameBuffer = new FrameBuffer();
    private var chunks as String = "";
    private var requests as Number;
    private var connecting as Boolean = false;

    function initialize(link as MockLink, requests as Number) {
        self.link = link;
        self.requests = requests;
    }

    // "a; b; c"
    function text() as String {
        var text = "";
        for (var i = 0; i < events.size(); i++) {
            text += (i > 0 ? "; " : "") + events[i];
        }
        return text;
    }

    function onRegistered(ok as Boolean) as Void {
        events.add("registered " + ok);
    }

    function onScanState(scanning as Boolean, ok as Boolean) as Void {
    }

    function onFound(name as String or Null, rssi as Number, handle as Handle) as Void {
        if (!connecting) {
            connecting = true;
            events.add("found " + name + " " + rssi);
            link.connect(handle);
        }
    }

    function onConnected() as Void {
        events.add("connected");
        link.scan(false);
        link.enableNotifications();
    }

    function onReady() as Void {
        events.add("ready");
        request();
    }

    function onChunk(bytes as ByteArray) as Void {
        chunks += (chunks.length() > 0 ? "+" : "") + bytes.size();
        var frame = buffer.add(bytes);
        if (frame != null) {
            frames.add(frame);
            events.add("frame " + chunks);
            chunks = "";
            request();
        }
    }

    function onDisconnected() as Void {
        events.add("disconnected");
        connecting = false;
    }

    private function request() as Void {
        if (requests > 0) {
            requests--;
            link.write(Jbd.REQUEST_BASIC);
        }
    }
}

(:test)
function mockScenariosAllLoadAndParse(logger as Logger) as Boolean {
    var ok = CycleCases.equal(logger, MockScenario.COUNT, 31);
    for (var i = 0; i < MockScenario.COUNT; i++) {
        ok = MockCases.load(logger, i) != null && ok;
    }
    return ok;
}

// The rows' needs: a live row's current BMS advertises and has a frame to answer with; no BMS advertises in a row
// with no reading.
(:test)
function mockScenariosAdvertiseOnlyForLiveRows(logger as Logger) as Boolean {
    var ok = true;
    var live = MockCases.live();
    for (var i = 0; i < live.size(); i++) {
        var scenario = MockCases.load(logger, live[i]);
        if (scenario == null || scenario.bmses.size() == 0) {
            logger.error("scenario " + live[i] + " has no BMS");
            ok = false;
            continue;
        }
        var current = scenario.bmses[0];
        if (!current.chosen || current.rssi == null || scenario.frames.size() == 0) {
            logger.error("scenario " + live[i] + "'s current BMS doesn't answer");
            ok = false;
        }
    }
    var quiet = MockCases.quiet();
    for (var i = 0; i < quiet.size(); i++) {
        var scenario = MockCases.load(logger, quiet[i]);
        if (scenario == null) {
            ok = false;
            continue;
        }
        for (var j = 0; j < scenario.bmses.size(); j++) {
            if (scenario.bmses[j].rssi != null) {
                logger.error("scenario " + quiet[i] + " advertises " + scenario.bmses[j].name);
                ok = false;
            }
        }
    }
    return CycleCases.equal(logger, live.size() + quiet.size(), MockScenario.COUNT) && ok;
}

(:test)
function mockScenarioParseRejectsMalformedScenarios(logger as Logger) as Boolean {
    var snapshot = [0, 4612, 12500, 37, -754, 2608] as Array<Number>;
    var cases = [
        "not a dictionary",
        {"bmsess" => []},
        {"bmses" => [{"name" => MockCases.NAME}]},
        {"bmses" => [{"handle" => "h", "rssi" => "-58"}]},
        {"bmses" => [{"handle" => "h"}, {"handle" => "h"}]},
        {"bmses" => [{"handle" => "h", "cycle" => [snapshot]}]},
        {"bmses" => [{"handle" => "h", "chosen" => true, "cycle" => [[0, 4612, 0, 37, -754, 2608]]}]},
        {"frames" => ["DD03"]},
        {"frames" => ["DD0300260A30FD0E120430D40010207800000000000010250308030C100BF90BFC000000000000000000FA6A77"]},
        {"then" => "loop"},
        {"delays" => {"reply" => "fast"}},
        {"delays" => {"replies" => 150}}
    ] as Array<Object>;
    var ok = true;
    for (var i = 0; i < cases.size(); i++) {
        if (MockScenario.parse(cases[i]) != null) {
            logger.error("case " + i + " parsed");
            ok = false;
        }
    }
    var empty = MockScenario.parse({});
    if (empty == null) {
        logger.error("an empty scenario doesn't parse");
        return false;
    }
    ok = CycleCases.equal(logger, empty.bmses.size(), 0) && ok;
    return CycleCases.equal(logger, empty.frames.size(), 0) && ok;
}

// The required replay: the found BMS, then its frame for each request, in 20-byte chunks (probe Q6), repeated once
// the scenario's frames run out.
(:test)
function mockReplayHandsTheFoundBmsAndFramesInOrder(logger as Logger) as Boolean {
    var scenario = MockCases.load(logger, MockCases.P2);
    if (scenario == null) {
        return false;
    }
    var listener = MockCases.replay(scenario, 3);
    var ok = CycleCases.equal(logger, listener.text(), "registered true; found " + MockCases.NAME
        + " -58; connected; ready; frame 20+20+5; frame 20+20+5; frame 20+20+5");
    if (!CycleCases.equal(logger, listener.frames.size(), 3)) {
        return false;
    }
    for (var i = 0; i < 3; i++) {
        ok = JbdFrames.sameBytes(logger, listener.frames[i], scenario.frames[0]) && ok;
    }
    var reading = Jbd.decodeBasic(listener.frames[0]);
    if (reading == null) {
        logger.error("P2's frame doesn't decode");
        return false;
    }
    // S3's P2: step 1's reading.
    ok = CycleCases.equal(logger, reading.voltage, 2608) && ok;
    ok = CycleCases.equal(logger, reading.current, -754) && ok;
    ok = CycleCases.equal(logger, reading.remaining, 4612) && ok;
    ok = CycleCases.equal(logger, reading.nominal, 12500) && ok;
    return CycleCases.equal(logger, reading.soc, 37) && ok;
}

// Frames go out in the scenario's order, and a drop after the last ends the connection.
(:test)
function mockReplayAnswersFramesInTheirOrder(logger as Logger) as Boolean {
    var p2 = MockCases.load(logger, MockCases.P2);
    var p3 = MockCases.load(logger, MockCases.P3);
    if (p2 == null || p3 == null) {
        return false;
    }
    var scenario = new MockScenario();
    scenario.bmses = p2.bmses;
    scenario.frames = [p2.frames[0], p3.frames[0]] as Array<ByteArray>;
    scenario.then = MockScenario.DROP;
    var listener = MockCases.replay(scenario, 5);
    var ok = CycleCases.equal(logger, listener.text(), "registered true; found " + MockCases.NAME
        + " -58; connected; ready; frame 20+20+5; frame 20+20+5; disconnected");
    if (!CycleCases.equal(logger, listener.frames.size(), 2)) {
        return false;
    }
    ok = JbdFrames.sameBytes(logger, listener.frames[0], p2.frames[0]) && ok;
    return JbdFrames.sameBytes(logger, listener.frames[1], p3.frames[0]) && ok;
}

// P7 stops answering; P8 drops and stays out of range, so a new scan finds nothing; P15's registration never comes.
(:test)
function mockReplayEndsAsTheRowsNeed(logger as Logger) as Boolean {
    var start = "registered true; found " + MockCases.NAME + " -58; connected; ready; frame 20+20+5";
    var cases = [
        [MockCases.P7, start],
        [MockCases.P8, start + "; disconnected"],
        [MockCases.P15, ""]
    ] as Array<[Number, String]>;
    var ok = true;
    for (var i = 0; i < cases.size(); i++) {
        var scenario = MockCases.load(logger, cases[i][0]);
        if (scenario == null) {
            ok = false;
            continue;
        }
        var listener = MockCases.replay(scenario, 3);
        listener.link.scan(true);
        listener.link.run(120000);
        ok = CycleCases.equal(logger, listener.text(), cases[i][1]) && ok;
    }
    return ok;
}

// Seeds go through BmsStore in the scenario's order, most recently used first with the first current, at offsets from
// launch; a Storage that already holds a chosen BMS keeps it.
(:test)
function mockSeedWritesChosenBmsesBeforeLaunch(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var p16 = MockCases.load(logger, MockCases.P16);
        var g2 = MockCases.load(logger, MockCases.G2);
        var g7 = MockCases.load(logger, MockCases.G7);
        var g8 = MockCases.load(logger, MockCases.G8);
        if (p16 == null || g2 == null || g7 == null || g8 == null) {
            return false;
        }
        g7.seed(store, MockCases.LAUNCH);
        var ok = CycleCases.equal(logger, Storage.getValue("bmses"), null);
        ok = CycleCases.equal(logger, Storage.getValue("last"), null) && ok;

        p16.seed(store, MockCases.LAUNCH);
        ok = CycleCases.equal(logger, StoreCases.listed(store), "1=" + MockCases.NAME + "; 2=JBD-SP04S034-L4S") && ok;
        ok = CycleCases.equal(logger, Storage.getValue("last"), "1") && ok;
        ok = CycleCases.equal(logger, store.keyOf("l8s"), "1") && ok;
        ok = CycleCases.equal(logger, store.keyOf("l4s"), "2") && ok;
        ok = CycleCases.equal(logger, store.cycle("1").size(), 0) && ok;
        g2.seed(store, MockCases.LAUNCH);
        ok = CycleCases.equal(logger, StoreCases.listed(store), "1=" + MockCases.NAME + "; 2=JBD-SP04S034-L4S") && ok;

        Storage.deleteValue("bmses");
        g2.seed(store, MockCases.LAUNCH);
        ok = CycleCases.equal(logger, StoreCases.listed(store), "1=" + MockCases.NAME) && ok;
        var cycle = store.cycle("1");
        if (!CycleCases.equal(logger, cycle.size(), 2)) {
            return false;
        }
        // S2's step 5: A at 09:02 and B at 13:00, 17:00 being the launch.
        ok = CycleCases.equal(logger, cycle[0].time, MockCases.LAUNCH - (7 * 3600 + 58 * 60)) && ok;
        ok = CycleCases.equal(logger, cycle[1].time, MockCases.LAUNCH - 4 * 3600) && ok;
        ok = CycleCases.equal(logger, cycle[1].remaining, 3612) && ok;

        Storage.deleteValue("bmses");
        g8.seed(store, MockCases.LAUNCH);
        return StoreCases.glanceSource(logger, MockCases.NAME, 0) && ok;
    } finally {
        box.restore();
    }
}

// Each seeded row's estimate at launch, as S2 gives it: the SoC, state, stopped, tier, and minutes left rounded to the
// nearest.
(:test)
function mockSeedsGiveTheRowsEstimates(logger as Logger) as Boolean {
    var cases = [
        [8, 25, STATE_DISCHARGING, false, TIER_MUTED, 247],         // P9: step 3
        [9, 35, STATE_DISCHARGING, false, TIER_FULL_COLOR, 347],    // P10: step 2
        [10, 100, STATE_FULL, false, TIER_MUTED, null],             // P11: step 9
        [11, 0, STATE_EMPTY, false, TIER_MUTED, null],              // P12: X2 at 23:00
        [12, 100, STATE_FULL, true, TIER_GRAY, null],               // P13: step 10
        [14, 35, STATE_DISCHARGING, false, TIER_FULL_COLOR, 347],   // P15: step 2
        [23, 35, STATE_DISCHARGING, false, TIER_FULL_COLOR, 347],   // G1: step 2
        [24, 21, STATE_DISCHARGING, false, TIER_MUTED, 620],        // G2: step 5
        [25, 65, STATE_CHARGING, false, TIER_FULL_COLOR, 130],      // G3: 20 min after step 8
        [26, 100, STATE_FULL, false, TIER_MUTED, null],             // G4: step 9
        [27, 0, STATE_EMPTY, false, TIER_MUTED, null],              // G5: X2 at 23:00
        [28, 100, STATE_FULL, true, TIER_GRAY, null]                // G6: step 10
    ] as Array<[Number, Number, State, Boolean, Tier, Number or Null]>;
    var box = new Sandbox();
    try {
        var ok = true;
        for (var i = 0; i < cases.size(); i++) {
            var row = cases[i];
            Storage.deleteValue("bmses");
            var scenario = MockCases.load(logger, row[0]);
            if (scenario == null) {
                ok = false;
                continue;
            }
            scenario.seed(new BmsStore(), MockCases.LAUNCH);
            var source = Stored.glanceSource();
            var estimate = source == null ? null : Cycle.estimate(source[1], MockCases.LAUNCH);
            if (estimate == null) {
                logger.error("scenario " + row[0] + " seeds no estimate");
                ok = false;
                continue;
            }
            ok = CycleCases.equal(logger, estimate.soc, row[1]) && ok;
            ok = CycleCases.equal(logger, estimate.state, row[2]) && ok;
            ok = CycleCases.equal(logger, estimate.stopped, row[3]) && ok;
            ok = CycleCases.equal(logger, Cycle.tierOf(estimate, MockCases.LAUNCH), row[4]) && ok;
            var timeLeft = estimate.timeLeft;
            ok = CycleCases.equal(logger, timeLeft == null ? null : (timeLeft + 30) / 60, row[5]) && ok;
        }
        return ok;
    } finally {
        box.restore();
    }
}
