import Toybox.Application;
import Toybox.BluetoothLowEnergy;
import Toybox.Lang;

// The chosen BMSes for the app: Stored's reads, the handles, and every write (D6, D18, D29). App only, so the
// glance never reaches a handle (D17).
class BmsStore {

    // R39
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

    // The key of the saved BMS whose handle equals handle, or null (R12).
    function keyOf(handle as Handle) as String or Null {
        var saved = list();
        var at = indexOfHandle(saved, handle);
        return at < 0 ? null : saved[at].key;
    }

    // A BMS whose handle equals a saved one keeps its key and place and takes any reported name. A new one goes
    // last, as it hasn't been used, under a counter key and, with no name, as BMS <n>; at a ninth, the least
    // recently used goes first (R39, D18, D29). Only setCurrent reorders.
    function choose(name as String or Null, handle as Handle) as String {
        var saved = list();
        var at = indexOfHandle(saved, handle);
        if (at >= 0) {
            var bms = saved[at];
            if (name != null && !name.equals(bms.name)) {
                bms.name = name;
                write(saved);
            }
            return bms.key;
        }
        // Leaves room for the new BMS even when a stored list holds more than 8.
        while (saved.size() >= MAX_BMSES) {
            var dropped = saved[saved.size() - 1];
            saved = saved.slice(0, saved.size() - 1);
            Storage.deleteValue(SCAN + dropped.key);
            Storage.deleteValue(Stored.CYCLE + dropped.key);
            clearCurrent(dropped.key);
        }
        var bms = new SavedBms(counterKey(saved), name != null ? name : counterName(saved));
        // A counter key names no battery: a cycle or a last under it is an earlier BMS's that a corrupt bmses lost.
        Storage.deleteValue(Stored.CYCLE + bms.key);
        clearCurrent(bms.key);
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

    function currentKey() as String or Null {
        return Stored.currentKey();
    }

    // Writes last and moves the BMS to the front, as the most recently used (D6, D29); an unknown key changes
    // nothing.
    function setCurrent(key as String) as Void {
        var saved = list();
        var at = Stored.indexOf(saved, key);
        if (at < 0) {
            return;
        }
        var ordered = [saved[at]] as Array<SavedBms>;
        ordered.addAll(saved.slice(0, at));
        ordered.addAll(saved.slice(at + 1, null));
        write(ordered);
        Storage.setValue(Stored.LAST, key);
    }

    // Deletes last when it names key, so last never outlives its BMS or passes to a new one.
    private function clearCurrent(key as String) as Void {
        if (key.equals(Storage.getValue(Stored.LAST))) {
            Storage.deleteValue(Stored.LAST);
        }
    }

    // The index of the BMS whose saved handle equals handle, or -1. ScanResult.equals matched one battery across
    // scans and restarts in probe v2 (R12).
    private function indexOfHandle(saved as Array<SavedBms>, handle as Handle) as Number {
        for (var i = 0; i < saved.size(); i++) {
            if (handle.equals(self.handle(saved[i].key))) {
                return i;
            }
        }
        return -1;
    }

    // D29: the smallest whole number no saved key uses.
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

    // bmses as D6's [key, name] pairs, most recently used first.
    private function write(saved as Array<SavedBms>) as Void {
        var pairs = [] as Array<Storage.ValueType>;
        for (var i = 0; i < saved.size(); i++) {
            pairs.add([saved[i].key, saved[i].name] as Array<Storage.ValueType>);
        }
        Storage.setValue(Stored.BMSES, pairs);
    }
}
