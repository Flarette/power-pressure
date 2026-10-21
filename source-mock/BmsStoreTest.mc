import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

// The saved BMSes (D6, D18, D29), with string handles as in mock and test builds. Storage keys are written out
// here, so a test fails when D6's format changes.
(:test)
module StoreCases {
    // The owner's BMS (R12).
    const OWNER = "A4:C1:37:AA:BB:CC";
    const NAME = "JBD-SP16S020-L8S";

    // The nth of 9 more addresses, from 1.
    function address(n as Number) as String {
        return "A4:C1:37:00:00:0" + n;
    }

    // Every BMS key a test here can create: OWNER, the 9 addresses, and the counter keys "1" to "9".
    function keys() as Array<String> {
        var keys = [OWNER] as Array<String>;
        for (var n = 1; n <= 9; n++) {
            keys.add(address(n));
            keys.add(n.toString());
        }
        return keys;
    }

    // The saved BMSes in order, as "key=name" joined by "; ".
    function listed(store as BmsStore) as String {
        var saved = store.list();
        var text = "";
        for (var i = 0; i < saved.size(); i++) {
            text += (i > 0 ? "; " : "") + saved[i].key + "=" + saved[i].name;
        }
        return text;
    }

    // Saves address(1) to address(8), the most D1 allows, as "JBD-<n>" with handle "h<n>".
    function fill(logger as Logger, store as BmsStore) as Boolean {
        var ok = true;
        for (var n = 1; n <= 8; n++) {
            ok = CycleCases.equal(logger, store.add(address(n), "JBD-" + n, "h" + n), address(n)) && ok;
        }
        return ok;
    }

    function glanceSource(logger as Logger, name as String, cycleSize as Number) as Boolean {
        var source = Stored.glanceSource();
        if (source == null) {
            logger.error("no glance source");
            return false;
        }
        return CycleCases.equal(logger, source[0], name) && CycleCases.equal(logger, source[1].size(), cycleSize);
    }
}

// Saves and clears every Storage key the tests here can touch; restore() puts them back. The clear matters, as the
// simulator keeps Storage from earlier runs of the app.
(:test)
class Sandbox {
    var names as Array<String> = ["bmses", "last"] as Array<String>;
    var saved as Array<Storage.ValueType> = [] as Array<Storage.ValueType>;

    function initialize() {
        var keys = StoreCases.keys();
        for (var i = 0; i < keys.size(); i++) {
            names.add("scan-" + keys[i]);
            names.add("cycle-" + keys[i]);
        }
        for (var i = 0; i < names.size(); i++) {
            saved.add(Storage.getValue(names[i]));
            Storage.deleteValue(names[i]);
        }
    }

    function restore() as Void {
        for (var i = 0; i < names.size(); i++) {
            if (saved[i] == null) {
                Storage.deleteValue(names[i]);
            } else {
                Storage.setValue(names[i], saved[i]);
            }
        }
    }
}

// D6: bmses holds [key, name] pairs and scan-<key> the handle.
(:test)
function storeAddsABmsUnderItsAddress(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var ok = CycleCases.equal(logger, store.add(StoreCases.OWNER, StoreCases.NAME, "h1"), StoreCases.OWNER);
        ok = CycleCases.equal(logger, StoreCases.listed(store), StoreCases.OWNER + "=" + StoreCases.NAME) && ok;
        ok = CycleCases.equal(logger, store.handle(StoreCases.OWNER), "h1") && ok;
        ok = CycleCases.equal(logger, Storage.getValue("scan-" + StoreCases.OWNER), "h1") && ok;
        var bmses = Storage.getValue("bmses");
        if (!(bmses instanceof Array) || bmses.size() != 1 || !(bmses[0] instanceof Array)) {
            logger.error("bmses is <" + bmses + ">, expected one pair");
            return false;
        }
        var pair = bmses[0] as Array<Storage.ValueType>;
        ok = CycleCases.equal(logger, pair.size(), 2) && ok;
        ok = CycleCases.equal(logger, pair[0], StoreCases.OWNER) && ok;
        return CycleCases.equal(logger, pair[1], StoreCases.NAME) && ok;
    } finally {
        box.restore();
    }
}

// D29: a reported name replaces the saved one, and a handle that isn't equals replaces scan-<key>.
(:test)
function storeUpdatesARepeatAddWithAName(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        store.add(StoreCases.OWNER, null, "h1");
        var ok = CycleCases.equal(logger, store.add(StoreCases.OWNER, StoreCases.NAME, "h2"), StoreCases.OWNER);
        ok = CycleCases.equal(logger, StoreCases.listed(store), StoreCases.OWNER + "=" + StoreCases.NAME) && ok;
        return CycleCases.equal(logger, store.handle(StoreCases.OWNER), "h2") && ok;
    } finally {
        box.restore();
    }
}

// D29: no reported name keeps the saved one.
(:test)
function storeKeepsTheNameOfARepeatAddWithNone(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        store.add(StoreCases.OWNER, StoreCases.NAME, "h1");
        var ok = CycleCases.equal(logger, store.add(StoreCases.OWNER, null, "h1"), StoreCases.OWNER);
        return CycleCases.equal(logger, StoreCases.listed(store), StoreCases.OWNER + "=" + StoreCases.NAME) && ok;
    } finally {
        box.restore();
    }
}

// A null key matches a saved handle, whatever that BMS's key; another handle is a new BMS with a counter key (D29).
(:test)
function storeMatchesANullKeyByItsHandle(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var ok = CycleCases.equal(logger, store.add(StoreCases.OWNER, StoreCases.NAME, "h0"), StoreCases.OWNER);
        ok = CycleCases.equal(logger, store.add(null, "JBD-A", "h1"), "1") && ok;
        ok = CycleCases.equal(logger, store.add(null, "JBD-A", "h1"), "1") && ok;
        ok = CycleCases.equal(logger, store.add(null, null, "h0"), StoreCases.OWNER) && ok;
        ok = CycleCases.equal(logger, store.add(null, "JBD-B", "h2"), "2") && ok;
        ok = CycleCases.equal(logger, store.handle("2"), "h2") && ok;
        return CycleCases.equal(logger, StoreCases.listed(store),
            StoreCases.OWNER + "=" + StoreCases.NAME + "; 1=JBD-A; 2=JBD-B") && ok;
    } finally {
        box.restore();
    }
}

// D1: at most 8, in the order found; a refused add writes nothing.
(:test)
function storeRefusesANinthBms(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var ok = StoreCases.fill(logger, store);
        var full = "";
        for (var n = 1; n <= 8; n++) {
            full += (n > 1 ? "; " : "") + StoreCases.address(n) + "=JBD-" + n;
        }
        ok = CycleCases.equal(logger, store.add(StoreCases.address(9), "JBD-9", "h9"), null) && ok;
        ok = CycleCases.equal(logger, store.add(null, "JBD-X", "hX"), null) && ok;
        ok = CycleCases.equal(logger, Storage.getValue("scan-" + StoreCases.address(9)), null) && ok;
        ok = CycleCases.equal(logger, Storage.getValue("scan-1"), null) && ok;
        return CycleCases.equal(logger, StoreCases.listed(store), full) && ok;
    } finally {
        box.restore();
    }
}

// D29: with 8 saved, a BMS found again still gets its key.
(:test)
function storeMatchesASavedBmsBeforeTheLimit(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var ok = StoreCases.fill(logger, store);
        ok = CycleCases.equal(logger, store.add(StoreCases.address(3), "JBD-3", "h3"), StoreCases.address(3)) && ok;
        ok = CycleCases.equal(logger, store.add(null, null, "h5"), StoreCases.address(5)) && ok;
        return CycleCases.equal(logger, store.list().size(), 8) && ok;
    } finally {
        box.restore();
    }
}

(:test)
function storeRenamesABmsInPlace(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        store.add(StoreCases.address(1), "JBD-1", "h1");
        store.add(StoreCases.address(2), "JBD-2", "h2");
        store.add(StoreCases.address(3), "JBD-3", "h3");
        store.rename(StoreCases.address(2), "Van");
        store.rename(StoreCases.OWNER, "Not saved");
        return CycleCases.equal(logger, StoreCases.listed(store), StoreCases.address(1) + "=JBD-1; "
            + StoreCases.address(2) + "=Van; " + StoreCases.address(3) + "=JBD-3");
    } finally {
        box.restore();
    }
}

// R15: forgetting a BMS deletes its entry, its handle, its cycle, and last when last names it.
(:test)
function storeForgetsABmsAndTheLastThatNamesIt(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        store.add(StoreCases.address(1), "JBD-1", "h1");
        store.add(StoreCases.OWNER, StoreCases.NAME, "h0");
        store.saveCycle(StoreCases.OWNER, [CycleCases.a()] as Array<Snapshot>);
        store.setLast(StoreCases.OWNER);
        store.forget(StoreCases.OWNER);
        var ok = CycleCases.equal(logger, StoreCases.listed(store), StoreCases.address(1) + "=JBD-1");
        ok = CycleCases.equal(logger, Storage.getValue("scan-" + StoreCases.OWNER), null) && ok;
        ok = CycleCases.equal(logger, Storage.getValue("cycle-" + StoreCases.OWNER), null) && ok;
        return CycleCases.equal(logger, Storage.getValue("last"), null) && ok;
    } finally {
        box.restore();
    }
}

(:test)
function storeForgetKeepsALastThatNamesAnother(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        store.add(StoreCases.address(1), "JBD-1", "h1");
        store.add(StoreCases.OWNER, StoreCases.NAME, "h0");
        store.saveCycle(StoreCases.address(1), [CycleCases.a()] as Array<Snapshot>);
        store.setLast(StoreCases.address(1));
        store.forget(StoreCases.OWNER);
        var ok = CycleCases.equal(logger, store.lastKey(), StoreCases.address(1));
        ok = CycleCases.equal(logger, store.handle(StoreCases.address(1)), "h1") && ok;
        return CycleCases.equal(logger, store.cycle(StoreCases.address(1)).size(), 1) && ok;
    } finally {
        box.restore();
    }
}

// D29: the smallest whole number no saved key uses.
(:test)
function storeReusesACounterKeyAfterAForget(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        store.add(null, "JBD-A", "h1");
        store.add(null, "JBD-B", "h2");
        store.forget("1");
        var ok = CycleCases.equal(logger, store.add(null, "JBD-C", "h3"), "1");
        ok = CycleCases.equal(logger, store.handle("1"), "h3") && ok;
        return CycleCases.equal(logger, StoreCases.listed(store), "2=JBD-B; 1=JBD-C") && ok;
    } finally {
        box.restore();
    }
}

// A counter key names no battery, so a cycle that a corrupt bmses left under it isn't the new BMS's.
(:test)
function storeClearsAnOrphanedCycleWhenACounterKeyIsReused(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var ok = CycleCases.equal(logger, store.add(null, "Old battery", "old-handle"), "1");
        store.saveCycle("1", CycleCases.cycleAfter(2));
        Storage.setValue("bmses", "corrupt");
        ok = CycleCases.equal(logger, store.add(null, "New battery", "new-handle"), "1") && ok;
        return CycleCases.equal(logger, store.cycle("1").size(), 0) && ok;
    } finally {
        box.restore();
    }
}

// An address names one battery, so a new entry under it keeps the cycle a corrupt bmses left.
(:test)
function storeKeepsTheCycleOfANewEntryUnderAnAddress(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var ok = CycleCases.equal(logger, store.add(StoreCases.OWNER, "Old battery", "old-handle"), StoreCases.OWNER);
        store.saveCycle(StoreCases.OWNER, CycleCases.cycleAfter(2));
        Storage.setValue("bmses", "corrupt");
        ok = CycleCases.equal(logger, store.add(StoreCases.OWNER, "New battery", "new-handle"), StoreCases.OWNER)
            && ok;
        return CycleCases.equal(logger, store.cycle(StoreCases.OWNER).size(), 2) && ok;
    } finally {
        box.restore();
    }
}

// D18 and D29: BMS <n> takes the smallest n no saved BMS is named, whatever the keys, until a scan reports a name.
(:test)
function storeNamesAnUnnamedBmsByTheSmallestFreeNumber(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var ok = CycleCases.equal(logger, store.add(StoreCases.OWNER, null, "h0"), StoreCases.OWNER);
        ok = CycleCases.equal(logger, store.add(null, "JBD-A", "h1"), "1") && ok;
        ok = CycleCases.equal(logger, store.add(null, null, "h2"), "2") && ok;
        ok = CycleCases.equal(logger, StoreCases.listed(store),
            StoreCases.OWNER + "=BMS 1; 1=JBD-A; 2=BMS 2") && ok;
        store.forget(StoreCases.OWNER);
        ok = CycleCases.equal(logger, store.add(null, null, "h3"), "3") && ok;
        ok = CycleCases.equal(logger, store.add(null, "JBD-C", "h2"), "2") && ok;
        return CycleCases.equal(logger, StoreCases.listed(store), "1=JBD-A; 2=JBD-C; 3=BMS 1") && ok;
    } finally {
        box.restore();
    }
}

// The glance shows the BMS last viewed, or the first saved (D1, R24); last names a saved BMS or nothing (D29).
(:test)
function storedGlanceSourceFallsBackToTheFirstSaved(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var ok = CycleCases.equal(logger, Stored.glanceSource(), null);
        var store = new BmsStore();
        store.add(StoreCases.address(1), "JBD-1", "h1");
        store.add(StoreCases.OWNER, StoreCases.NAME, "h0");
        store.saveCycle(StoreCases.OWNER, CycleCases.cycleAfter(2));
        ok = StoreCases.glanceSource(logger, "JBD-1", 0) && ok;
        store.setLast(StoreCases.OWNER);
        ok = CycleCases.equal(logger, Stored.lastKey(), StoreCases.OWNER) && ok;
        ok = StoreCases.glanceSource(logger, StoreCases.NAME, 2) && ok;
        store.setLast(StoreCases.address(9));
        ok = CycleCases.equal(logger, Stored.lastKey(), null) && ok;
        return StoreCases.glanceSource(logger, "JBD-1", 0) && ok;
    } finally {
        box.restore();
    }
}

// D6 and D29: anything but an array is empty, and only pairs of two strings load.
(:test)
function storedLoadsACorruptBmsesAsEmpty(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        Storage.setValue("bmses", "corrupt");
        var ok = CycleCases.equal(logger, StoreCases.listed(store), "");
        ok = CycleCases.equal(logger, Stored.glanceSource(), null) && ok;
        Storage.setValue("bmses", [
            [StoreCases.OWNER, StoreCases.NAME] as Array<Storage.ValueType>,
            [1, "JBD-1"] as Array<Storage.ValueType>,
            [StoreCases.address(1)] as Array<Storage.ValueType>,
            StoreCases.address(2),
            [StoreCases.address(3), "JBD-3", "extra"] as Array<Storage.ValueType>,
            [StoreCases.address(4), null] as Array<Storage.ValueType>,
            [StoreCases.address(5), "JBD-5"] as Array<Storage.ValueType>
        ] as Array<Storage.ValueType>);
        return CycleCases.equal(logger, StoreCases.listed(store),
            StoreCases.OWNER + "=" + StoreCases.NAME + "; " + StoreCases.address(5) + "=JBD-5") && ok;
    } finally {
        box.restore();
    }
}

// D6 and D29: anything but an array is empty, and the snapshots fromArray rejects are dropped.
(:test)
function storedDropsCorruptSnapshots(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var key = "cycle-" + StoreCases.OWNER;
        Storage.setValue(key, 42);
        var ok = CycleCases.equal(logger, store.cycle(StoreCases.OWNER).size(), 0);
        var a = CycleCases.a();
        var b = CycleCases.b();
        Storage.setValue(key, [
            a.toArray(),
            [a.time, 4000, CycleCases.NOMINAL, 32] as Array<Storage.ValueType>,
            "corrupt",
            [a.time, 4000, CycleCases.NOMINAL, 32, -500, 2600, 9] as Array<Storage.ValueType>,
            b.toArray()
        ] as Array<Storage.ValueType>);
        var cycle = Stored.cycle(StoreCases.OWNER);
        ok = CycleCases.equal(logger, cycle.size(), 2) && ok;
        if (cycle.size() != 2) {
            return false;
        }
        ok = CycleCases.equal(logger, cycle[0].time, a.time) && ok;
        return CycleCases.equal(logger, cycle[1].time, b.time) && ok;
    } finally {
        box.restore();
    }
}

// D6: cycle-<key> holds the snapshots as their arrays.
(:test)
function storeSavesACycleItReadsBack(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        store.saveCycle(StoreCases.OWNER, CycleCases.cycleAfter(2));
        var raw = Storage.getValue("cycle-" + StoreCases.OWNER);
        if (!(raw instanceof Array) || raw.size() != 2) {
            logger.error("cycle-<key> is <" + raw + ">, expected two snapshots");
            return false;
        }
        // S2's B: 13:00, 3612, 12500, 29%, -2.10 A, 25.95 V, Discharging.
        var b = [CycleCases.at(0, 13, 0), 3612, 12500, 29, -210, 2595, 0] as Array<Number>;
        var ok = CycleCases.equal(logger, "" + raw[1], b.toString());
        var cycle = store.cycle(StoreCases.OWNER);
        ok = CycleCases.equal(logger, cycle.size(), 2) && ok;
        if (cycle.size() != 2) {
            return false;
        }
        ok = CycleCases.equal(logger, cycle[0].time, CycleCases.at(0, 9, 2)) && ok;
        ok = CycleCases.equal(logger, cycle[1].remaining, 3612) && ok;
        return CycleCases.equal(logger, cycle[1].state, STATE_DISCHARGING) && ok;
    } finally {
        box.restore();
    }
}
