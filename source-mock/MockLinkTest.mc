import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

// The mock scenarios: S3's rows P1 to P16, E1 to E4, and L1 to L3, then S4's G1 to G8, numbered from 0. Expected
// values come from S2 to S4.
(:test)
module MockCases {
    const P1 = 0;
    const P2 = 1;
    const P3 = 2;
    const P7 = 6;
    const P8 = 7;
    const P15 = 14;
    const P16 = 15;
    const L2 = 21;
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

    // Runs link to just before due, where listener has heard nothing new, then to due, where it has heard event alone.
    function arrives(logger as Logger, link as MockLink, listener as RecordingListener, due as Number,
            event as String) as Boolean {
        var before = listener.events.size();
        link.run(due - 1);
        if (listener.events.size() != before) {
            logger.error("before " + due + " ms, expected nothing new after " + before + " events: " + listener.text());
            return false;
        }
        link.run(due);
        if (listener.events.size() != before + 1) {
            logger.error("at " + due + " ms, expected <" + event + "> alone after " + before + " events: "
                + listener.text());
            return false;
        }
        return CycleCases.equal(logger, listener.events[before], event);
    }
}

// Records every callback the link makes, a frame as the sizes of its chunks, and does nothing else.
(:test)
class RecordingListener {
    var events as Array<String> = [] as Array<String>;
    var frames as Array<ByteArray> = [] as Array<ByteArray>;
    private var buffer as FrameBuffer = new FrameBuffer();
    private var chunks as String = "";

    function initialize() {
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
        events.add("scan " + scanning + " " + ok);
    }

    function onFound(name as String or Null, rssi as Number, handle as Handle) as Void {
        events.add("found " + name + " " + rssi);
    }

    function onConnected() as Void {
        events.add("connected");
    }

    function onReady() as Void {
        events.add("ready");
    }

    function onChunk(bytes as ByteArray) as Void {
        chunks += (chunks.length() > 0 ? "+" : "") + bytes.size();
        var frame = buffer.add(bytes);
        if (frame != null) {
            frames.add(frame);
            events.add("frame " + chunks);
            chunks = "";
        }
    }

    function onDisconnected() as Void {
        events.add("disconnected");
    }
}

// Acts as the session does (R13): connects to the first BMS found, stops the scan once connected, and sends the next
// request when a frame completes. It records only the first BMS found per connection.
(:test)
class ReplayListener extends RecordingListener {
    var link as MockLink;
    private var requests as Number;
    private var connecting as Boolean = false;

    function initialize(link as MockLink, requests as Number) {
        RecordingListener.initialize();
        self.link = link;
        self.requests = requests;
    }

    function onFound(name as String or Null, rssi as Number, handle as Handle) as Void {
        if (!connecting) {
            connecting = true;
            RecordingListener.onFound(name, rssi, handle);
            link.connect(handle);
        }
    }

    function onConnected() as Void {
        RecordingListener.onConnected();
        link.scan(false);
        link.enableNotifications();
    }

    function onReady() as Void {
        RecordingListener.onReady();
        request();
    }

    function onChunk(bytes as ByteArray) as Void {
        var count = frames.size();
        RecordingListener.onChunk(bytes);
        if (frames.size() > count) {
            request();
        }
    }

    function onDisconnected() as Void {
        RecordingListener.onDisconnected();
        connecting = false;
    }

    private function request() as Void {
        if (requests > 0) {
            requests--;
            link.write(Jbd.REQUEST_BASIC);
        }
    }
}

// On hearing of the registration, turns the scan off and connects to a BMS that isn't there.
(:test)
class OverridingListener extends RecordingListener {
    var link as MockLink;

    function initialize(link as MockLink) {
        RecordingListener.initialize();
        self.link = link;
    }

    function onRegistered(ok as Boolean) as Void {
        RecordingListener.onRegistered(ok);
        link.scan(false);
        link.connect("nowhere");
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

// In 20-byte chunks, as in probe Q6.
(:test)
function mockReplayHandsTheFoundBmsAndFramesInOrder(logger as Logger) as Boolean {
    var scenario = MockCases.load(logger, MockCases.P2);
    if (scenario == null) {
        return false;
    }
    var listener = MockCases.replay(scenario, 3);
    var ok = CycleCases.equal(logger, listener.text(), "registered true; scan true true; found " + MockCases.NAME
        + " -58; connected; ready; scan false true; frame 20+20+5; frame 20+20+5; frame 20+20+5");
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
    var ok = CycleCases.equal(logger, listener.text(), "registered true; scan true true; found " + MockCases.NAME
        + " -58; connected; ready; scan false true; frame 20+20+5; frame 20+20+5; disconnected");
    if (!CycleCases.equal(logger, listener.frames.size(), 2)) {
        return false;
    }
    ok = JbdFrames.sameBytes(logger, listener.frames[0], p2.frames[0]) && ok;
    return JbdFrames.sameBytes(logger, listener.frames[1], p3.frames[0]) && ok;
}

// P7 stops answering, so a BMS that stays connected isn't found again; P8 drops and stays out of range, so a new scan
// finds nothing.
(:test)
function mockReplayEndsAsTheRowsNeed(logger as Logger) as Boolean {
    var start = "registered true; scan true true; found " + MockCases.NAME
        + " -58; connected; ready; scan false true; frame 20+20+5";
    var cases = [
        [MockCases.P7, start + "; scan true true"],
        [MockCases.P8, start + "; disconnected; scan true true"]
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

// BleLink's order, which R32's detection relies on: a scan and a connect asked for before the registration start
// once it's confirmed, timed from it, and the listener hears of the registration after they've started.
(:test)
function mockReplayHoldsAScanAndAConnectUntilTheRegistration(logger as Logger) as Boolean {
    var scenario = MockCases.load(logger, MockCases.P2);
    if (scenario == null) {
        return false;
    }
    var link = new MockLink(scenario, false);
    var listener = new RecordingListener();
    link.setListener(listener);
    link.scan(true);
    link.connect("l8s");
    var registered = scenario.delay("register");
    var ok = MockCases.arrives(logger, link, listener, registered, "registered true");
    ok = MockCases.arrives(logger, link, listener, registered + scenario.delay("scan"), "scan true true") && ok;
    ok = MockCases.arrives(logger, link, listener, registered + scenario.delay("found"),
        "found " + MockCases.NAME + " -58") && ok;
    ok = MockCases.arrives(logger, link, listener, registered + scenario.delay("connect"), "connected") && ok;

    // Had the listener heard first, the held scan would start after its scan(false) and never confirm on, and the held
    // connect would replace its own.
    var overridden = new MockLink(scenario, false);
    var overriding = new OverridingListener(overridden);
    overridden.setListener(overriding);
    overridden.scan(true);
    overridden.connect("l8s");
    overridden.run(60000);
    return CycleCases.equal(logger, overriding.text(), "registered true; scan true true; scan false true") && ok;
}

// R32
(:test)
function mockScanStateChangesConfirmOnceAfterTheirDelay(logger as Logger) as Boolean {
    var scenario = new MockScenario();
    var link = new MockLink(scenario, false);
    var listener = new RecordingListener();
    link.setListener(listener);
    var at = scenario.delay("register");
    var ok = MockCases.arrives(logger, link, listener, at, "registered true");
    link.scan(true);
    at += scenario.delay("scan");
    ok = MockCases.arrives(logger, link, listener, at, "scan true true") && ok;
    link.scan(false);
    at += scenario.delay("scan");
    ok = MockCases.arrives(logger, link, listener, at, "scan false true") && ok;
    link.run(at + 60000);
    return CycleCases.equal(logger, listener.text(), "registered true; scan true true; scan false true") && ok;
}

// P15 (R32): the registration never comes.
(:test)
function mockSuppressedRegistrationConfirmsNothing(logger as Logger) as Boolean {
    var scenario = MockCases.load(logger, MockCases.P15);
    if (scenario == null) {
        return false;
    }
    var link = new MockLink(scenario, false);
    var listener = new RecordingListener();
    link.setListener(listener);
    link.scan(true);
    link.connect("l8s");
    link.run(60000);
    link.scan(false);
    link.run(120000);
    return CycleCases.equal(logger, listener.text(), "");
}

// A registration still pending comes after release(), and a registered link confirms the scan going off, as BleLink
// does.
(:test)
function mockReleaseCancelsWhatIsPending(logger as Logger) as Boolean {
    var scenario = MockCases.load(logger, MockCases.P2);
    if (scenario == null) {
        return false;
    }
    var registered = scenario.delay("register");
    var found = registered + scenario.delay("found");
    var start = "registered true; scan true true; found " + MockCases.NAME + " -58";

    var held = new MockLink(scenario, false);
    var heldListener = new RecordingListener();
    held.setListener(heldListener);
    held.scan(true);
    held.connect("l8s");
    held.release();
    held.run(60000);
    var ok = CycleCases.equal(logger, heldListener.text(), "registered true");

    var connecting = new MockLink(scenario, false);
    var connectingListener = new RecordingListener();
    connecting.setListener(connectingListener);
    connecting.scan(true);
    connecting.run(found);
    connecting.connect("l8s");
    connecting.release();
    connecting.run(60000);
    ok = CycleCases.equal(logger, connectingListener.text(), start + "; scan false true") && ok;

    var replying = new MockLink(scenario, false);
    var replyingListener = new RecordingListener();
    replying.setListener(replyingListener);
    replying.scan(true);
    replying.run(found);
    replying.scan(false);
    replying.connect("l8s");
    var ready = found + scenario.delay("connect") + scenario.delay("ready");
    replying.run(found + scenario.delay("connect"));
    replying.enableNotifications();
    replying.run(ready);
    replying.write(Jbd.REQUEST_BASIC);
    replying.release();
    replying.run(60000);
    return CycleCases.equal(logger, replyingListener.text(),
        start + "; scan false true; connected; ready; scan false true") && ok;
}

(:test)
function mockReplayDeliversNoEventBeforeItsDelay(logger as Logger) as Boolean {
    var scenario = MockCases.load(logger, MockCases.P2);
    if (scenario == null) {
        return false;
    }
    var link = new MockLink(scenario, false);
    var listener = new RecordingListener();
    link.setListener(listener);
    link.scan(true);
    var registered = scenario.delay("register");
    var ok = MockCases.arrives(logger, link, listener, registered, "registered true");
    ok = MockCases.arrives(logger, link, listener, registered + scenario.delay("scan"), "scan true true") && ok;
    var at = registered + scenario.delay("found");
    var found = "found " + MockCases.NAME + " -58";
    ok = MockCases.arrives(logger, link, listener, at, found) && ok;
    at += MockLink.ADVERTISE_MS;
    ok = MockCases.arrives(logger, link, listener, at, found) && ok;
    link.scan(false);
    at += scenario.delay("scan");
    ok = MockCases.arrives(logger, link, listener, at, "scan false true") && ok;
    link.connect("l8s");
    at += scenario.delay("connect");
    ok = MockCases.arrives(logger, link, listener, at, "connected") && ok;
    link.enableNotifications();
    at += scenario.delay("ready");
    ok = MockCases.arrives(logger, link, listener, at, "ready") && ok;
    link.write(Jbd.REQUEST_BASIC);
    at += scenario.delay("reply");
    return MockCases.arrives(logger, link, listener, at, "frame 20+20+5") && ok;
}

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

// Records each chunk's size and releases the link at the first.
(:test)
class ReleasingListener extends RecordingListener {
    var link as MockLink;

    function initialize(link as MockLink) {
        RecordingListener.initialize();
        self.link = link;
    }

    function onChunk(bytes as ByteArray) as Void {
        events.add("chunk " + bytes.size());
        link.release();
    }
}

(:test)
function mockScenarioParseRejectsACycleThatAppendSplits(logger as Logger) as Boolean {
    var later = [0, 4512, 12500, 36, -754, 2608] as Array<Number>;
    var kept = MockScenario.parse({"bmses" => [{"handle" => "h", "chosen" => true,
        "cycle" => [[3600, 4612, 12500, 37, -754, 2608], later]}]});
    var split = MockScenario.parse({"bmses" => [{"handle" => "h", "chosen" => true,
        "cycle" => [[50000, 4612, 12500, 37, -754, 2608], later]}]});
    var ok = CycleCases.equal(logger, split, null);
    if (kept == null) {
        logger.error("a cycle 1 h apart doesn't parse");
        return false;
    }
    return CycleCases.equal(logger, kept.bmses[0].cycle.size(), 2) && ok;
}

(:test)
function mockReplayAnswersOnlyTheBasicRequest(logger as Logger) as Boolean {
    var scenario = MockCases.load(logger, MockCases.P2);
    if (scenario == null) {
        return false;
    }
    var link = new MockLink(scenario, false);
    var listener = new RecordingListener();
    link.setListener(listener);
    link.scan(true);
    var found = scenario.delay("register") + scenario.delay("found");
    link.run(found);
    link.scan(false);
    link.connect("l8s");
    var connected = found + scenario.delay("connect");
    link.run(connected);
    link.enableNotifications();
    link.run(connected + scenario.delay("ready"));
    link.write([0xDD, 0xA5, 0x04, 0x00, 0xFF, 0xFC, 0x77]b);
    link.run(60000);
    return CycleCases.equal(logger, listener.text(), "registered true; scan true true; found " + MockCases.NAME
        + " -58; scan false true; connected; ready");
}

(:test)
function mockReplayDeliversEventsDueTogetherInTheirOrder(logger as Logger) as Boolean {
    var scenario = MockCases.load(logger, MockCases.L2);
    if (scenario == null) {
        return false;
    }
    var link = new MockLink(scenario, false);
    var listener = new RecordingListener();
    link.setListener(listener);
    link.scan(true);
    link.run(scenario.delay("register") + scenario.delay("found"));
    return CycleCases.equal(logger, listener.text(), "registered true; scan true true; found " + MockCases.NAME
        + " -58; found JBD-SP04S034-L4S -81");
}

(:test)
function mockReplayStopsAFrameAtRelease(logger as Logger) as Boolean {
    var scenario = MockCases.load(logger, MockCases.P2);
    if (scenario == null) {
        return false;
    }
    var link = new MockLink(scenario, false);
    var listener = new ReleasingListener(link);
    link.setListener(listener);
    link.scan(true);
    var found = scenario.delay("register") + scenario.delay("found");
    link.run(found);
    link.scan(false);
    link.connect("l8s");
    var connected = found + scenario.delay("connect");
    link.run(connected);
    link.enableNotifications();
    link.run(connected + scenario.delay("ready"));
    link.write(Jbd.REQUEST_BASIC);
    link.run(60000);
    return CycleCases.equal(logger, listener.text(), "registered true; scan true true; found " + MockCases.NAME
        + " -58; scan false true; connected; ready; chunk 20; scan false true");
}

(:test)
function mockReplayFindsNothingOnAScanNeverConfirmed(logger as Logger) as Boolean {
    var scenario = MockCases.load(logger, MockCases.P2);
    if (scenario == null) {
        return false;
    }
    scenario.delays["scan"] = -1;
    var link = new MockLink(scenario, false);
    var listener = new RecordingListener();
    link.setListener(listener);
    link.scan(true);
    link.run(60000);
    return CycleCases.equal(logger, listener.text(), "registered true");
}

(:test)
function mockReplayNeverConnectsABmsOutOfRange(logger as Logger) as Boolean {
    var scenario = MockCases.load(logger, MockCases.P1);
    if (scenario == null) {
        return false;
    }
    var link = new MockLink(scenario, false);
    var listener = new RecordingListener();
    link.setListener(listener);
    link.connect("l8s");
    link.run(60000);
    return CycleCases.equal(logger, listener.text(), "registered true");
}

// The property can't be removed from a test, so only values that name no scenario are checked.
(:test)
function mockScenarioPickedFallsBackTo0(logger as Logger) as Boolean {
    var saved = Properties.getValue("mockScenario");
    try {
        Properties.setValue("mockScenario", 5);
        var ok = CycleCases.equal(logger, MockScenario.picked(), 5);
        var invalid = [-1, MockScenario.COUNT, 99] as Array<Number>;
        for (var i = 0; i < invalid.size(); i++) {
            Properties.setValue("mockScenario", invalid[i]);
            ok = CycleCases.equal(logger, MockScenario.picked(), 0) && ok;
        }
        return ok;
    } finally {
        Properties.setValue("mockScenario", saved);
    }
}

(:test)
function mockScenarioParseRejectsLowerCaseHex(logger as Logger) as Boolean {
    var frame = "DD0300260A30FD0E120430D40010207800000000000010250308030C100BF90BFC000000000000000000FA6977";
    var ok = CycleCases.equal(logger, MockScenario.parse({"frames" => [frame]}) != null, true);
    return CycleCases.equal(logger, MockScenario.parse({"frames" => [frame.toLower()]}), null) && ok;
}

(:test)
function mockScenarioParseRejectsAnOddLengthHex(logger as Logger) as Boolean {
    var frame = "DD0300260A30FD0E120430D40010207800000000000010250308030C100BF90BFC000000000000000000FA6977";
    return CycleCases.equal(logger, MockScenario.parse({"frames" => [frame + "7"]}), null);
}
