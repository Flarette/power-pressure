import Toybox.BluetoothLowEnergy;
import Toybox.Lang;
import Toybox.System;

// The Link on the watch. It registers one profile, FF00 with FF01 and its CCCD and FF02, once, and
// holds scan and connect requests until the registration succeeds. It pairs at most one device.
// A BLE call that throws is reported to failed(); the session's timeouts recover from it.
(:live)
class BleLink extends BluetoothLowEnergy.BleDelegate {

    private var service as BluetoothLowEnergy.Uuid;
    private var notifier as BluetoothLowEnergy.Uuid;
    private var writer as BluetoothLowEnergy.Uuid;
    private var listener as LinkListener;
    private var registered as Boolean = false;
    private var scanWanted as Boolean = false;
    // A connect that waits for the registration.
    private var held as BluetoothLowEnergy.ScanResult or Null;
    // The device pairDevice returned; callbacks may carry another object for it (question 8).
    private var device as BluetoothLowEnergy.Device or Null;
    // Cleared by unpair, so GATT callbacks from a released device are ignored.
    private var connected as Boolean = false;

    function initialize() {
        BleDelegate.initialize();
        listener = new SilentListener();
        service = BluetoothLowEnergy.stringToUuid("0000FF00-0000-1000-8000-00805F9B34FB");
        notifier = BluetoothLowEnergy.stringToUuid("0000FF01-0000-1000-8000-00805F9B34FB");
        writer = BluetoothLowEnergy.stringToUuid("0000FF02-0000-1000-8000-00805F9B34FB");
        BluetoothLowEnergy.setDelegate(self);
        try {
            BluetoothLowEnergy.registerProfile({
                :uuid => service,
                :characteristics => [
                    {:uuid => notifier, :descriptors => [BluetoothLowEnergy.cccdUuid()]},
                    {:uuid => writer, :descriptors => [] as Array<BluetoothLowEnergy.Uuid>}
                ]
            });
        } catch (e instanceof Lang.Exception) {
            failed("registerProfile", e.getErrorMessage());
        }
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
        if (!(handle instanceof BluetoothLowEnergy.ScanResult)) {
            return;
        }
        if (registered) {
            pair(handle);
        } else {
            held = handle;
        }
    }

    function enableNotifications() as Void {
        var characteristic = characteristicOf(notifier);
        var cccd = characteristic != null ? characteristic.getDescriptor(BluetoothLowEnergy.cccdUuid()) : null;
        if (cccd == null) {
            failed("enableNotifications", "no FF01 CCCD");
            return;
        }
        try {
            cccd.requestWrite([0x01, 0x00]b);
        } catch (e instanceof Lang.Exception) {
            failed("CCCD requestWrite", e.getErrorMessage());
        }
    }

    function write(bytes as ByteArray) as Void {
        var characteristic = characteristicOf(writer);
        if (characteristic == null) {
            failed("write", "no FF02");
            return;
        }
        try {
            characteristic.requestWrite(bytes, {:writeType => BluetoothLowEnergy.WRITE_TYPE_DEFAULT});
        } catch (e instanceof Lang.Exception) {
            failed("FF02 requestWrite", e.getErrorMessage());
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

    function onProfileRegister(uuid as BluetoothLowEnergy.Uuid, status as BluetoothLowEnergy.Status) as Void {
        if (!service.equals(uuid)) {
            return;
        }
        if (status != BluetoothLowEnergy.STATUS_SUCCESS) {
            failed("registerProfile", "status " + status);
            return;
        }
        registered = true;
        if (scanWanted) {
            setScanState(true);
        }
        var handle = held;
        held = null;
        if (handle != null) {
            pair(handle);
        }
    }

    function onScanResults(scanResults as BluetoothLowEnergy.Iterator) as Void {
        for (var result = scanResults.next(); result != null; result = scanResults.next()) {
            if (result instanceof BluetoothLowEnergy.ScanResult) {
                report(result);
            }
        }
    }

    function onConnectedStateChanged(device as BluetoothLowEnergy.Device,
            state as BluetoothLowEnergy.ConnectionState) as Void {
        // Released: a late callback for the unpaired device. While a device is paired, every callback
        // counts as its own until question 8 says whether owns() can tell them apart.
        if (self.device == null) {
            return;
        }
        connected = state == BluetoothLowEnergy.CONNECTION_STATE_CONNECTED;
        if (connected) {
            listener.onConnected();
        } else {
            listener.onDisconnected();
        }
    }

    function onDescriptorWrite(descriptor as BluetoothLowEnergy.Descriptor,
            status as BluetoothLowEnergy.Status) as Void {
        if (device == null || !connected) {
            return;
        }
        if (status == BluetoothLowEnergy.STATUS_SUCCESS
                && BluetoothLowEnergy.cccdUuid().equals(descriptor.getUuid())) {
            listener.onReady();
        }
    }

    function onCharacteristicChanged(characteristic as BluetoothLowEnergy.Characteristic,
            value as ByteArray) as Void {
        if (device == null || !connected) {
            return;
        }
        if (notifier.equals(characteristic.getUuid())) {
            listener.onChunk(value);
        }
    }

    // One advertisement: reported while a scan is wanted, when R13 keeps it.
    protected function report(result as BluetoothLowEnergy.ScanResult) as Void {
        if (!scanWanted) {
            return;
        }
        var name = result.getDeviceName();
        if (Links.keeps(name, listsFf00(result))) {
            listener.onFound(keyOf(result), name, result);
        }
    }

    // R12: the first manufacturer entry whose rebuilt address the result confirms, or null.
    // The company ID holds the address's last two bytes, so it differs from board to board.
    protected function keyOf(result as BluetoothLowEnergy.ScanResult) as String or Null {
        var entries = result.getManufacturerSpecificDataIterator();
        for (var entry = entries.next(); entry != null; entry = entries.next()) {
            if (!(entry instanceof Dictionary)) {
                continue;
            }
            var companyId = entry[:companyId];
            var data = entry[:data];
            if (companyId instanceof Number && data instanceof ByteArray) {
                var key = Jbd.addressFrom(companyId, data);
                if (key != null && result.hasAddress(key)) {
                    return key;
                }
            }
        }
        return null;
    }

    protected function listsFf00(result as BluetoothLowEnergy.ScanResult) as Boolean {
        var uuids = result.getServiceUuids();
        for (var uuid = uuids.next(); uuid != null; uuid = uuids.next()) {
            if (service.equals(uuid)) {
                return true;
            }
        }
        return false;
    }

    // Whether device is the object pairDevice returned. Nothing here acts on it yet.
    protected function owns(device as BluetoothLowEnergy.Device) as Boolean {
        return self.device != null && device.equals(self.device);
    }

    protected function failed(call as String, message as String or Null) as Void {
        System.println("BleLink " + call + ": " + message);
    }

    private function setScanState(on as Boolean) as Void {
        try {
            BluetoothLowEnergy.setScanState(on ? BluetoothLowEnergy.SCAN_STATE_SCANNING
                : BluetoothLowEnergy.SCAN_STATE_OFF);
        } catch (e instanceof Lang.Exception) {
            failed("setScanState", e.getErrorMessage());
        }
    }

    private function pair(result as BluetoothLowEnergy.ScanResult) as Void {
        unpair();
        try {
            device = BluetoothLowEnergy.pairDevice(result);
            if (device == null) {
                failed("pairDevice", "no device");
            }
        } catch (e instanceof Lang.Exception) {
            failed("pairDevice", e.getErrorMessage());
        }
    }

    private function unpair() as Void {
        var paired = device;
        device = null;
        connected = false;
        if (paired != null) {
            try {
                BluetoothLowEnergy.unpairDevice(paired);
            } catch (e instanceof Lang.Exception) {
                failed("unpairDevice", e.getErrorMessage());
            }
        }
    }

    private function characteristicOf(uuid as BluetoothLowEnergy.Uuid) as BluetoothLowEnergy.Characteristic or Null {
        var device = self.device;
        var service = device != null ? device.getService(self.service) : null;
        return service != null ? service.getCharacteristic(uuid) : null;
    }
}

// BleLink's listener until setListener. The live build also needs some class that defines these
// methods, or monkeyc reports BleLink's listener calls as undefined symbols.
(:live)
class SilentListener {

    function initialize() {
    }

    function onFound(key as String or Null, name as String or Null, handle as Handle) as Void {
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
