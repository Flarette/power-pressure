import Toybox.BluetoothLowEnergy;
import Toybox.Lang;

// The BMS link as the session sees it: BleLink on the watch, MockLink and FakeLink elsewhere (D4).

// A ScanResult on the watch; a String in mock and test builds.
typedef Handle as BluetoothLowEnergy.ScanResult or String;

typedef Link as interface {
    function setListener(listener as LinkListener) as Void;
    function scan(on as Boolean) as Void;
    // pairDevice on a fresh scan result; the scan keeps running (R13).
    function connect(handle as Handle) as Void;
    function enableNotifications() as Void;      // writes the CCCD on FF01
    function write(bytes as ByteArray) as Void;  // to FF02, without response
    function release() as Void;                  // stop scanning, unpairDevice
};

typedef LinkListener as interface {
    function onRegistered(ok as Boolean) as Void;  // profile registration confirmed
    function onScanState(scanning as Boolean, ok as Boolean) as Void;  // setScanState confirmed
    function onFound(name as String or Null, rssi as Number, handle as Handle) as Void;
    function onConnected() as Void;
    function onReady() as Void;                  // the CCCD write finished
    function onChunk(bytes as ByteArray) as Void;
    function onDisconnected() as Void;
};

module Links {

    // R13: a name that starts with "JBD-", or service FF00 among the advertised ones.
    function keeps(name as String or Null, listsFf00 as Boolean) as Boolean {
        return listsFf00 || (name != null && name.find("JBD-") == 0);
    }
}
