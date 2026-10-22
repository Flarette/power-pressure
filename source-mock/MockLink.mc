import Toybox.Application;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

// The mock build's Link (D4). It replays the scenario that the mockScenario property picks from
// resources-mock/scenarios: the BMSes, with the chosen ones and their snapshots seeded into Storage before the app
// starts, the frames the connected BMS answers with, what it does once they run out, and any delays that differ from
// the defaults.

// One BMS of a scenario. In the file: name, a String or null; handle, a String that stands in for its ScanResult
// (R12); chosen; rssi, absent for a BMS out of range, which never advertises; and, for a chosen BMS, cycle: its
// snapshots as [seconds before launch, remaining, nominal, soc, current, voltage], the state as stateOf gives it.
(:mock)
class MockBms {
    var name as String or Null;
    var handle as String;
    var chosen as Boolean = false;
    var rssi as Number or Null;
    // Times are seconds from launch, so they're negative; seed() adds the launch.
    var cycle as Array<Snapshot> = [] as Array<Snapshot>;

    function initialize(name as String or Null, handle as String) {
        self.name = name;
        self.handle = handle;
    }

    // Null for anything but a Dictionary of the keys above with values of their types, or a cycle that isn't on a
    // chosen BMS or that Cycle.append wouldn't keep whole.
    static function parse(value as Object or Null) as MockBms or Null {
        if (!(value instanceof Dictionary) || !MockScenario.only(value,
                ["name", "handle", "chosen", "rssi", "cycle"] as Array<String>)) {
            return null;
        }
        var name = value.get("name") as Object?;
        var handle = value.get("handle") as Object?;
        var chosen = value.get("chosen") as Object?;
        var rssi = value.get("rssi") as Object?;
        var cycle = value.get("cycle") as Object?;
        if (!(name == null || name instanceof String) || !(handle instanceof String)
                || !(chosen == null || chosen instanceof Boolean) || !(rssi == null || rssi instanceof Number)
                || !(cycle == null || cycle instanceof Array)) {
            return null;
        }
        var bms = new MockBms(name as String or Null, handle as String);
        bms.chosen = chosen == true;
        bms.rssi = rssi as Number or Null;
        if (cycle != null) {
            if (!bms.chosen) {
                return null;
            }
            var snapshots = cycle as Array<Object?>;
            for (var i = 0; i < snapshots.size(); i++) {
                var snapshot = snapshotOf(snapshots[i]);
                if (snapshot == null) {
                    return null;
                }
                bms.cycle = Cycle.append(bms.cycle, snapshot);
                if (bms.cycle.size() != i + 1) {
                    return null;
                }
            }
        }
        return bms;
    }

    // Through Snapshot.fromArray, which rejects a nominal capacity of 0 or less (D25).
    static function snapshotOf(value as Object or Null) as Snapshot or Null {
        if (!(value instanceof Array) || value.size() != 6) {
            return null;
        }
        for (var i = 0; i < 6; i++) {
            if (!(value[i] instanceof Number)) {
                return null;
            }
        }
        var fields = value as Array<Number>;
        return Snapshot.fromArray([-fields[0], fields[1], fields[2], fields[3], fields[4], fields[5],
            Cycle.stateOf(fields[4], fields[3])] as Array<Number>);
    }
}

// A scenario file: bmses, the chosen ones most recently used first, so the first is current; frames, the
// basic-information replies as hex strings, answered in order; then, once they run out: "repeat" the last, "silent",
// or "drop" the connection, after which the BMS stays out of range; and delays in ms, where a negative one never comes.
(:mock)
class MockScenario {

    // As in jsonData.xml and the Makefile's SCENARIOS: S3's P1 to P16, E1 to E4, and L1 to L3, then S4's G1 to G8.
    static const COUNT = 31;

    static const REPEAT = 0;
    static const SILENT = 1;
    static const DROP = 2;

    // Probe v2 found a BMS within half a second of a scan's start, connected 1.1 s after pairDevice with the scan on,
    // and saw write callbacks in 46 to 72 ms and replies in 86 to 266 ms. It didn't time the confirmations.
    static const DEFAULT_DELAYS = {
        "register" => 100,  // the profile registration's confirmation
        "scan" => 100,      // a scan-state change's confirmation
        "found" => 500,     // a scan's start to each BMS's first advertisement
        "connect" => 1100,  // connect to onConnected
        "ready" => 60,      // enableNotifications to onReady
        "reply" => 150      // a request to its reply
    } as Dictionary<String, Number>;

    var bmses as Array<MockBms> = [] as Array<MockBms>;
    var frames as Array<ByteArray> = [] as Array<ByteArray>;
    var then as Number = REPEAT;
    var delays as Dictionary<String, Number> = {} as Dictionary<String, Number>;

    function initialize() {
        var keys = DEFAULT_DELAYS.keys();
        for (var i = 0; i < keys.size(); i++) {
            delays[keys[i]] = DEFAULT_DELAYS[keys[i]] as Number;
        }
    }

    // The mockScenario property, or 0 when it names no scenario.
    static function picked() as Number {
        var value = Properties.getValue("mockScenario");
        return value instanceof Number && value >= 0 && value < COUNT ? value : 0;
    }

    // index runs from 0 to COUNT - 1.
    static function load(index as Number) as MockScenario or Null {
        var ids = [
            Rez.JsonData.MockP1, Rez.JsonData.MockP2, Rez.JsonData.MockP3, Rez.JsonData.MockP4,
            Rez.JsonData.MockP5, Rez.JsonData.MockP6, Rez.JsonData.MockP7, Rez.JsonData.MockP8,
            Rez.JsonData.MockP9, Rez.JsonData.MockP10, Rez.JsonData.MockP11, Rez.JsonData.MockP12,
            Rez.JsonData.MockP13, Rez.JsonData.MockP14, Rez.JsonData.MockP15, Rez.JsonData.MockP16,
            Rez.JsonData.MockE1, Rez.JsonData.MockE2, Rez.JsonData.MockE3, Rez.JsonData.MockE4,
            Rez.JsonData.MockL1, Rez.JsonData.MockL2, Rez.JsonData.MockL3,
            Rez.JsonData.MockG1, Rez.JsonData.MockG2, Rez.JsonData.MockG3, Rez.JsonData.MockG4,
            Rez.JsonData.MockG5, Rez.JsonData.MockG6, Rez.JsonData.MockG7, Rez.JsonData.MockG8
        ] as Array<ResourceId>;
        return parse(WatchUi.loadResource(ids[index]));
    }

    // Null for anything but the shape above, so a typo fails the scenario test rather than a run: an unknown key, a
    // handle used twice, or a frame that Jbd.decodeBasic rejects.
    static function parse(value as Object or Null) as MockScenario or Null {
        if (!(value instanceof Dictionary) || !only(value, ["bmses", "frames", "then", "delays"] as Array<String>)) {
            return null;
        }
        var scenario = new MockScenario();
        var bmses = value.get("bmses") as Object?;
        var frames = value.get("frames") as Object?;
        var then = value.get("then") as Object?;
        var delays = value.get("delays") as Object?;
        if (!(bmses == null || bmses instanceof Array) || !(frames == null || frames instanceof Array)
                || !(delays == null || delays instanceof Dictionary)) {
            return null;
        }
        var entries = (bmses != null ? bmses : []) as Array<Object?>;
        for (var i = 0; i < entries.size(); i++) {
            var bms = MockBms.parse(entries[i]);
            if (bms == null || scenario.indexOf(bms.handle) >= 0) {
                return null;
            }
            scenario.bmses.add(bms);
        }
        var hexes = (frames != null ? frames : []) as Array<Object?>;
        for (var i = 0; i < hexes.size(); i++) {
            var frame = hexes[i] instanceof String ? bytes(hexes[i] as String) : null;
            if (frame == null || Jbd.decodeBasic(frame) == null) {
                return null;
            }
            scenario.frames.add(frame);
        }
        var ends = ["repeat", "silent", "drop"] as Array<String>;
        scenario.then = then == null ? REPEAT : indexOfString(ends, then);
        if (scenario.then < 0) {
            return null;
        }
        if (delays != null) {
            var given = delays as Dictionary;
            if (!only(given, DEFAULT_DELAYS.keys())) {
                return null;
            }
            var keys = given.keys();
            for (var i = 0; i < keys.size(); i++) {
                var delay = given[keys[i]] as Object?;
                if (!(delay instanceof Number)) {
                    return null;
                }
                scenario.delays[keys[i] as String] = delay;
            }
        }
        return scenario;
    }

    // Writes the chosen BMSes and their cycles through BmsStore, in the file's order, and makes the first current, so
    // last names the first entry of bmses. A Storage that holds a chosen BMS already keeps it, so a relaunch keeps what
    // the app saved. launch is UTC s (D3).
    function seed(store as BmsStore, launch as Number) as Void {
        if (store.list().size() > 0) {
            return;
        }
        var current = null as String or Null;
        for (var i = 0; i < bmses.size(); i++) {
            var bms = bmses[i];
            if (!bms.chosen) {
                continue;
            }
            var key = store.choose(bms.name, bms.handle);
            if (current == null) {
                current = key;
            }
            if (bms.cycle.size() > 0) {
                var cycle = [] as Array<Snapshot>;
                for (var j = 0; j < bms.cycle.size(); j++) {
                    var s = bms.cycle[j];
                    cycle.add(new Snapshot(launch + s.time, s.remaining, s.nominal, s.soc, s.current, s.voltage,
                        s.state));
                }
                store.saveCycle(key, cycle);
            }
        }
        if (current != null) {
            store.setCurrent(current);
        }
    }

    function delay(name as String) as Number {
        return delays[name] as Number;
    }

    // The index of the BMS with this handle, or -1.
    function indexOf(handle as Object or Null) as Number {
        for (var i = 0; i < bmses.size(); i++) {
            if (bmses[i].handle.equals(handle)) {
                return i;
            }
        }
        return -1;
    }

    // Whether every key of value is one of keys. MockBms.parse uses it too.
    static function only(value as Dictionary, keys as Array<String>) as Boolean {
        var present = value.keys();
        for (var i = 0; i < present.size(); i++) {
            if (indexOfString(keys, present[i] as Object?) < 0) {
                return false;
            }
        }
        return true;
    }

    private static function indexOfString(strings as Array<String>, value as Object?) as Number {
        for (var i = 0; i < strings.size(); i++) {
            if (strings[i].equals(value)) {
                return i;
            }
        }
        return -1;
    }

    // Upper-case hex digits in pairs; null for anything else.
    private static function bytes(hex as String) as ByteArray or Null {
        var chars = hex.toCharArray();
        if (chars.size() % 2 != 0) {
            return null;
        }
        var decoded = []b;
        for (var i = 0; i < chars.size(); i += 2) {
            var high = "0123456789ABCDEF".find(chars[i].toString());
            var low = "0123456789ABCDEF".find(chars[i + 1].toString());
            if (high == null || low == null) {
                return null;
            }
            decoded.add(high * 16 + low);
        }
        return decoded;
    }
}

// Replays a scenario as BleLink behaves (D21): it holds a scan and a connect until the registration, reports a BMS
// only while a scan is wanted and the BMS isn't connected, answers only R26's request, in chunks of at most 20 bytes
// (probe Q6), and after release() calls back only for scan-state changes and a registration still pending, as BleLink
// can. With timed false, nothing runs until the caller calls run(), as unit tests can't wait for a Timer.
(:mock)
class MockLink {

    // A BMS advertises about once a second.
    static const ADVERTISE_MS = 1000;
    static const CHUNK = 20;
    // Timer.start's shortest wait.
    static const MIN_WAIT_MS = 50;

    // Event kinds.
    static const REGISTERED = 0;
    static const SCAN_STATE = 1;  // argument 1 for scanning, 0 for off
    static const FOUND = 2;       // argument: the BMS
    static const CONNECTED = 3;   // argument: the BMS
    static const READY = 4;
    static const REPLY = 5;       // argument: the frame
    static const DROPPED = 6;     // argument: the BMS

    private var scenario as MockScenario;
    private var listener as LinkListener;
    private var timer as Timer.Timer or Null;
    private var origin as Number;
    // ms since initialize, as an untimed replay has reached it.
    private var now as Number = 0;
    // [due ms, kind, argument], by due time; events due together keep the order they were scheduled in.
    private var events as Array<[Number, Number, Number]> = [] as Array<[Number, Number, Number]>;
    private var registered as Boolean = false;
    private var scanWanted as Boolean = false;
    // A connect that waits for the registration.
    private var held as Handle or Null;
    // The paired BMS, or -1.
    private var paired as Number = -1;
    private var connected as Boolean = false;
    // BMSes whose connection dropped: out of range for the rest of the run.
    private var gone as Array<Boolean> = [] as Array<Boolean>;
    // Requests answered from the frames so far.
    private var answered as Number = 0;

    function initialize(scenario as MockScenario, timed as Boolean) {
        self.scenario = scenario;
        listener = new MockSilentListener();
        timer = timed ? new Timer.Timer() : null;
        origin = System.getTimer();
        for (var i = 0; i < scenario.bmses.size(); i++) {
            gone.add(false);
        }
        schedule(scenario.delay("register"), REGISTERED, 0);
    }

    function setListener(listener as LinkListener) as Void {
        self.listener = listener;
    }

    function scan(on as Boolean) as Void {
        scanWanted = on;
        if (registered) {
            setScanState(on);
        }
    }

    function connect(handle as Handle) as Void {
        if (registered) {
            pair(handle);
        } else {
            held = handle;
        }
    }

    function enableNotifications() as Void {
        if (connected) {
            schedule(scenario.delay("ready"), READY, 0);
        }
    }

    function write(bytes as ByteArray) as Void {
        if (!connected || !same(bytes, Jbd.REQUEST_BASIC)) {
            return;
        }
        var count = scenario.frames.size();
        if (answered < count) {
            schedule(scenario.delay("reply"), REPLY, answered);
            answered++;
        } else if (scenario.then == MockScenario.REPEAT && count > 0) {
            schedule(scenario.delay("reply"), REPLY, count - 1);
        } else if (scenario.then == MockScenario.DROP) {
            schedule(scenario.delay("reply"), DROPPED, paired);
        }
    }

    function release() as Void {
        scanWanted = false;
        held = null;
        if (registered) {
            setScanState(false);
        }
        unpair();
    }

    // Delivers every event due by until, in order, with any that they schedule in time; untimed, the replay then
    // stands at until.
    function run(until as Number) as Void {
        while (events.size() > 0 && events[0][0] <= until) {
            var event = events[0];
            events = events.slice(1, null);
            if (event[0] > now) {
                now = event[0];
            }
            deliver(event[1], event[2]);
        }
        if (until > now) {
            now = until;
        }
        arm();
    }

    function fire() as Void {
        run(elapsed());
    }

    private function deliver(kind as Number, argument as Number) as Void {
        if (kind == REGISTERED) {
            // BleLink's order: the held scan and connect start before the listener hears (WP13).
            registered = true;
            if (scanWanted) {
                setScanState(true);
            }
            var handle = held;
            held = null;
            if (handle != null) {
                pair(handle);
            }
            listener.onRegistered(true);
        } else if (kind == SCAN_STATE) {
            listener.onScanState(argument == 1, true);
        } else if (kind == FOUND) {
            if (!inRange(argument)) {
                return;
            }
            schedule(ADVERTISE_MS, FOUND, argument);
            // A connected BMS doesn't advertise (R33).
            if (!(connected && paired == argument)) {
                var bms = scenario.bmses[argument];
                listener.onFound(bms.name, bms.rssi as Number, bms.handle);
            }
        } else if (kind == CONNECTED) {
            connected = true;
            listener.onConnected();
        } else if (kind == READY) {
            listener.onReady();
        } else if (kind == REPLY) {
            var frame = scenario.frames[argument];
            // A listener that releases the BMS mid-frame gets no more of it.
            for (var at = 0; at < frame.size() && connected; at += CHUNK) {
                listener.onChunk(frame.slice(at, at + CHUNK < frame.size() ? at + CHUNK : frame.size()));
            }
        } else if (kind == DROPPED) {
            // The pairing stays, as BleLink keeps it (R29), but this BMS never comes back.
            connected = false;
            gone[argument] = true;
            cancel([CONNECTED, READY, REPLY, DROPPED] as Array<Number>);
            listener.onDisconnected();
        }
    }

    // A scan-state change, confirmed after the scan delay; a scan whose change is never confirmed finds nothing.
    private function setScanState(on as Boolean) as Void {
        cancel([FOUND] as Array<Number>);
        var delay = scenario.delay("scan");
        schedule(delay, SCAN_STATE, on ? 1 : 0);
        if (!on || delay < 0) {
            return;
        }
        for (var i = 0; i < scenario.bmses.size(); i++) {
            if (inRange(i)) {
                schedule(scenario.delay("found"), FOUND, i);
            }
        }
    }

    // pairDevice: a BMS out of range never connects, as on the watch.
    private function pair(handle as Handle) as Void {
        unpair();
        paired = scenario.indexOf(handle);
        if (paired >= 0 && inRange(paired)) {
            schedule(scenario.delay("connect"), CONNECTED, paired);
        }
    }

    private function unpair() as Void {
        paired = -1;
        connected = false;
        cancel([CONNECTED, READY, REPLY, DROPPED] as Array<Number>);
    }

    private function inRange(bms as Number) as Boolean {
        return scenario.bmses[bms].rssi != null && !gone[bms];
    }

    private function schedule(delay as Number, kind as Number, argument as Number) as Void {
        if (delay < 0) {
            return;
        }
        var due = elapsed() + delay;
        var at = events.size();
        while (at > 0 && events[at - 1][0] > due) {
            at--;
        }
        var later = events.slice(at, null);
        events = events.slice(0, at);
        events.add([due, kind, argument] as [Number, Number, Number]);
        events.addAll(later);
        arm();
    }

    private function cancel(kinds as Array<Number>) as Void {
        var kept = [] as Array<[Number, Number, Number]>;
        for (var i = 0; i < events.size(); i++) {
            if (kinds.indexOf(events[i][1]) < 0) {
                kept.add(events[i]);
            }
        }
        events = kept;
    }

    private function elapsed() as Number {
        return timer != null ? System.getTimer() - origin : now;
    }

    // One Timer for the next event, however many are pending: an app may run only a few Timers, and the app has its own
    // (D3).
    private function arm() as Void {
        var timer = self.timer;
        if (timer == null) {
            return;
        }
        timer.stop();
        if (events.size() > 0) {
            var wait = events[0][0] - elapsed();
            timer.start(method(:fire), wait > MIN_WAIT_MS ? wait : MIN_WAIT_MS, false);
        }
    }

    private function same(a as ByteArray, b as ByteArray) as Boolean {
        if (a.size() != b.size()) {
            return false;
        }
        for (var i = 0; i < a.size(); i++) {
            if (a[i] != b[i]) {
                return false;
            }
        }
        return true;
    }
}

// MockLink's listener until setListener. As with BleLink's SilentListener, the mock build needs some class that defines
// these methods, or monkeyc reports MockLink's listener calls as undefined symbols.
(:mock)
class MockSilentListener {

    function initialize() {
    }

    function onRegistered(ok as Boolean) as Void {
    }

    function onScanState(scanning as Boolean, ok as Boolean) as Void {
    }

    function onFound(name as String or Null, rssi as Number, handle as Handle) as Void {
    }

    function onConnected() as Void {
    }

    function onReady() as Void {
    }

    function onChunk(bytes as ByteArray) as Void {
    }

    function onDisconnected() as Void {
    }
}

// The mock build's link factory: the picked scenario, seeded into Storage first, with times counted back from now.
(:mock)
function makeLink() as Link {
    var index = MockScenario.picked();
    var loaded = MockScenario.load(index);
    if (loaded == null) {
        System.println("MockLink: scenario " + index + " doesn't parse");
    }
    var scenario = loaded != null ? loaded : new MockScenario();
    scenario.seed(new BmsStore(), Time.now().value());
    return new MockLink(scenario, true);
}
