import Toybox.Application;
import Toybox.BluetoothLowEnergy;
import Toybox.Lang;

// The saved BMSes for the app: Stored's reads, the handles, and every write (D6, D18, D29). App only, so the glance
// never reaches a handle (D17).
class BmsStore {

    // D1
    static const MAX_BMSES = 8;
    // D6; only this file names it (D29).
    static const SCAN = "scan-";

    function initialize() {
    }

    function list() as Array<SavedBms> {
        return Stored.list();
    }

    // Null for anything but a ScanResult or, in mock and test builds, a String.
    function handle(key as String) as Handle or Null {
        var value = Storage.getValue(SCAN + key);
        if (value instanceof BluetoothLowEnergy.ScanResult || value instanceof String) {
            return value as Handle;
        }
        return null;
    }

    // The BMS's key, or null when it's new and 8 are saved. A BMS that's already saved keeps its key and takes any
    // reported name; a new one with a null key gets a counter key, and one with no name is named BMS <n> (D18, D29).
    function add(key as String or Null, name as String or Null, handle as Handle) as String or Null {
        var saved = list();
        // Before the limit, so a saved BMS found again with 8 saved keeps its key (D29).
        var at = key != null ? Stored.indexOf(saved, key) : indexOfHandle(saved, handle);
        if (at >= 0) {
            var bms = saved[at];
            if (name != null && !name.equals(bms.name)) {
                bms.name = name;
                write(saved);
            }
            if (!handle.equals(self.handle(bms.key))) {
                Storage.setValue(SCAN + bms.key, handle);
            }
            return bms.key;
        }
        if (saved.size() >= MAX_BMSES) {
            return null;
        }
        var bms = new SavedBms(key != null ? key : counterKey(saved), name != null ? name : counterName(saved));
        if (key == null) {
            // A counter key names no battery: a cycle under it is an earlier BMS's that a corrupt bmses lost, and
            // isn't this one's. An address keeps its cycle, as it names the same battery.
            Storage.deleteValue(Stored.CYCLE + bms.key);
        }
        Storage.setValue(SCAN + bms.key, handle);
        saved.add(bms);
        write(saved);
        return bms.key;
    }

    // Keeps the BMS's place; an unknown key changes nothing.
    function rename(key as String, name as String) as Void {
        var saved = list();
        var at = Stored.indexOf(saved, key);
        if (at >= 0) {
            saved[at].name = name;
            write(saved);
        }
    }

    // R15: the BMS's entry, handle, and cycle, and last when it names this BMS (D29).
    function forget(key as String) as Void {
        var saved = list();
        var kept = [] as Array<SavedBms>;
        for (var i = 0; i < saved.size(); i++) {
            if (!saved[i].key.equals(key)) {
                kept.add(saved[i]);
            }
        }
        write(kept);
        Storage.deleteValue(SCAN + key);
        Storage.deleteValue(Stored.CYCLE + key);
        if (key.equals(Storage.getValue(Stored.LAST))) {
            Storage.deleteValue(Stored.LAST);
        }
    }

    function cycle(key as String) as Array<Snapshot> {
        return Stored.cycle(key);
    }

    function saveCycle(key as String, cycle as Array<Snapshot>) as Void {
        var arrays = [] as Array<Storage.ValueType>;
        for (var i = 0; i < cycle.size(); i++) {
            arrays.add(cycle[i].toArray() as Array<Storage.ValueType>);
        }
        Storage.setValue(Stored.CYCLE + key, arrays);
    }

    function lastKey() as String or Null {
        return Stored.lastKey();
    }

    function setLast(key as String) as Void {
        Storage.setValue(Stored.LAST, key);
    }

    // The one place a BMS with a null key matches a saved one: the index of the BMS whose saved handle equals
    // handle, or -1. Whether ScanResult.equals matches one battery across scans is probe question 9, which may
    // change this rule.
    private function indexOfHandle(saved as Array<SavedBms>, handle as Handle) as Number {
        for (var i = 0; i < saved.size(); i++) {
            if (handle.equals(self.handle(saved[i].key))) {
                return i;
            }
        }
        return -1;
    }

    // D29: the smallest whole number no saved key uses; an address has colons, so they never collide.
    private function counterKey(saved as Array<SavedBms>) as String {
        var n = 1;
        while (Stored.indexOf(saved, n.toString()) >= 0) {
            n++;
        }
        return n.toString();
    }

    // D18 and D29: BMS <n> with the smallest n no saved BMS is named, whatever its key.
    private function counterName(saved as Array<SavedBms>) as String {
        var n = 1;
        while (named(saved, "BMS " + n)) {
            n++;
        }
        return "BMS " + n;
    }

    private function named(saved as Array<SavedBms>, name as String) as Boolean {
        for (var i = 0; i < saved.size(); i++) {
            if (saved[i].name.equals(name)) {
                return true;
            }
        }
        return false;
    }

    // bmses as D6's [key, name] pairs.
    private function write(saved as Array<SavedBms>) as Void {
        var pairs = [] as Array<Storage.ValueType>;
        for (var i = 0; i < saved.size(); i++) {
            pairs.add([saved[i].key, saved[i].name] as Array<Storage.ValueType>);
        }
        Storage.setValue(Stored.BMSES, pairs);
    }
}
