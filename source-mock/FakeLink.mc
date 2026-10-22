import Toybox.Lang;

// The session's link in unit tests (D4): it records each call as a short string and hands the test the session's
// listener, so the test fires every callback itself. Unless confirms is off, it answers a change of scan state at
// once with onScanState, as the watch does later.
(:test)
class FakeLink {
    var confirms as Boolean = true;
    private var listener as LinkListener or Null = null;
    private var calls as Array<String> = [] as Array<String>;
    // The scan state the fake was last asked for; release turns it off.
    private var scanning as Boolean = false;

    function initialize() {
    }

    function setListener(listener as LinkListener) as Void {
        self.listener = listener;
    }

    function scan(on as Boolean) as Void {
        calls.add(on ? "scan on" : "scan off");
        change(on);
    }

    function connect(handle as Handle) as Void {
        calls.add("connect " + handle);
    }

    function enableNotifications() as Void {
        calls.add("notify");
    }

    // "request" for R26's read, the only command the app may send.
    function write(bytes as ByteArray) as Void {
        calls.add(same(bytes, Jbd.REQUEST_BASIC) ? "request" : "write " + bytes);
    }

    function release() as Void {
        calls.add("release");
        change(false);
    }

    // The listener the session set; the test fires callbacks through it.
    function events() as LinkListener {
        return listener as LinkListener;
    }

    // The calls since the last take, joined by ", ".
    function take() as String {
        var text = "";
        for (var i = 0; i < calls.size(); i++) {
            text += (i > 0 ? ", " : "") + calls[i];
        }
        calls = [] as Array<String>;
        return text;
    }

    // Answers a change of scan state; asking again for the state it's in changes nothing.
    private function change(on as Boolean) as Void {
        if (on == scanning) {
            return;
        }
        scanning = on;
        if (confirms) {
            events().onScanState(on, true);
        }
    }

    private function same(bytes as ByteArray, expected as ByteArray) as Boolean {
        if (bytes.size() != expected.size()) {
            return false;
        }
        for (var i = 0; i < bytes.size(); i++) {
            if (bytes[i] != expected[i]) {
                return false;
            }
        }
        return true;
    }
}
