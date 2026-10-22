import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;

// The session reads time only from its clock (D3): SystemClock in the app, a fake in tests.
typedef Clock as interface {
    function nowMs() as Number;   // System.getTimer()
    function nowUtc() as Number;  // Time.now().value()
};

// The app's Clock. Builds without the test fake also need some class that defines these methods, or monkeyc reports
// the session's clock calls as undefined symbols.
class SystemClock {

    function initialize() {
    }

    function nowMs() as Number {
        return System.getTimer();
    }

    function nowUtc() as Number {
        return Time.now().value();
    }
}

// One BMS advertising in the list: its advertisements merged by equals, with the latest name and signal (D35).
class Sighting {
    var name as String or Null;  // the latest name an advertisement reported
    var rssi as Number;
    var handle as Handle;
    var key as String or Null;   // the saved BMS whose handle equals it, or null

    function initialize(name as String or Null, rssi as Number, handle as Handle, key as String or Null) {
        self.name = name;
        self.rssi = rssi;
        self.handle = handle;
        self.key = key;
    }
}

// The BLE session with one BMS (R1, R13, R28 to R30, R32, R33, R35, R36, D7, D8, D31). The app's 1 s timer calls
// tick, which runs every timeout (D3), and the link calls the LinkListener methods. A session runs from the first
// reading until suspend, close, or openList, across drops the watch restores; each session adds one snapshot to the
// BMS's cycle. All times are ms from clock.nowMs(), compared as differences, as System.getTimer() wraps.
class BmsSession {

    // D8
    static const POLL_MS = 5000;
    static const RESEND_MS = 3000;
    static const MISSES_TRYING = 2;
    static const LOST_MS = 10000;
    static const SWITCH_MS = 2000;
    static const STUCK_MS = 5000;
    static const LIST_WAIT_MS = 10000;
    // D7
    static const SAVE_MS = 60000;

    private var link as Link;
    private var store as BmsStore;
    private var clock as Clock;

    // The BMS the session is for: the current one, and from a connect on, the one it connects to.
    private var bms as String or Null = null;

    // R32: when the registration was requested, until it's confirmed.
    private var registerSince as Number or Null;
    private var registered as Boolean = false;
    // The scan state last requested, and whether a confirmation reported a failure since.
    private var scanOn as Boolean = false;
    private var scanFailed as Boolean = false;
    // R32: each unconfirmed scan-state request, [state, when it reached the watch], oldest first.
    private var waits as Array<[Boolean, Number]> = [] as Array<[Boolean, Number]>;
    // Holds until a reply.
    private var stuck as Boolean = false;

    // R36: a search waits for one connect, then ignores results until the next search.
    private var searching as Boolean = false;
    private var searchSince as Number = 0;
    // The chosen BMSes heard in this search, by key.
    private var heard as Dictionary<String, Handle> = {} as Dictionary<String, Handle>;

    // A connect was issued and not released.
    private var paired as Boolean = false;
    private var connected as Boolean = false;
    // Notifications are on, so the poll runs.
    private var ready as Boolean = false;
    // D42: one request at a time.
    private var pending as Boolean = false;
    private var sentAt as Number = 0;
    private var missed as Number = 0;
    // From a reply until the second missed reply in a row, a drop, or the session's end.
    private var live as Boolean = false;
    // D8: when trying began, the search's start or the first missed reply; null while replies arrive.
    private var tryingSince as Number or Null = null;
    private var buffer as FrameBuffer;

    // This session's latest reading, and the sum and count of every reading's current for the mean (R1).
    private var latest as Reading or Null = null;
    private var latestUtc as Number = 0;
    private var total as Long = 0l;
    private var count as Number = 0;
    // D7: the cycle as it was at the session's start, which every save appends the session's snapshot to.
    private var base as Array<Snapshot> = [] as Array<Snapshot>;
    private var savedAt as Number = 0;
    private var unsaved as Boolean = false;

    // R33: the list's rows in the order found, and the rows as the last listEntries returned them, [name, handle].
    private var listing as Boolean = false;
    private var listSince as Number = 0;
    private var sightings as Array<Sighting> = [] as Array<Sighting>;
    private var listed as Array<[String, Handle]> = [] as Array<[String, Handle]>;

    // D44: what the pages last drew from.
    private var changed as Boolean = true;
    private var drawnStatus as Status = STATUS_TRYING;
    private var drawnWaited as Boolean = false;
    private var drawnMinute as Number;

    function initialize(link as Link, store as BmsStore, clock as Clock) {
        self.link = link;
        self.store = store;
        self.clock = clock;
        buffer = new FrameBuffer();
        // BleLink registers its profile as it's created, just before the session (D17, D21).
        registerSince = clock.nowMs();
        drawnMinute = clock.nowUtc() / 60;
        link.setListener(self);
    }

    // onActive and launch: searches for the current BMS (R28, R36).
    function resume() as Void {
        end();
        search();
    }

    // onInactive: saves the snapshot and releases the link (R28).
    function suspend() as Void {
        end();
    }

    // onStop: as suspend.
    function close() as Void {
        end();
    }

    // R33: a connected BMS doesn't advertise, so the list releases it.
    function openList() as Void {
        end();
        listing = true;
        listSince = clock.nowMs();
        scan(true);
    }

    // START in the list: clears the rows; the scan runs on.
    function rescan() as Void {
        if (!listing) {
            return;
        }
        sightings = [] as Array<Sighting>;
        listed = [] as Array<[String, Handle]>;
        listSince = clock.nowMs();
        changed = true;
        scan(true);
    }

    // A tap on row, an index into the last listEntries: saves the BMS under the name the row showed (D43), closes
    // the list, and connects with the scan on (R13). Only going live makes it current (D37).
    function choose(row as Number) as Void {
        if (!listing || row < 0 || row >= listed.size()) {
            return;
        }
        var entry = listed[row];
        var key = store.choose(entry[0], entry[1]);
        closeRows();
        tryingSince = clock.nowMs();
        connect(key, entry[1]);
    }

    // BACK in the list: searches for the current BMS again, on the list's scan.
    function closeList() as Void {
        if (!listing) {
            return;
        }
        closeRows();
        search();
    }

    // Every second: the 2 s switch, R32's deadlines, the poll, and the 60 s save. True when a page should redraw
    // (D44).
    function tick() as Boolean {
        var now = clock.nowMs();
        var since = registerSince;
        if (since != null && now - since >= STUCK_MS) {
            stuck = true;
            registerSince = null;
        }
        // Each wait turns STUCK once, so a reply that clears it isn't undone by the same wait.
        while (waits.size() > 0 && now - waits[0][1] >= STUCK_MS) {
            stuck = true;
            waits = waits.slice(1, null);
        }
        fallBack();
        poll(now);
        if (unsaved && now - savedAt >= SAVE_MS) {
            save();
        }
        var status = status();
        var waited = listWaited();
        var minute = clock.nowUtc() / 60;
        var redraw = changed || status != drawnStatus || waited != drawnWaited || minute != drawnMinute;
        changed = false;
        drawnStatus = status;
        drawnWaited = waited;
        drawnMinute = minute;
        return redraw;
    }

    // R35 and D8.
    function status() as Status {
        if (stuck) {
            return STATUS_STUCK;
        }
        if (live) {
            return STATUS_LIVE;
        }
        var since = tryingSince;
        if (since != null && clock.nowMs() - since >= LOST_MS) {
            return STATUS_LOST;
        }
        return STATUS_TRYING;
    }

    function key() as String or Null {
        return bms;
    }

    // This session's latest reading; it stays through a drop, frozen (R35).
    function reading() as Reading or Null {
        return latest;
    }

    // R1 and D16: the latest reading's time, capacities, SoC, and voltage, with the mean of every reading's current.
    function liveSnapshot() as Snapshot or Null {
        var reading = latest;
        if (reading == null || count == 0) {
            return null;
        }
        var mean = Math.round(total.toDouble() / count).toNumber();
        return new Snapshot(latestUtc, reading.remaining, reading.nominal, reading.soc, mean, reading.voltage,
            Cycle.stateOf(mean, reading.soc));
    }

    // [name, rssi, current] for each row, strongest first, with equal signals in the order found, as Pages.list
    // sorts them, so choose's index matches the drawn row (D35).
    function listEntries() as Array<[String, Number, Boolean]> {
        var entries = [] as Array<[String, Number, Boolean]>;
        var rows = [] as Array<[String, Handle]>;
        var names = rowNames();
        // R33 and D37: the last BMS that was live, not one the session is connecting to.
        var currentKey = store.currentKey();
        for (var i = 0; i < sightings.size(); i++) {
            var sighting = sightings[i];
            var at = entries.size();
            while (at > 0 && entries[at - 1][1] < sighting.rssi) {
                at--;
            }
            var key = sighting.key;
            var current = key != null && key.equals(currentKey);
            entries = entries.slice(0, at).add([names[i], sighting.rssi, current] as [String, Number, Boolean])
                .addAll(entries.slice(at, null));
            rows = rows.slice(0, at).add([names[i], sighting.handle] as [String, Handle]).addAll(rows.slice(at, null));
        }
        listed = rows;
        return entries;
    }

    // R33: 10 s into the list's scan with no row.
    function listWaited() as Boolean {
        return listing && sightings.size() == 0 && clock.nowMs() - listSince >= LIST_WAIT_MS;
    }

    // LinkListener

    function onRegistered(ok as Boolean) as Void {
        registerSince = null;
        if (!ok) {
            stuck = true;
            return;
        }
        registered = true;
        // BleLink starts a held scan before it reports the registration (WP13).
        if (scanOn) {
            waits.add([true, clock.nowMs()] as [Boolean, Number]);
        }
    }

    // R32: a confirmation of the latest requested state answers every wait. One of an earlier state answers the
    // oldest wait for that state and every older one, so the deadline moves to the next request's time; with no wait
    // for its state, it answers nothing, as release's stop of a scan already off is no request. A failure, whatever
    // state it reports, turns STUCK, ends every wait, and has the scan asked for again.
    function onScanState(scanning as Boolean, ok as Boolean) as Void {
        if (!ok) {
            stuck = true;
            scanFailed = true;
            waits = [] as Array<[Boolean, Number]>;
            return;
        }
        if (scanning == scanOn) {
            scanFailed = false;
            waits = [] as Array<[Boolean, Number]>;
            return;
        }
        for (var i = 0; i < waits.size(); i++) {
            if (waits[i][0] == scanning) {
                waits = waits.slice(i + 1, null);
                return;
            }
        }
    }

    function onFound(name as String or Null, rssi as Number, handle as Handle) as Void {
        if (listing) {
            sight(name, rssi, handle);
            return;
        }
        if (!searching) {
            return;
        }
        // R36: a BMS that wasn't chosen never connects outside the list.
        var key = store.keyOf(handle);
        if (key == null) {
            return;
        }
        takeName(key, name);
        if (key.equals(bms)) {
            connect(key, handle);
            return;
        }
        heard.put(key, handle);
        fallBack();
    }

    // The first connection, or the watch's own reconnect after a drop, which continues the session (R29, D31).
    function onConnected() as Void {
        if (!paired) {
            return;
        }
        connected = true;
        ready = false;
        pending = false;
        buffer.reset();
        // R13: the scan runs until the connection is up.
        scan(false);
        link.enableNotifications();
    }

    // D42: the first request goes from the CCCD write's callback.
    function onReady() as Void {
        if (!connected) {
            return;
        }
        ready = true;
        send();
    }

    function onChunk(bytes as ByteArray) as Void {
        if (!connected) {
            return;
        }
        var frame = buffer.add(bytes);
        var reading = frame != null ? Jbd.decodeBasic(frame) : null;
        if (reading != null) {
            answer(reading);
        }
    }

    // R29: the pairing stays, with no release and no new scan; the values freeze and the dot turns orange.
    function onDisconnected() as Void {
        if (!paired) {
            return;
        }
        connected = false;
        ready = false;
        pending = false;
        missed = 0;
        live = false;
        // Missed replies have usually begun trying already: the watch reports a drop 11 to 16 s after the last one.
        if (tryingSince == null) {
            tryingSince = clock.nowMs();
        }
        buffer.reset();
    }

    // The helpers below change the session's state before they call the link, which may answer at once.

    // R36: searches for the current BMS on a running or new scan.
    private function search() as Void {
        bms = store.currentKey();
        searching = true;
        searchSince = clock.nowMs();
        heard = {} as Dictionary<String, Handle>;
        tryingSince = searchSince;
        changed = true;
        scan(true);
    }

    // R36: from 2 s into a search, the most recently used chosen BMS heard so far.
    private function fallBack() as Void {
        if (!searching || heard.isEmpty() || clock.nowMs() - searchSince < SWITCH_MS) {
            return;
        }
        var saved = store.list();
        for (var i = 0; i < saved.size(); i++) {
            var handle = heard.get(saved[i].key);
            if (handle != null) {
                connect(saved[i].key, handle);
                return;
            }
        }
    }

    // R13: pairDevice on a fresh scan result, once per search; BleLink unpairs before every pair.
    private function connect(key as String, handle as Handle) as Void {
        bms = key;
        searching = false;
        heard = {} as Dictionary<String, Handle>;
        paired = true;
        changed = true;
        link.connect(handle);
    }

    // D42: one request at a time; the next goes 5 s after the last send once its reply has arrived, and a request
    // with no reply in 3 s is resent until a reply comes or the link drops.
    private function poll(now as Number) as Void {
        if (!connected || !ready) {
            return;
        }
        if (!pending) {
            if (now - sentAt >= POLL_MS) {
                send();
            }
            return;
        }
        if (now - sentAt < RESEND_MS) {
            return;
        }
        missed++;
        if (tryingSince == null) {
            tryingSince = now;
        }
        if (missed >= MISSES_TRYING) {
            live = false;
        }
        send();
    }

    // R26: the only command the app sends.
    private function send() as Void {
        pending = true;
        sentAt = clock.nowMs();
        link.write(Jbd.REQUEST_BASIC);
    }

    // A reply: the first one of a session makes its BMS current and most recently used (D37) and starts the cycle
    // the session's saves build on (D7).
    private function answer(reading as Reading) as Void {
        var key = bms;
        if (key == null) {
            return;
        }
        if (latest == null) {
            store.setCurrent(key);
            base = store.cycle(key);
            savedAt = clock.nowMs();
        }
        latest = reading;
        latestUtc = clock.nowUtc();
        total += reading.current;
        count++;
        unsaved = true;
        pending = false;
        missed = 0;
        live = true;
        tryingSince = null;
        stuck = false;
        changed = true;
    }

    // D7: the cycle at the session's start with the session's one snapshot; saving again replaces that snapshot.
    private function save() as Void {
        var key = bms;
        var snapshot = liveSnapshot();
        if (key == null || snapshot == null) {
            return;
        }
        store.saveCycle(key, Cycle.append(base, snapshot));
        savedAt = clock.nowMs();
        unsaved = false;
    }

    // D31: ends the session, the search, or the list: saves the snapshot and releases the link. The key stays, as
    // the pages keep showing its BMS.
    private function end() as Void {
        if (unsaved) {
            save();
        }
        // Release also stops a scan that's already off; whether the watch confirms that is unmeasured, so it's no
        // request.
        if (paired || scanOn) {
            paired = false;
            if (scanOn) {
                request(false);
            }
            link.release();
        }
        connected = false;
        ready = false;
        pending = false;
        missed = 0;
        live = false;
        tryingSince = null;
        buffer.reset();
        searching = false;
        heard = {} as Dictionary<String, Handle>;
        latest = null;
        total = 0l;
        count = 0;
        base = [] as Array<Snapshot>;
        unsaved = false;
        closeRows();
        changed = true;
    }

    private function closeRows() as Void {
        listing = false;
        sightings = [] as Array<Sighting>;
        listed = [] as Array<[String, Handle]>;
        changed = true;
    }

    // Asking for the state the scan is in sends nothing, unless a confirmation failed since (R33's START).
    private function scan(on as Boolean) as Void {
        if (on != scanOn || scanFailed) {
            request(on);
            link.scan(on);
        }
    }

    // R32: each request waits 5 s for its confirmation; a request BleLink holds starts its wait at the registration.
    private function request(on as Boolean) as Void {
        scanOn = on;
        scanFailed = false;
        if (registered) {
            waits.add([on, clock.nowMs()] as [Boolean, Number]);
        }
    }

    // D35: one row per handle, with the latest signal and any reported name.
    private function sight(name as String or Null, rssi as Number, handle as Handle) as Void {
        changed = true;
        for (var i = 0; i < sightings.size(); i++) {
            var sighting = sightings[i];
            if (handle.equals(sighting.handle)) {
                sighting.rssi = rssi;
                var key = sighting.key;
                if (name != null && !name.equals(sighting.name)) {
                    sighting.name = name;
                    if (key != null) {
                        takeName(key, name);
                    }
                }
                return;
            }
        }
        var key = store.keyOf(handle);
        if (key != null) {
            takeName(key, name);
        }
        sightings.add(new Sighting(name, rssi, handle, key));
    }

    // D18: a name a scan reports replaces the saved BMS's name, in its place; no name keeps it.
    private function takeName(key as String, name as String or Null) as Void {
        if (name == null) {
            return;
        }
        var saved = store.list();
        var at = Stored.indexOf(saved, key);
        if (at >= 0 && !name.equals(saved[at].name)) {
            store.rename(key, name);
        }
    }

    // D43: each row's name in the order found: its latest reported name, else its saved name, else BMS <n> with the
    // smallest n no saved BMS and no earlier nameless row has (D18, D29).
    private function rowNames() as Array<String> {
        var saved = store.list();
        var taken = [] as Array<String>;
        for (var i = 0; i < saved.size(); i++) {
            taken.add(saved[i].name);
        }
        var names = [] as Array<String>;
        for (var i = 0; i < sightings.size(); i++) {
            var sighting = sightings[i];
            var name = sighting.name;
            var at = Stored.indexOf(saved, sighting.key);
            if (name == null && at >= 0) {
                name = saved[at].name;
            }
            if (name == null) {
                var n = 1;
                while (contains(taken, "BMS " + n)) {
                    n++;
                }
                name = "BMS " + n;
                taken.add(name);
            }
            names.add(name);
        }
        return names;
    }

    private function contains(names as Array<String>, name as String) as Boolean {
        for (var i = 0; i < names.size(); i++) {
            if (names[i].equals(name)) {
                return true;
            }
        }
        return false;
    }
}
