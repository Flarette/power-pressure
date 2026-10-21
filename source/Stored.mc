import Toybox.Application;
import Toybox.Lang;

// The saved BMSes as the glance reads them (D6, D29). The glance reaches all of it, so everything here is (:glance),
// and it reads only bmses, last, and cycle-<key>: the saved handles are BmsStore's alone (D17).

(:glance)
class SavedBms {
    var key as String;
    var name as String;

    function initialize(key as String, name as String) {
        self.key = key;
        self.name = name;
    }
}

(:glance)
module Stored {

    // D6's Storage keys that the glance reads.
    const BMSES = "bmses";
    const LAST = "last";
    const CYCLE = "cycle-";

    // In the order found (D1). Anything but an array loads as empty, and anything but a pair of two Strings is
    // dropped (D29).
    function list() as Array<SavedBms> {
        var saved = [] as Array<SavedBms>;
        var value = Storage.getValue(BMSES);
        if (!(value instanceof Array)) {
            return saved;
        }
        for (var i = 0; i < value.size(); i++) {
            var pair = value[i];
            if (pair instanceof Array && pair.size() == 2 && pair[0] instanceof String && pair[1] instanceof String) {
                saved.add(new SavedBms(pair[0] as String, pair[1] as String));
            }
        }
        return saved;
    }

    // Anything but an array loads as empty, and the snapshots fromArray rejects are dropped (D6, D29).
    function cycle(key as String) as Array<Snapshot> {
        var cycle = [] as Array<Snapshot>;
        var value = Storage.getValue(CYCLE + key);
        if (!(value instanceof Array)) {
            return cycle;
        }
        for (var i = 0; i < value.size(); i++) {
            var snapshot = Snapshot.fromArray(value[i]);
            if (snapshot != null) {
                cycle.add(snapshot);
            }
        }
        return cycle;
    }

    // Null unless last names a saved BMS (D29).
    function lastKey() as String or Null {
        var saved = list();
        var at = indexOf(saved, Storage.getValue(LAST));
        return at < 0 ? null : saved[at].key;
    }

    // The last viewed BMS's name and cycle, or the first saved one's (D1); null when none is saved.
    function glanceSource() as [String, Array<Snapshot>] or Null {
        var saved = list();
        if (saved.size() == 0) {
            return null;
        }
        var at = indexOf(saved, Storage.getValue(LAST));
        var bms = saved[at < 0 ? 0 : at];
        return [bms.name, cycle(bms.key)] as [String, Array<Snapshot>];
    }

    // Public only because Monkey C modules can't hold private functions.

    // The index of the BMS saved under key, or -1.
    function indexOf(saved as Array<SavedBms>, key as Object or Null) as Number {
        for (var i = 0; i < saved.size(); i++) {
            if (saved[i].key.equals(key)) {
                return i;
            }
        }
        return -1;
    }
}
