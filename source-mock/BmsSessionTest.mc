import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

// The session against FakeLink and a fake clock (D3, D8). Times are ms after the clock's start; the BMSes are
// StoreCases.seed's, "JBD-<n>" with handle "h<n>" under key n. Expected values come from the register, not from the
// code under test.

// System.getTimer() and the UTC time as the test sets them.
(:test)
class SessionClock {
    // Any value: the session only measures time between its own readings of the clock.
    static const START_MS = 5000000;
    // 1 s before System.getTimer() passes the largest Number and wraps to the smallest.
    static const ROLLOVER_MS = 0x7FFFFFFF - 999;

    // System.getTimer() at elapsed 0.
    var origin as Number = START_MS;
    var ms as Number = START_MS;

    function initialize() {
    }

    function nowMs() as Number {
        return ms;
    }

    function nowUtc() as Number {
        return utcAt(ms - origin);
    }

    // Mon 19 October 2026 09:00:00 UTC, plus whole seconds.
    static function utcAt(elapsed as Number) as Number {
        return CycleCases.at(0, 9, 0) + elapsed / 1000;
    }
}

// A session on FakeLink, a SessionClock, and the simulator's Storage, which the test's Sandbox clears first.
(:test)
class SessionRun {
    var link as FakeLink;
    var clock as SessionClock;
    var store as BmsStore;
    var session as BmsSession;

    // registered: the link confirms its profile registration right after the session sets itself as listener.
    function initialize(registered as Boolean) {
        link = new FakeLink();
        clock = new SessionClock();
        store = new BmsStore();
        session = new BmsSession(link, store, clock);
        if (registered) {
            link.events().onRegistered(true);
        }
    }

    // Sets the clock to elapsed ms after the start, then ticks as the app's 1 s timer does.
    function at(elapsed as Number) as Boolean {
        to(elapsed);
        return session.tick();
    }

    // Sets the clock without a tick, for a callback at that time.
    function to(elapsed as Number) as Void {
        clock.ms = clock.origin + elapsed;
    }

    function found(name as String or Null, rssi as Number, handle as String) as Void {
        link.events().onFound(name, rssi, handle);
    }

    // A reply as the watch delivers it, in notifications of at most 20 bytes (probe Q6).
    function reply(frame as ByteArray) as Void {
        for (var at = 0; at < frame.size(); at += 20) {
            link.events().onChunk(frame.slice(at, at + 20 < frame.size() ? at + 20 : null));
        }
    }

    // Ticks every second from from to to, inclusive, answering each request at once with REPLY.
    function answerEvery(from as Number, to as Number) as Void {
        for (var elapsed = from; elapsed <= to; elapsed += 1000) {
            at(elapsed);
            if (link.take().find("request") != null) {
                reply(JbdFrames.REPLY);
            }
        }
    }

    // At the clock's time: resumes, hears h1, connects, and enables notifications, which sends the first request.
    // The calls so far are taken.
    function connect() as Void {
        session.resume();
        found("JBD-1", -60, "h1");
        link.events().onConnected();
        link.events().onReady();
        link.take();
    }
}

// A result from a new scan: it equals the saved handle, as a fresh ScanResult equals the saved one (R12), but it's
// another object, which prints as its own token.
(:test)
class FreshHandle {
    private var token as String;
    private var saved as String;

    function initialize(token as String, saved as String) {
        self.token = token;
        self.saved = saved;
    }

    function equals(other as Object or Null) as Boolean {
        return saved.equals(other);
    }

    function toString() as String {
        return token;
    }
}

(:test)
module SessionCases {

    // Saves BMSes 1 to count, with BMS 1 current.
    function seed(count as Number) as Void {
        StoreCases.seed(1, count);
        Storage.setValue("last", "1");
    }

    function status(logger as Logger, run as SessionRun, expected as Status) as Boolean {
        return CycleCases.equal(logger, run.session.status(), expected);
    }

    // The list entries as "<name> <rssi>", with " current" for the current BMS, joined by "; ".
    function entries(session as BmsSession) as String {
        var entries = session.listEntries();
        var text = "";
        for (var i = 0; i < entries.size(); i++) {
            text += (i > 0 ? "; " : "") + entries[i][0] + " " + entries[i][1] + (entries[i][2] ? " current" : "");
        }
        return text;
    }

    function snapshot(logger as Logger, actual as Snapshot or Null, expected as Array<Number>) as Boolean {
        if (actual == null) {
            logger.error("no snapshot");
            return false;
        }
        return CycleCases.equal(logger, actual.toArray().toString(), expected.toString());
    }

    // The saved cycle's size and its last snapshot.
    function saved(logger as Logger, store as BmsStore, key as String, size as Number, last as Array<Number> or Null)
            as Boolean {
        var cycle = store.cycle(key);
        var ok = CycleCases.equal(logger, cycle.size(), size);
        if (last != null && cycle.size() > 0) {
            ok = snapshot(logger, cycle[cycle.size() - 1], last) && ok;
        }
        return ok;
    }

    // JbdFrames.REPLY's snapshot at elapsed ms: 26.08 V, -7.54 A, 100.40 of 140.00 Ah, 72%.
    function replySnapshot(elapsed as Number) as Array<Number> {
        return [SessionClock.utcAt(elapsed), 10040, 14000, 72, -754, 2608, STATE_DISCHARGING] as Array<Number>;
    }

    // JbdFrames.DOCUMENT's snapshot at elapsed ms after REPLY's: its own values with the mean of -754 and 0.
    function documentAfterReply(elapsed as Number) as Array<Number> {
        return [SessionClock.utcAt(elapsed), 720, 1000, 72, -377, 5888, STATE_DISCHARGING] as Array<Number>;
    }
}

// R13 and R36: the current BMS connects as soon as it's heard, the scan stops once connected, and the first reply
// makes it current and most recently used (D37).
(:test)
function sessionConnectsToTheCurrentBmsAndGoesLive(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        StoreCases.seed(1, 2);
        Storage.setValue("last", "2");
        var run = new SessionRun(true);
        run.session.resume();
        var ok = CycleCases.equal(logger, run.link.take(), "scan on");
        ok = CycleCases.equal(logger, run.session.key(), "2") && ok;
        ok = SessionCases.status(logger, run, STATUS_TRYING) && ok;
        // R13: the link pairs the advertised result, never the saved handle.
        run.link.events().onFound("JBD-2", -60, new FreshHandle("fresh-2", "h2") as Object as Handle);
        ok = CycleCases.equal(logger, run.link.take(), "connect fresh-2") && ok;
        run.link.events().onConnected();
        ok = CycleCases.equal(logger, run.link.take(), "scan off, notify") && ok;
        ok = SessionCases.status(logger, run, STATUS_TRYING) && ok;
        run.link.events().onReady();
        ok = CycleCases.equal(logger, run.link.take(), "request") && ok;
        ok = CycleCases.equal(logger, StoreCases.listed(run.store), "1=JBD-1; 2=JBD-2") && ok;
        run.reply(JbdFrames.REPLY);
        ok = SessionCases.status(logger, run, STATUS_LIVE) && ok;
        ok = CycleCases.equal(logger, StoreCases.listed(run.store), "2=JBD-2; 1=JBD-1") && ok;
        ok = CycleCases.equal(logger, Storage.getValue("last"), "2") && ok;
        var reading = run.session.reading();
        ok = CycleCases.equal(logger, reading != null ? reading.voltage : null, 2608) && ok;
        return SessionCases.snapshot(logger, run.session.liveSnapshot(), SessionCases.replySnapshot(0)) && ok;
    } finally {
        box.restore();
    }
}

// R13: pairDevice runs once per search, though the BMS advertises every second until the scan stops at onConnected.
(:test)
function sessionStopsTheScanOnlyOnceConnected(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.session.resume();
        run.found("JBD-1", -60, "h1");
        var ok = CycleCases.equal(logger, run.link.take(), "scan on, connect h1");
        run.at(1000);
        run.found("JBD-1", -61, "h1");
        run.at(2000);
        run.at(5000);
        ok = CycleCases.equal(logger, run.link.take(), "") && ok;
        run.link.events().onConnected();
        return CycleCases.equal(logger, run.link.take(), "scan off, notify") && ok;
    } finally {
        box.restore();
    }
}

// R36: with the current BMS unheard for 2 s, the most recently used chosen BMS heard so far connects, and the search
// ends there, even when the current one is heard next.
(:test)
function sessionSwitchesAt2sToTheMostRecentlyUsedBmsHeard(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(3);
        var run = new SessionRun(true);
        run.session.resume();
        run.link.take();
        run.to(500);
        run.found("JBD-3", -50, "h3");
        run.found("JBD-2", -70, "h2");
        run.at(1999);
        var ok = CycleCases.equal(logger, run.link.take(), "");
        ok = CycleCases.equal(logger, run.session.key(), "1") && ok;
        run.at(2000);
        ok = CycleCases.equal(logger, run.link.take(), "connect h2") && ok;
        ok = CycleCases.equal(logger, run.session.key(), "2") && ok;
        ok = SessionCases.status(logger, run, STATUS_TRYING) && ok;
        run.found("JBD-1", -40, "h1");
        return CycleCases.equal(logger, run.link.take(), "") && ok;
    } finally {
        box.restore();
    }
}

// R36: past 2 s, another chosen BMS connects as soon as it's heard.
(:test)
function sessionSwitchesToAChosenBmsFirstHeardAfter2s(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(2);
        var run = new SessionRun(true);
        run.session.resume();
        run.link.take();
        run.at(2000);
        run.at(3000);
        var ok = CycleCases.equal(logger, run.link.take(), "");
        run.to(3500);
        run.found("JBD-2", -70, "h2");
        ok = CycleCases.equal(logger, run.link.take(), "connect h2") && ok;
        return CycleCases.equal(logger, run.session.key(), "2") && ok;
    } finally {
        box.restore();
    }
}

// R36 and D8: an unchosen BMS never connects outside the list, and the dot turns red 10 s after the search began.
(:test)
function sessionIgnoresAnUnchosenBmsAndTurnsLostAt10s(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.session.resume();
        run.link.take();
        run.found("JBD-X", -40, "hX");
        run.at(2000);
        run.at(9999);
        var ok = SessionCases.status(logger, run, STATUS_TRYING);
        run.at(10000);
        ok = SessionCases.status(logger, run, STATUS_LOST) && ok;
        ok = CycleCases.equal(logger, run.link.take(), "") && ok;
        return CycleCases.equal(logger, run.session.key(), "1") && ok;
    } finally {
        box.restore();
    }
}

// D8 and D42: a request with no reply in 3 s is resent, and the next poll comes 5 s after the request answered
// (probe Q7: the first request after idling needed one resend).
(:test)
function sessionGoesLiveOnAReplyToAResend(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.connect();
        run.at(1000);
        run.at(2999);
        var ok = CycleCases.equal(logger, run.link.take(), "");
        run.at(3000);
        ok = CycleCases.equal(logger, run.link.take(), "request") && ok;
        ok = SessionCases.status(logger, run, STATUS_TRYING) && ok;
        run.to(3200);
        run.reply(JbdFrames.REPLY);
        ok = SessionCases.status(logger, run, STATUS_LIVE) && ok;
        run.at(4000);
        run.at(7999);
        ok = CycleCases.equal(logger, run.link.take(), "") && ok;
        run.at(8000);
        return CycleCases.equal(logger, run.link.take(), "request") && ok;
    } finally {
        box.restore();
    }
}

// D8: one missed reply keeps the green dot, the second turns it orange, and 10 s after the first it turns red. A reply
// turns it green again.
(:test)
function sessionTurnsTryingAtTheSecondMissThenLost(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.connect();
        run.reply(JbdFrames.REPLY);
        run.at(5000);
        var ok = CycleCases.equal(logger, run.link.take(), "request");
        run.at(8000);
        ok = CycleCases.equal(logger, run.link.take(), "request") && ok;
        ok = SessionCases.status(logger, run, STATUS_LIVE) && ok;
        run.at(11000);
        ok = CycleCases.equal(logger, run.link.take(), "request") && ok;
        ok = SessionCases.status(logger, run, STATUS_TRYING) && ok;
        run.at(14000);
        run.at(17000);
        ok = CycleCases.equal(logger, run.link.take(), "request, request") && ok;
        run.at(17999);
        ok = SessionCases.status(logger, run, STATUS_TRYING) && ok;
        run.at(18000);
        ok = SessionCases.status(logger, run, STATUS_LOST) && ok;
        run.reply(JbdFrames.REPLY);
        return SessionCases.status(logger, run, STATUS_LIVE) && ok;
    } finally {
        box.restore();
    }
}

// R29 and D31: a drop keeps the pairing and sends nothing; the watch's own reconnect re-enables notifications and
// continues the session, whose mean current spans both connections.
(:test)
function sessionContinuesOneSessionAcrossADrop(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.connect();
        run.reply(JbdFrames.REPLY);
        run.to(1000);
        run.link.events().onDisconnected();
        var ok = SessionCases.status(logger, run, STATUS_TRYING);
        run.at(5000);
        run.at(10999);
        ok = CycleCases.equal(logger, run.link.take(), "") && ok;
        ok = SessionCases.status(logger, run, STATUS_TRYING) && ok;
        run.at(11000);
        ok = SessionCases.status(logger, run, STATUS_LOST) && ok;
        // The values freeze on the latest reading (R35).
        ok = SessionCases.snapshot(logger, run.session.liveSnapshot(), SessionCases.replySnapshot(0)) && ok;
        run.to(80000);
        run.link.events().onConnected();
        ok = CycleCases.equal(logger, run.link.take(), "notify") && ok;
        run.link.events().onReady();
        ok = CycleCases.equal(logger, run.link.take(), "request") && ok;
        run.reply(JbdFrames.DOCUMENT);
        ok = SessionCases.status(logger, run, STATUS_LIVE) && ok;
        var expected = SessionCases.documentAfterReply(80000);
        ok = SessionCases.snapshot(logger, run.session.liveSnapshot(), expected) && ok;
        run.session.suspend();
        return SessionCases.saved(logger, run.store, "1", 1, expected) && ok;
    } finally {
        box.restore();
    }
}

// R32: a scan-state change unconfirmed for 5 s is STUCK.
(:test)
function sessionTurnsStuckWithNoScanStateIn5s(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.link.confirms = false;
        run.session.resume();
        run.at(4999);
        var ok = SessionCases.status(logger, run, STATUS_TRYING);
        run.at(5000);
        return SessionCases.status(logger, run, STATUS_STUCK) && ok;
    } finally {
        box.restore();
    }
}

// R32: a profile registration unconfirmed 5 s after the session starts is STUCK.
(:test)
function sessionTurnsStuckWithNoRegistrationIn5s(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(false);
        run.session.resume();
        run.at(4999);
        var ok = SessionCases.status(logger, run, STATUS_TRYING);
        run.at(5000);
        return SessionCases.status(logger, run, STATUS_STUCK) && ok;
    } finally {
        box.restore();
    }
}

// R32 and WP13: BleLink holds a scan until the registration, so its 5 s start there.
(:test)
function sessionTimesAHeldScanFromTheRegistration(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(false);
        run.link.confirms = false;
        run.session.resume();
        run.to(4000);
        run.link.events().onRegistered(true);
        run.at(8999);
        var ok = SessionCases.status(logger, run, STATUS_TRYING);
        run.at(9000);
        return SessionCases.status(logger, run, STATUS_STUCK) && ok;
    } finally {
        box.restore();
    }
}

// R32: a failed confirmation is STUCK at once, and STUCK holds until a reply turns it LIVE.
(:test)
function sessionStaysStuckUntilAReply(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.session.resume();
        run.link.events().onScanState(true, false);
        var ok = SessionCases.status(logger, run, STATUS_STUCK);
        run.found("JBD-1", -60, "h1");
        run.link.events().onConnected();
        run.link.events().onReady();
        run.at(1000);
        ok = SessionCases.status(logger, run, STATUS_STUCK) && ok;
        run.reply(JbdFrames.REPLY);
        ok = SessionCases.status(logger, run, STATUS_LIVE) && ok;
        run.at(2000);
        return SessionCases.status(logger, run, STATUS_LIVE) && ok;
    } finally {
        box.restore();
    }
}

// R28, D7, and D31: suspend appends the session's snapshot to the cycle as it was at the session's start, releases
// the link, and ends the session.
(:test)
function sessionSavesAndReleasesOnSuspend(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var earlier = new Snapshot(SessionClock.utcAt(0) - 3600, 10800, 14000, 77, -754, 2620, STATE_DISCHARGING);
        new BmsStore().saveCycle("1", [earlier] as Array<Snapshot>);
        var run = new SessionRun(true);
        run.connect();
        run.reply(JbdFrames.REPLY);
        run.at(1000);
        var ok = SessionCases.saved(logger, run.store, "1", 1, null);
        run.session.suspend();
        ok = CycleCases.equal(logger, run.link.take(), "release") && ok;
        ok = SessionCases.saved(logger, run.store, "1", 2, SessionCases.replySnapshot(0)) && ok;
        ok = CycleCases.equal(logger, run.store.cycle("1")[0].time, earlier.time) && ok;
        ok = CycleCases.equal(logger, run.session.reading(), null) && ok;
        return CycleCases.equal(logger, run.session.liveSnapshot(), null) && ok;
    } finally {
        box.restore();
    }
}

// D7 and R1: every 60 s while live the cycle is saved with the session's one snapshot, replaced, never added again.
(:test)
function sessionSavesEvery60sWhileLive(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.connect();
        run.reply(JbdFrames.REPLY);
        run.at(59999);
        var ok = SessionCases.saved(logger, run.store, "1", 0, null);
        run.at(60000);
        ok = SessionCases.saved(logger, run.store, "1", 1, SessionCases.replySnapshot(0)) && ok;
        run.reply(JbdFrames.DOCUMENT);
        run.at(119999);
        ok = SessionCases.saved(logger, run.store, "1", 1, SessionCases.replySnapshot(0)) && ok;
        run.at(120000);
        return SessionCases.saved(logger, run.store, "1", 1, SessionCases.documentAfterReply(60000)) && ok;
    } finally {
        box.restore();
    }
}

// R33 and D35: the list releases the BMS, saves its session, and scans; rows merge by handle with the latest signal,
// strongest first; START clears them; a tap chooses and connects with the scan on.
(:test)
function sessionListsRowsAndChoosesWithTheScanOn(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.connect();
        run.reply(JbdFrames.REPLY);
        run.session.openList();
        var ok = CycleCases.equal(logger, run.link.take(), "release, scan on");
        ok = SessionCases.saved(logger, run.store, "1", 1, SessionCases.replySnapshot(0)) && ok;
        ok = CycleCases.equal(logger, run.session.reading(), null) && ok;
        run.found("JBD-A", -70, "hA");
        run.found("JBD-1", -60, "h1");
        run.found("JBD-A", -50, "hA");
        ok = CycleCases.equal(logger, SessionCases.entries(run.session), "JBD-A -50; JBD-1 -60 current") && ok;
        run.session.rescan();
        ok = CycleCases.equal(logger, run.link.take(), "") && ok;
        ok = CycleCases.equal(logger, SessionCases.entries(run.session), "") && ok;
        run.found("JBD-B", -80, "hB");
        run.found("JBD-A", -55, "hA");
        ok = CycleCases.equal(logger, SessionCases.entries(run.session), "JBD-A -55; JBD-B -80") && ok;
        run.session.choose(1);
        ok = CycleCases.equal(logger, run.link.take(), "connect hB") && ok;
        ok = CycleCases.equal(logger, run.session.key(), "2") && ok;
        ok = CycleCases.equal(logger, StoreCases.listed(run.store), "1=JBD-1; 2=JBD-B") && ok;
        ok = CycleCases.equal(logger, SessionCases.entries(run.session), "") && ok;
        run.link.events().onConnected();
        return CycleCases.equal(logger, run.link.take(), "scan off, notify") && ok;
    } finally {
        box.restore();
    }
}

// D43 and D18: a nameless row shows its saved name, else BMS <n> past the saved names and earlier nameless rows, in
// the order found; choosing it saves the name it showed.
(:test)
function sessionNamesNamelessRowsInTheOrderFound(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var run = new SessionRun(true);
        run.store.choose(null, "h5");
        run.session.openList();
        run.found(null, -70, "hX");
        run.found(null, -60, "h5");
        run.found(null, -50, "hY");
        run.found("JBD-Z", -90, "hZ");
        var ok = CycleCases.equal(logger, SessionCases.entries(run.session),
            "BMS 3 -50; BMS 1 -60; BMS 2 -70; JBD-Z -90");
        run.found("JBD-Y", -52, "hY");
        ok = CycleCases.equal(logger, SessionCases.entries(run.session),
            "JBD-Y -52; BMS 1 -60; BMS 2 -70; JBD-Z -90") && ok;
        run.session.choose(2);
        ok = CycleCases.equal(logger, run.link.take(), "scan on, connect hX") && ok;
        return CycleCases.equal(logger, StoreCases.listed(run.store), "1=BMS 1; 2=BMS 2") && ok;
    } finally {
        box.restore();
    }
}

// R33 and D8: the list reads No BMS found 10 s into a scan with no row; START starts the 10 s again.
(:test)
function sessionWaits10sInTheListWithNoRow(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var run = new SessionRun(true);
        run.session.openList();
        run.at(9999);
        var ok = CycleCases.equal(logger, run.session.listWaited(), false);
        ok = CycleCases.equal(logger, run.at(10000), true) && ok;
        ok = CycleCases.equal(logger, run.session.listWaited(), true) && ok;
        run.found("JBD-A", -70, "hA");
        ok = CycleCases.equal(logger, run.session.listWaited(), false) && ok;
        run.to(12000);
        run.session.rescan();
        run.at(21999);
        ok = CycleCases.equal(logger, run.session.listWaited(), false) && ok;
        run.at(22000);
        return CycleCases.equal(logger, run.session.listWaited(), true) && ok;
    } finally {
        box.restore();
    }
}

// R33: BACK in the list searches for the current BMS again, on the list's scan.
(:test)
function sessionSearchesAgainWhenTheListCloses(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(2);
        var run = new SessionRun(true);
        run.session.resume();
        run.session.openList();
        var ok = CycleCases.equal(logger, run.link.take(), "scan on, release, scan on");
        run.found("JBD-2", -50, "h2");
        run.session.closeList();
        ok = CycleCases.equal(logger, SessionCases.entries(run.session), "") && ok;
        run.found("JBD-1", -60, "h1");
        ok = CycleCases.equal(logger, run.link.take(), "connect h1") && ok;
        return CycleCases.equal(logger, run.session.key(), "1") && ok;
    } finally {
        box.restore();
    }
}

// R16: the protection bits and outputs reach the page through reading().
(:test)
function sessionPassesAProtectionBitThroughTheReading(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.connect();
        run.reply(JbdFrames.SIGNED);
        var reading = run.session.reading();
        if (reading == null) {
            logger.error("no reading");
            return false;
        }
        var ok = CycleCases.equal(logger, reading.protection, 0x0001);
        ok = CycleCases.equal(logger, reading.chargeOn, false) && ok;
        return CycleCases.equal(logger, reading.dischargeOn, true) && ok;
    } finally {
        box.restore();
    }
}

// D44: tick asks for a redraw after a change, a new status, or a new UTC minute, and not otherwise.
(:test)
function sessionTickRedrawsOnChangesAndEachMinute(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.session.resume();
        var ok = CycleCases.equal(logger, run.at(1000), true);
        ok = CycleCases.equal(logger, run.at(2000), false) && ok;
        ok = CycleCases.equal(logger, run.at(10000), true) && ok;
        ok = CycleCases.equal(logger, run.at(30000), false) && ok;
        ok = CycleCases.equal(logger, run.at(59999), false) && ok;
        ok = CycleCases.equal(logger, run.at(60000), true) && ok;
        ok = CycleCases.equal(logger, run.at(61000), false) && ok;
        run.to(61500);
        run.found("JBD-1", -60, "h1");
        run.link.events().onConnected();
        run.link.events().onReady();
        run.reply(JbdFrames.REPLY);
        ok = CycleCases.equal(logger, run.at(62000), true) && ok;
        return CycleCases.equal(logger, run.at(63000), false) && ok;
    } finally {
        box.restore();
    }
}

// R32: each scan-state request waits on its own; a confirmation of an earlier state ends only the oldest wait, and
// one of the latest state ends them all. A watch that answers each request within 5 s never turns STUCK.
(:test)
function sessionWaitsOnEachScanStateRequest(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.link.confirms = false;
        run.session.resume();
        run.to(3900);
        run.found("JBD-1", -60, "h1");
        run.to(4000);
        run.link.events().onConnected();
        run.to(4500);
        run.link.events().onScanState(true, true);
        run.at(5000);
        var ok = SessionCases.status(logger, run, STATUS_TRYING);
        run.to(5500);
        run.link.events().onScanState(false, true);
        run.at(5500);
        ok = SessionCases.status(logger, run, STATUS_TRYING) && ok;
        run.at(9999);
        return SessionCases.status(logger, run, STATUS_TRYING) && ok;
    } finally {
        box.restore();
    }
}

// R32: once the earlier state is confirmed, the deadline moves to the next request's time.
(:test)
function sessionMovesTheScanDeadlineToTheNextRequest(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.link.confirms = false;
        run.session.resume();
        run.to(3900);
        run.found("JBD-1", -60, "h1");
        run.to(4000);
        run.link.events().onConnected();
        run.to(4500);
        run.link.events().onScanState(true, true);
        run.at(8999);
        var ok = SessionCases.status(logger, run, STATUS_TRYING);
        run.at(9000);
        return SessionCases.status(logger, run, STATUS_STUCK) && ok;
    } finally {
        box.restore();
    }
}

// R32: a later request doesn't restart the clock of an earlier one that's never confirmed.
(:test)
function sessionTurnsStuck5sAfterASupersededRequest(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.link.confirms = false;
        run.session.resume();
        run.to(500);
        run.found("JBD-1", -60, "h1");
        run.to(1000);
        run.link.events().onConnected();
        run.at(4999);
        var ok = SessionCases.status(logger, run, STATUS_TRYING);
        run.at(5000);
        return SessionCases.status(logger, run, STATUS_STUCK) && ok;
    } finally {
        box.restore();
    }
}

// R32: leaving the screen and coming back flips the scan without postponing the first request's 5 s.
(:test)
function sessionKeepsTheScanDeadlineAcrossSuspendAndResume(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.link.confirms = false;
        run.session.resume();
        run.to(2000);
        run.session.suspend();
        run.to(3000);
        run.session.resume();
        var ok = CycleCases.equal(logger, run.link.take(), "scan on, release, scan on");
        run.at(4999);
        ok = SessionCases.status(logger, run, STATUS_TRYING) && ok;
        run.at(5000);
        return SessionCases.status(logger, run, STATUS_STUCK) && ok;
    } finally {
        box.restore();
    }
}

// R32: a failed confirmation ends the wait it answers, so after a reply clears STUCK, that wait's deadline passes
// without a second STUCK.
(:test)
function sessionEndsTheWaitAFailureAnswers(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.session.resume();
        run.found("JBD-1", -60, "h1");
        run.link.confirms = false;
        run.to(500);
        run.link.events().onConnected();
        run.to(1000);
        run.link.events().onScanState(false, false);
        var ok = SessionCases.status(logger, run, STATUS_STUCK);
        run.link.events().onReady();
        run.to(1500);
        run.reply(JbdFrames.REPLY);
        ok = SessionCases.status(logger, run, STATUS_LIVE) && ok;
        run.at(5500);
        ok = SessionCases.status(logger, run, STATUS_LIVE) && ok;
        run.at(6000);
        return SessionCases.status(logger, run, STATUS_LIVE) && ok;
    } finally {
        box.restore();
    }
}

// R33: START in the list asks again for a scan whose start failed.
(:test)
function sessionRequestsAFailedScanAgainOnRescan(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var run = new SessionRun(true);
        run.link.confirms = false;
        run.session.openList();
        var ok = CycleCases.equal(logger, run.link.take(), "scan on");
        run.link.events().onScanState(true, false);
        ok = SessionCases.status(logger, run, STATUS_STUCK) && ok;
        run.session.rescan();
        return CycleCases.equal(logger, run.link.take(), "scan on") && ok;
    } finally {
        box.restore();
    }
}

// R33 and D37: the list marks the current BMS, the last one that was live, not one the session is connecting to.
(:test)
function sessionMarksTheCurrentBmsInTheList(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(2);
        var run = new SessionRun(true);
        run.session.resume();
        run.to(500);
        run.found("JBD-2", -50, "h2");
        run.at(2000);
        var ok = CycleCases.equal(logger, run.link.take(), "scan on, connect h2");
        run.session.openList();
        run.found("JBD-1", -60, "h1");
        run.found("JBD-2", -50, "h2");
        ok = CycleCases.equal(logger, SessionCases.entries(run.session), "JBD-2 -50; JBD-1 -60 current") && ok;
        // The first launch with a current BMS saved opens straight on the list.
        var fresh = new SessionRun(true);
        fresh.session.openList();
        fresh.found("JBD-2", -50, "h2");
        fresh.found("JBD-1", -60, "h1");
        return CycleCases.equal(logger, SessionCases.entries(fresh.session), "JBD-2 -50; JBD-1 -60 current") && ok;
    } finally {
        box.restore();
    }
}

// D18: a name a scan reports replaces a saved BMS's name, in its place, in a search and in the list; no name keeps it.
(:test)
function sessionRenamesASavedBmsAScanNames(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(2);
        var run = new SessionRun(true);
        run.session.resume();
        run.found("JBD-TWO", -70, "h2");
        var ok = CycleCases.equal(logger, StoreCases.listed(run.store), "1=JBD-1; 2=JBD-TWO");
        run.found(null, -70, "h2");
        ok = CycleCases.equal(logger, StoreCases.listed(run.store), "1=JBD-1; 2=JBD-TWO") && ok;
        run.found("JBD-ONE", -60, "h1");
        ok = CycleCases.equal(logger, run.link.take(), "scan on, connect h1") && ok;
        ok = CycleCases.equal(logger, StoreCases.listed(run.store), "1=JBD-ONE; 2=JBD-TWO") && ok;
        run.session.openList();
        run.found("JBD-2", -50, "h2");
        run.found(null, -51, "h2");
        ok = CycleCases.equal(logger, StoreCases.listed(run.store), "1=JBD-ONE; 2=JBD-2") && ok;
        return CycleCases.equal(logger, SessionCases.entries(run.session), "JBD-2 -51") && ok;
    } finally {
        box.restore();
    }
}

// D7: with a reply every 5 s, the cycle is saved at 60 s and 120 s from going live, each time with the session's one
// snapshot as of the last reply.
(:test)
function sessionSavesEvery60sAcrossRegularReplies(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.connect();
        run.reply(JbdFrames.REPLY);
        run.answerEvery(1000, 59000);
        var ok = SessionCases.saved(logger, run.store, "1", 0, null);
        run.answerEvery(60000, 60000);
        ok = SessionCases.saved(logger, run.store, "1", 1, SessionCases.replySnapshot(55000)) && ok;
        run.answerEvery(61000, 119000);
        ok = SessionCases.saved(logger, run.store, "1", 1, SessionCases.replySnapshot(55000)) && ok;
        run.answerEvery(120000, 120000);
        return SessionCases.saved(logger, run.store, "1", 1, SessionCases.replySnapshot(115000)) && ok;
    } finally {
        box.restore();
    }
}

// System.getTimer() wraps from the largest Number to the smallest 1 s in: the poll and the resend still count 5 s and
// 3 s across it.
(:test)
function sessionPollsAndResendsAcrossTheTimerRollover(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.clock.origin = SessionClock.ROLLOVER_MS;
        run.to(0);
        run.connect();
        run.reply(JbdFrames.REPLY);
        run.at(4999);
        var ok = CycleCases.equal(logger, run.link.take(), "");
        run.at(5000);
        ok = CycleCases.equal(logger, run.link.take(), "request") && ok;
        var resent = new SessionRun(true);
        resent.clock.origin = SessionClock.ROLLOVER_MS;
        resent.to(0);
        resent.connect();
        resent.at(2999);
        ok = CycleCases.equal(logger, resent.link.take(), "") && ok;
        resent.at(3000);
        return CycleCases.equal(logger, resent.link.take(), "request") && ok;
    } finally {
        box.restore();
    }
}

// The 2 s switch and the 10 s to LOST count across the timer's wrap.
(:test)
function sessionSwitchesAndTurnsLostAcrossTheTimerRollover(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(2);
        var run = new SessionRun(true);
        run.clock.origin = SessionClock.ROLLOVER_MS;
        run.to(0);
        run.session.resume();
        run.to(500);
        run.found("JBD-2", -50, "h2");
        run.at(1999);
        var ok = CycleCases.equal(logger, run.link.take(), "scan on");
        run.at(2000);
        ok = CycleCases.equal(logger, run.link.take(), "connect h2") && ok;
        run.at(9999);
        ok = SessionCases.status(logger, run, STATUS_TRYING) && ok;
        run.at(10000);
        return SessionCases.status(logger, run, STATUS_LOST) && ok;
    } finally {
        box.restore();
    }
}

// R32's 5 s and the list's 10 s count across the timer's wrap.
(:test)
function sessionTurnsStuckAndWaitsAcrossTheTimerRollover(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.clock.origin = SessionClock.ROLLOVER_MS;
        run.to(0);
        run.link.confirms = false;
        run.session.resume();
        run.at(4999);
        var ok = SessionCases.status(logger, run, STATUS_TRYING);
        run.at(5000);
        ok = SessionCases.status(logger, run, STATUS_STUCK) && ok;
        var list = new SessionRun(true);
        list.clock.origin = SessionClock.ROLLOVER_MS;
        list.to(0);
        list.session.openList();
        list.at(9999);
        ok = CycleCases.equal(logger, list.session.listWaited(), false) && ok;
        list.at(10000);
        return CycleCases.equal(logger, list.session.listWaited(), true) && ok;
    } finally {
        box.restore();
    }
}

// R32: a confirmation counts only for a request of its own state. Opening the list from a live session sends
// release's stop with the scan already off, so a stop confirmed then answers no request, and the list's start, never
// confirmed, still turns STUCK 5 s after it.
(:test)
function sessionMatchesAConfirmationOnlyToARequestOfItsState(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var run = new SessionRun(true);
        run.connect();
        run.reply(JbdFrames.REPLY);
        run.link.confirms = false;
        run.to(1000);
        run.session.openList();
        var ok = CycleCases.equal(logger, run.link.take(), "release, scan on");
        run.to(1100);
        run.link.events().onScanState(false, true);
        run.session.closeList();
        ok = CycleCases.equal(logger, run.link.take(), "") && ok;
        run.at(5999);
        ok = SessionCases.status(logger, run, STATUS_TRYING) && ok;
        run.at(6000);
        return SessionCases.status(logger, run, STATUS_STUCK) && ok;
    } finally {
        box.restore();
    }
}

// R32: a failure ends every open wait, whatever state it reports, so after a reply clears STUCK no earlier deadline
// raises it again.
(:test)
function sessionEndsEveryWaitOnAFailure(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        SessionCases.seed(1);
        var ok = true;
        var reported = [true, false] as Array<Boolean>;
        for (var i = 0; i < reported.size(); i++) {
            var run = new SessionRun(true);
            run.link.confirms = false;
            run.session.resume();
            run.found("JBD-1", -60, "h1");
            run.to(500);
            run.link.events().onConnected();
            run.to(1000);
            run.link.events().onScanState(reported[i], false);
            ok = SessionCases.status(logger, run, STATUS_STUCK) && ok;
            run.link.events().onReady();
            run.to(1500);
            run.reply(JbdFrames.REPLY);
            run.at(5000);
            run.at(5500);
            ok = SessionCases.status(logger, run, STATUS_LIVE) && ok;
            run.at(6000);
            ok = SessionCases.status(logger, run, STATUS_LIVE) && ok;
        }
        return ok;
    } finally {
        box.restore();
    }
}
