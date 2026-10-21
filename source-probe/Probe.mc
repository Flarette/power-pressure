import Toybox.Application;
import Toybox.BluetoothLowEnergy;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

// The probe (D10): drives BleLink by hand and logs what the watch does, for docs/probe.md.
// It sends only Jbd.REQUEST_BASIC (R26), and its Storage keys start with probe-.
class Probe {

    // Names the build in the log file's run headers.
    static const VERSION = "v2";
    static const MAX_LINES = 60;
    static const MAX_SEEN = 32;
    // The first BMS a run finds; the next launch connects to it with no scan.
    static const SCAN_KEY = "probe-scan";
    // [start, last heartbeat, last input] in UTC s, then 1 when BACK ended the run.
    static const ALIVE_KEY = "probe-alive";
    static const HEARTBEAT_S = 5;
    // The owner's BMS, as a phone reads its advertisement (R12).
    static const KNOWN_ADDRESS = "A4:C1:37:AA:BB:CC";
    // D8: a reply within 2 s, 3 resends, a poll every 5 s.
    static const REPLY_MS = 2000;
    static const SENDS = 4;
    static const POLL_MS = 5000;
    // A write with no onCharacteristicWrite after this long counts as finished. Matching the poll
    // interval is a scheduling choice; it doesn't prove that two writes can't overlap.
    static const WRITE_TIMEOUT_MS = 5000;

    // Oldest first; each line starts with the seconds since start.
    var lines as Array<String> = [] as Array<String>;
    // Lines hidden below the screen's last one; 0 follows new lines.
    var scroll as Number = 0;

    private var seen as Array<String> = [] as Array<String>;
    private var link as ProbeLink;
    private var timer as Timer.Timer;
    private var buffer as FrameBuffer;
    private var startMs as Number;
    private var startUtc as Number;
    private var inputMs as Number;
    private var inputUtc as Number;
    private var ticks as Number = 0;
    private var closedByBack as Boolean = false;
    // The result an earlier run saved, as loaded at launch: path (a) and question 9.
    private var saved as BluetoothLowEnergy.ScanResult or Null;
    // The newest kept result this run, and when it came: paths (b) and (c) of question 10.
    private var fresh as BluetoothLowEnergy.ScanResult or Null;
    private var freshMs as Number = 0;
    private var foundThisRun as Boolean = false;
    private var scanning as Boolean = false;
    private var adverts as Number = 0;
    private var advertMs as Number or Null;
    // From connect until release; the system may reconnect a paired device by itself.
    private var paired as Boolean = false;
    private var connectMs as Number = 0;
    private var connectedMs as Number or Null;
    private var ready as Boolean = false;
    private var polling as Boolean = false;
    private var awaiting as Boolean = false;
    private var attempt as Number = 0;
    private var requestMs as Number = 0;
    private var sendMs as Number = 0;
    // From an FF02 write until its onCharacteristicWrite or WRITE_TIMEOUT_MS; nothing is sent meanwhile.
    private var writePending as Boolean = false;
    private var writeMs as Number = 0;
    private var pendingLogged as Boolean = false;
    // Set by a connection's first write timeout. A later callback may belong to an earlier write, so
    // from then on callbacks are logged unattributed and only the timeout clears a pending write.
    private var timedOut as Boolean = false;
    // FF02 writes completed since the connection started or polling last resumed.
    private var writesDone as Number = 0;
    // Errors BleLink reported, so send() can tell a write that failed at once.
    private var errors as Number = 0;
    private var heardMs as Number or Null;
    // Notification sizes since the last complete frame.
    private var sizes as Array<Number> = [] as Array<Number>;

    function initialize() {
        startMs = System.getTimer();
        inputMs = startMs;
        startUtc = Time.now().value();
        inputUtc = startUtc;
        buffer = new FrameBuffer();
        // On the watch, println appends to GARMIN/Apps/LOGS when the app's file exists there; this line
        // tells the runs in that file apart and stays off the screen.
        var clock = System.getClockTime();
        System.println("Power Pressure probe " + VERSION + ", UTC " + startUtc + ", clock "
            + clock.hour.format("%02d") + ":" + clock.min.format("%02d") + ":" + clock.sec.format("%02d"));
        log("probe start");
        previousRun();
        link = new ProbeLink(self);
        link.setListener(self);
        var stored = Storage.getValue(SCAN_KEY);
        if (stored instanceof BluetoothLowEnergy.ScanResult) {
            saved = stored;
            log("saved " + label(stored.getDeviceName()) + ": START connects with no scan, tap scans");
        } else {
            setScan(true);
        }
        timer = new Timer.Timer();
        timer.start(method(:tick), 1000, true);
    }

    function log(text as String) as Void {
        var line = (System.getTimer() - startMs) / 1000 + " " + text;
        System.println(line);
        lines.add(line);
        if (lines.size() > MAX_LINES) {
            lines = lines.slice(1, null);
        }
        if (scroll > 0) {
            scroll = scroll + 1 < lines.size() ? scroll + 1 : lines.size() - 1;
        }
        WatchUi.requestUpdate();
    }

    // Logs text the first time it comes up since the scan started.
    function once(text as String) as Void {
        if (firstTime(text)) {
            log(text);
        }
    }

    // Whether key comes up for the first time since the scan started.
    function firstTime(key as String) as Boolean {
        for (var i = 0; i < seen.size(); i++) {
            if (seen[i].equals(key)) {
                return false;
            }
        }
        if (seen.size() >= MAX_SEEN) {
            seen = seen.slice(1, null);
        }
        seen.add(key);
        return true;
    }

    // "yes" or "no" from result.hasAddress, which hasn't run on the watch yet, so it may throw.
    function hasAddress(result as BluetoothLowEnergy.ScanResult, address as String) as String {
        try {
            return result.hasAddress(address) ? "yes" : "no";
        } catch (e instanceof Lang.Exception) {
            return "error " + e.getErrorMessage();
        }
    }

    // Every input resets the time since the last one (question 4); event is null for a scroll.
    function input(event as String or Null) as Void {
        inputMs = System.getTimer();
        inputUtc = Time.now().value();
        if (event != null) {
            log(event);
        }
    }

    function scrollBy(count as Number) as Void {
        var next = scroll + count;
        scroll = next < 0 ? 0 : next < lines.size() ? next : lines.size() - 1;
        WatchUi.requestUpdate();
    }

    // A tap pauses or resumes polling while live, and otherwise turns the scan on or off.
    function tap() as Void {
        if (ready) {
            polling = !polling;
            awaiting = false;
            if (!polling) {
                dropPartial();
            }
            log(polling ? "polling on" : "polling paused: tap resumes");
            if (polling) {
                writesDone = 0;
            }
            // While a write is pending, tick() sends the request once it finishes.
            if (polling && !writePending) {
                request();
            }
        } else if (paired) {
            log("connecting: START releases");
        } else {
            setScan(!scanning);
        }
    }

    // START releases the link, or connects with the scan off: to the result found this run (path b),
    // or else to the saved one (path a).
    function pressStart() as Void {
        var fresh = self.fresh;
        var saved = self.saved;
        if (paired) {
            link.release();
            paired = false;
            scanning = false;
            disconnected();
            log("released");
        } else if (fresh != null) {
            if (scanning) {
                setScan(false);
            }
            connectTo(fresh, "found " + (System.getTimer() - freshMs) / 1000 + " s ago, scan off");
        } else if (saved != null) {
            var how = scanning ? "saved earlier, scan off" : "saved earlier, no scan";
            if (scanning) {
                setScan(false);
            }
            connectTo(saved, how);
        } else {
            log("nothing found yet: tap scans");
        }
    }

    // Holding BACK connects to the result found this run with the scan kept on (path c).
    function hold() as Void {
        var fresh = self.fresh;
        if (paired) {
            log("connecting: START releases");
        } else if (fresh == null) {
            log("nothing found this run: tap scans");
        } else if (!scanning) {
            log("the scan is off: tap to scan, then hold BACK");
        } else {
            connectTo(fresh, "found " + (System.getTimer() - freshMs) / 1000 + " s ago, scan on");
        }
    }

    function exit() as Void {
        timer.stop();
        closedByBack = true;
        heartbeat();
        link.release();
    }

    // Writes the figures the next launch reports, so question 4 survives the app closing.
    function heartbeat() as Void {
        try {
            Storage.setValue(ALIVE_KEY, [startUtc, Time.now().value(), inputUtc, closedByBack ? 1 : 0]
                as Array<Storage.ValueType>);
        } catch (e instanceof Lang.Exception) {
            log("error heartbeat: " + e.getErrorMessage());
        }
    }

    function clock() as String {
        var now = System.getTimer();
        return (now - startMs) / 1000 + " s, input " + (now - inputMs) / 1000 + " s ago";
    }

    function status() as String {
        var now = System.getTimer();
        if (ready) {
            var pending = writePending && now - writeMs >= REPLY_MS
                ? ", write pending " + (now - writeMs) / 1000 + " s" : "";
            return (polling ? "live, polling" : "live, paused") + pending;
        }
        if (connectedMs != null) {
            return "connected";
        }
        if (paired) {
            return "connecting " + (now - connectMs) / 1000 + " s";
        }
        if (scanning) {
            var last = advertMs;
            return "scan: " + adverts + " adv" + (last == null ? "" : ", last " + (now - last) / 1000 + " s ago");
        }
        return "idle";
    }

    function tick() as Void {
        ticks++;
        if (ticks % HEARTBEAT_S == 0) {
            heartbeat();
        }
        var now = System.getTimer();
        if (ready && writePending && now - writeMs >= WRITE_TIMEOUT_MS) {
            writePending = false;
            if (!timedOut) {
                timedOut = true;
                log("no FF02 write callback within 5 s");
            }
        }
        // A resend or a poll waits for the pending write's callback, or for its timeout.
        if (ready && writePending && !pendingLogged && now - writeMs >= REPLY_MS) {
            pendingLogged = true;
            log("write still pending " + (now - writeMs) + " ms");
        }
        if (ready && awaiting && !writePending && now - sendMs >= REPLY_MS) {
            if (attempt < SENDS) {
                log("no reply in " + (now - sendMs) + " ms, send #" + (attempt + 1));
                send(attempt + 1);
            } else {
                awaiting = false;
                log("no reply after " + SENDS + " sends");
            }
        } else if (ready && polling && !awaiting && !writePending && now - requestMs >= POLL_MS) {
            request();
        }
        WatchUi.requestUpdate();
    }

    function onFound(key as String or Null, name as String or Null, handle as Handle) as Void {
        adverts++;
        advertMs = System.getTimer();
        if (handle instanceof BluetoothLowEnergy.ScanResult) {
            fresh = handle;
            freshMs = advertMs;
        }
        if (!foundThisRun && handle instanceof BluetoothLowEnergy.ScanResult) {
            foundThisRun = true;
            checkFirst(handle);
            try {
                Storage.setValue(SCAN_KEY, handle);
                log("saved " + label(name) + " as " + SCAN_KEY + ": START connects");
            } catch (e instanceof Lang.Exception) {
                log("error saving " + SCAN_KEY + ": " + e.getErrorMessage());
            }
        }
    }

    function onConnected() as Void {
        var now = System.getTimer();
        connectedMs = now;
        writePending = false;
        writesDone = 0;
        timedOut = false;
        log("connected " + (now - connectMs) + " ms after connect");
        // Path (c) scans until connected.
        if (scanning) {
            setScan(false);
        }
        link.enableNotifications();
    }

    function onReady() as Void {
        ready = true;
        polling = true;
        log("notifications on");
        request();
    }

    function onChunk(bytes as ByteArray) as Void {
        var now = System.getTimer();
        heardMs = now;
        sizes.add(bytes.size());
        var frame = buffer.add(bytes);
        if (frame == null) {
            return;
        }
        log("reply " + frame.size() + " B in " + joined(sizes) + " B, "
            + (awaiting ? (now - sendMs) + " ms after send #" + attempt : "unrequested"));
        sizes = [] as Array<Number>;
        awaiting = false;
        var reading = Jbd.decodeBasic(frame);
        if (reading == null) {
            log("not a basic-information reply");
        } else {
            log((reading.voltage / 100.0).format("%.2f") + " V, " + (reading.current / 100.0).format("%.2f") + " A, "
                + reading.soc + "%");
        }
    }

    // FF02's onCharacteristicWrite: logged for the first 5 writes after connecting or resuming, then
    // when one fails.
    function onWriteDone(status as BluetoothLowEnergy.Status) as Void {
        var now = System.getTimer();
        if (timedOut) {
            log("FF02 callback, unattributed, status " + status);
            return;
        }
        if (!writePending) {
            log("FF02 write callback with no write pending, status " + status);
            return;
        }
        writePending = false;
        writesDone++;
        if (writesDone <= 5 || status != BluetoothLowEnergy.STATUS_SUCCESS) {
            log("FF02 write done in " + (now - writeMs) + " ms, status " + status);
        }
    }

    function error(call as String, message as String or Null) as Void {
        errors++;
        log("error " + call + ": " + message);
    }

    function onDisconnected() as Void {
        var connected = connectedMs;
        log(connected == null ? "disconnected"
            : "disconnected after " + (System.getTimer() - connected) / 1000 + " s");
        disconnected();
    }

    private function disconnected() as Void {
        dropPartial();
        connectedMs = null;
        ready = false;
        polling = false;
        awaiting = false;
        writePending = false;
    }

    private function setScan(on as Boolean) as Void {
        scanning = on;
        if (on) {
            seen = [] as Array<String>;
            adverts = 0;
            advertMs = null;
        }
        log(on ? "scan on" : "scan off");
        link.scan(on);
    }

    // Starts a request, whose first send reports how long the BMS has been quiet (question 7).
    private function request() as Void {
        dropPartial();
        var heard = heardMs;
        requestMs = System.getTimer();
        log("send #1, " + (heard == null ? "nothing heard yet" : "BMS quiet " + (requestMs - heard) / 1000 + " s"));
        send(1);
    }

    // Callers send only while no write is pending.
    private function send(attempt as Number) as Void {
        self.attempt = attempt;
        awaiting = true;
        sendMs = System.getTimer();
        writeMs = sendMs;
        writePending = true;
        pendingLogged = false;
        var before = errors;
        link.write(Jbd.REQUEST_BASIC);
        // The write threw or found no FF02, so no callback will come.
        if (errors != before) {
            writePending = false;
        }
    }

    // Logs notification sizes that never formed a frame, then drops them (question 6).
    private function dropPartial() as Void {
        if (sizes.size() > 0) {
            var total = 0;
            for (var i = 0; i < sizes.size(); i++) {
                total += sizes[i];
            }
            log("partial " + total + " B in " + joined(sizes));
            sizes = [] as Array<Number>;
        }
        buffer.reset();
    }

    private function previousRun() as Void {
        var alive = Storage.getValue(ALIVE_KEY);
        if (!(alive instanceof Array) || alive.size() != 4) {
            return;
        }
        var start = alive[0];
        var beat = alive[1];
        var input = alive[2];
        var back = alive[3];
        if (start instanceof Number && beat instanceof Number && input instanceof Number && back instanceof Number) {
            log("last run: " + (beat - start) + " s, " + (back == 1 ? "closed by BACK" : "not closed by BACK")
                + ", last input " + (beat - input) + " s before its end");
        }
    }

    // Once per run, on the first kept result: whether hasAddress confirms the known address with no
    // manufacturer data (question 2), and whether the result matches the saved one (question 9).
    private function checkFirst(result as BluetoothLowEnergy.ScanResult) as Void {
        var addresses = [KNOWN_ADDRESS, KNOWN_ADDRESS.toLower()] as Array<String>;
        for (var i = 0; i < addresses.size(); i++) {
            log("hasAddress " + addresses[i] + " " + hasAddress(result, addresses[i]));
        }
        var saved = self.saved;
        if (saved == null) {
            return;
        }
        try {
            log("matches saved: equals " + (result.equals(saved) ? "yes" : "no")
                + ", isSameDevice " + (result.isSameDevice(saved) ? "yes" : "no"));
        } catch (e instanceof Lang.Exception) {
            log("error matches saved: " + e.getErrorMessage());
        }
    }

    private function connectTo(result as BluetoothLowEnergy.ScanResult, how as String) as Void {
        paired = true;
        connectMs = System.getTimer();
        log("connect to " + label(result.getDeviceName()) + ", " + how);
        link.connect(result);
    }

    private function label(name as String or Null) as String {
        return name != null ? name : "a BMS with no name";
    }

    private function joined(numbers as Array<Number>) as String {
        var text = "";
        for (var i = 0; i < numbers.size(); i++) {
            text += (i > 0 ? "+" : "") + numbers[i];
        }
        return text;
    }
}

// BleLink, plus a log line for each callback the Link interface hides, so a failed watch run shows why.
class ProbeLink extends BleLink {

    private var probe as Probe;
    // From connect until release or a failed pairDevice: whether BleLink holds a paired device.
    private var pairing as Boolean = false;
    // Whether this connection's first CCCD and FF01 callbacks were checked (question 8).
    private var descriptorChecked as Boolean = false;
    private var chunkChecked as Boolean = false;

    function initialize(probe as Probe) {
        self.probe = probe;
        BleLink.initialize();
    }

    function connect(handle as Handle) as Void {
        pairing = true;
        BleLink.connect(handle);
    }

    function release() as Void {
        pairing = false;
        BleLink.release();
    }

    // Question 8: whether the Device in a callback is the object pairDevice returned.
    function onConnectedStateChanged(device as BluetoothLowEnergy.Device,
            state as BluetoothLowEnergy.ConnectionState) as Void {
        probe.log("connection state " + state + ", " + sameDevice(device));
        if (state == BluetoothLowEnergy.CONNECTION_STATE_CONNECTED) {
            descriptorChecked = false;
            chunkChecked = false;
        }
        BleLink.onConnectedStateChanged(device, state);
    }

    function onProfileRegister(uuid as BluetoothLowEnergy.Uuid, status as BluetoothLowEnergy.Status) as Void {
        probe.log("profile FF00, status " + status);
        BleLink.onProfileRegister(uuid, status);
    }

    function onScanStateChange(scanState as BluetoothLowEnergy.ScanState,
            status as BluetoothLowEnergy.Status) as Void {
        probe.log("scan state " + scanState + ", status " + status);
    }

    function onDescriptorWrite(descriptor as BluetoothLowEnergy.Descriptor,
            status as BluetoothLowEnergy.Status) as Void {
        if (!descriptorChecked) {
            descriptorChecked = true;
            var device = descriptor.getCharacteristic().getService().getDevice();
            probe.log("CCCD callback, " + sameDevice(device));
        }
        if (status != BluetoothLowEnergy.STATUS_SUCCESS) {
            probe.log("CCCD write, status " + status);
        }
        BleLink.onDescriptorWrite(descriptor, status);
    }

    function onCharacteristicChanged(characteristic as BluetoothLowEnergy.Characteristic,
            value as ByteArray) as Void {
        if (!chunkChecked) {
            chunkChecked = true;
            var device = characteristic.getService().getDevice();
            probe.log("FF01 callback, " + sameDevice(device));
        }
        BleLink.onCharacteristicChanged(characteristic, value);
    }

    // Whether a write without response calls back at all, and how fast.
    function onCharacteristicWrite(characteristic as BluetoothLowEnergy.Characteristic,
            status as BluetoothLowEnergy.Status) as Void {
        probe.onWriteDone(status);
    }

    // Question 2: each distinct advertisement R13 keeps, and any it drops whose key hasAddress confirms,
    // as when the manufacturer data comes in a scan response of its own.
    protected function report(result as BluetoothLowEnergy.ScanResult) as Void {
        var name = result.getDeviceName();
        var key = keyOf(result);
        var ff00 = listsFf00(result);
        var kept = Links.keeps(name, ff00);
        if (kept || key != null) {
            probe.once("adv " + (name != null ? name : "no name") + ", key " + (key != null ? key : "none")
                + ", mfr " + (result.getManufacturerSpecificDataIterator().next() != null ? "yes" : "no")
                + ", FF00 " + (ff00 ? "yes" : "no") + (kept ? "" : ", R13 drops it"));
        }
        if (kept) {
            logRaw(result.getRawData());
        }
        logManufacturerData(result, name);
        BleLink.report(result);
    }

    // Question 2: the bytes the watch received, once per distinct content, 16 to a line.
    private function logRaw(raw as ByteArray) as Void {
        if (!probe.firstTime("raw " + hex(raw, 0, raw.size()))) {
            return;
        }
        probe.log("raw " + raw.size() + " B:");
        for (var at = 0; at < raw.size(); at += 16) {
            probe.log(hex(raw, at, at + 16 < raw.size() ? at + 16 : raw.size()));
        }
    }

    // Question 2: every 4-byte manufacturer entry, even in a result R13 drops, such as a scan
    // response that arrives as a result of its own.
    private function logManufacturerData(result as BluetoothLowEnergy.ScanResult, name as String or Null) as Void {
        var entries = result.getManufacturerSpecificDataIterator();
        for (var entry = entries.next(); entry != null; entry = entries.next()) {
            if (!(entry instanceof Dictionary)) {
                continue;
            }
            var companyId = entry[:companyId];
            var data = entry[:data];
            if (companyId instanceof Number && data instanceof ByteArray && data.size() == 4) {
                var key = Jbd.addressFrom(companyId, data);
                probe.once("mfr " + companyId.format("%04X") + " " + hex(data, 0, data.size())
                    + ", name " + (name != null ? name : "none") + ", key " + (key != null ? key : "none")
                    + ", hasAddress " + (key != null ? probe.hasAddress(result, key) : "no"));
            }
        }
    }

    private function hex(bytes as ByteArray, from as Number, to as Number) as String {
        var text = "";
        for (var i = from; i < to; i++) {
            text += (i > from ? " " : "") + bytes[i].format("%02X");
        }
        return text;
    }

    protected function failed(call as String, message as String or Null) as Void {
        if (call.equals("pairDevice")) {
            pairing = false;
        }
        probe.error(call, message);
    }

    // owns() is false whenever nothing is paired, so that case gets its own answer.
    private function sameDevice(device as BluetoothLowEnergy.Device) as String {
        return pairing ? "same device " + (owns(device) ? "yes" : "no") : "same device: no pair";
    }
}
