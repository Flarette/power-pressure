import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

// The chosen BMSes (D6, D18, D29, R39), with string handles as in mock and test builds. Storage keys are written
// out here, so a test fails when D6's format changes.
(:test)
module StoreCases {
    // The owner's BMS (R12).
    const NAME = "JBD-SP16S020-L8S";

    // Every BMS key a test here can create: the counter keys "1" to "10".
    function keys() as Array<String> {
        var keys = [] as Array<String>;
        for (var n = 1; n <= 10; n++) {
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

    // Chooses 8 BMSes, the most R39 keeps, as "JBD-<n>" with handle "h<n>"; each takes counter key n.
    function fill(logger as Logger, store as BmsStore) as Boolean {
        var ok = true;
        for (var n = 1; n <= 8; n++) {
            ok = CycleCases.equal(logger, store.choose("JBD-" + n, "h" + n), n.toString()) && ok;
        }
        return ok;
    }

    // Writes bmses directly, with keys from to to in that order, as "JBD-<n>" with handle "h<n>", so a test can
    // set an order or a last that choose and setCurrent wouldn't leave.
    function seed(from as Number, to as Number) as Void {
        var pairs = [] as Array<Storage.ValueType>;
        for (var n = from; n <= to; n++) {
            pairs.add([n.toString(), "JBD-" + n] as Array<Storage.ValueType>);
            Storage.setValue("scan-" + n, "h" + n);
        }
        Storage.setValue("bmses", pairs);
    }

    // "1=JBD-1; ...; 8=JBD-8", as fill leaves them.
    function filled() as String {
        var text = "";
        for (var n = 1; n <= 8; n++) {
            text += (n > 1 ? "; " : "") + n + "=JBD-" + n;
        }
        return text;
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

// D6: bmses holds [key, name] pairs and scan-<key> the handle; a new BMS takes a counter key (D29).
(:test)
function storeChoosesANewBmsUnderACounterKey(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var ok = CycleCases.equal(logger, store.choose(StoreCases.NAME, "h1"), "1");
        ok = CycleCases.equal(logger, StoreCases.listed(store), "1=" + StoreCases.NAME) && ok;
        ok = CycleCases.equal(logger, store.handle("1"), "h1") && ok;
        ok = CycleCases.equal(logger, Storage.getValue("scan-1"), "h1") && ok;
        var bmses = Storage.getValue("bmses");
        if (!(bmses instanceof Array) || bmses.size() != 1 || !(bmses[0] instanceof Array)) {
            logger.error("bmses is <" + bmses + ">, expected one pair");
            return false;
        }
        var pair = bmses[0] as Array<Storage.ValueType>;
        ok = CycleCases.equal(logger, pair.size(), 2) && ok;
        ok = CycleCases.equal(logger, pair[0], "1") && ok;
        return CycleCases.equal(logger, pair[1], StoreCases.NAME) && ok;
    } finally {
        box.restore();
    }
}

// D29: a handle that equals a saved one keeps its key and takes the reported name.
(:test)
function storeKeepsOneKeyForAHandleChosenTwice(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var ok = CycleCases.equal(logger, store.choose(null, "h1"), "1");
        ok = CycleCases.equal(logger, store.choose(StoreCases.NAME, "h" + 1), "1") && ok;
        ok = CycleCases.equal(logger, StoreCases.listed(store), "1=" + StoreCases.NAME) && ok;
        return CycleCases.equal(logger, Storage.getValue("scan-2"), null) && ok;
    } finally {
        box.restore();
    }
}

// D29: no reported name keeps the saved one.
(:test)
function storeKeepsTheNameOfARepeatChoiceWithNone(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        store.choose(StoreCases.NAME, "h1");
        var ok = CycleCases.equal(logger, store.choose(null, "h1"), "1");
        return CycleCases.equal(logger, StoreCases.listed(store), "1=" + StoreCases.NAME) && ok;
    } finally {
        box.restore();
    }
}

// Only setCurrent reorders: a new BMS goes last, as it hasn't been used, and a match keeps its place.
(:test)
function storeAppendsANewBmsAndKeepsAMatchInPlace(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var ok = CycleCases.equal(logger, store.choose(StoreCases.NAME, "h0"), "1");
        ok = CycleCases.equal(logger, store.choose("JBD-A", "h1"), "2") && ok;
        ok = CycleCases.equal(logger, store.choose(null, "h0"), "1") && ok;
        ok = CycleCases.equal(logger, store.choose("JBD-B", "h2"), "3") && ok;
        ok = CycleCases.equal(logger, store.handle("3"), "h2") && ok;
        return CycleCases.equal(logger, StoreCases.listed(store), "1=" + StoreCases.NAME + "; 2=JBD-A; 3=JBD-B")
            && ok;
    } finally {
        box.restore();
    }
}

// R39: a ninth choice drops the least recently used, and the new BMS takes the key that frees, with its own handle
// and no cycle.
(:test)
function storeDropsTheLeastRecentlyUsedAtANinthChoice(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var ok = StoreCases.fill(logger, store);
        store.saveCycle("4", CycleCases.cycleAfter(2));
        var used = [1, 2, 3, 5, 6, 7, 8] as Array<Number>;
        for (var i = 0; i < used.size(); i++) {
            store.setCurrent(used[i].toString());
        }
        ok = CycleCases.equal(logger, store.choose("JBD-9", "h9"), "4") && ok;
        ok = CycleCases.equal(logger, StoreCases.listed(store),
            "8=JBD-8; 7=JBD-7; 6=JBD-6; 5=JBD-5; 3=JBD-3; 2=JBD-2; 1=JBD-1; 4=JBD-9") && ok;
        ok = CycleCases.equal(logger, store.keyOf("h4"), null) && ok;
        ok = CycleCases.equal(logger, store.handle("4"), "h9") && ok;
        ok = CycleCases.equal(logger, store.cycle("4").size(), 0) && ok;
        return CycleCases.equal(logger, store.currentKey(), "8") && ok;
    } finally {
        box.restore();
    }
}

// R39 and D29: the dropped BMS's scan- and cycle- keys go with it, even when the new BMS takes another key.
(:test)
function storeDeletesTheKeysOfTheBmsItDrops(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        StoreCases.seed(2, 9);
        store.saveCycle("9", CycleCases.cycleAfter(2));
        var ok = CycleCases.equal(logger, store.choose("JBD-X", "hX"), "1");
        ok = CycleCases.equal(logger, Storage.getValue("scan-9"), null) && ok;
        ok = CycleCases.equal(logger, Storage.getValue("cycle-9"), null) && ok;
        ok = CycleCases.equal(logger, store.handle("1"), "hX") && ok;
        return CycleCases.equal(logger, StoreCases.listed(store),
            "2=JBD-2; 3=JBD-3; 4=JBD-4; 5=JBD-5; 6=JBD-6; 7=JBD-7; 8=JBD-8; 1=JBD-X") && ok;
    } finally {
        box.restore();
    }
}

// R39 and D37: a stored list longer than 8 is trimmed from the end to 7, so 8 remain with the new BMS.
(:test)
function storeTrimsALongerListToMakeRoom(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        StoreCases.seed(1, 10);
        var ok = CycleCases.equal(logger, store.choose("JBD-X", "hX"), "8");
        ok = CycleCases.equal(logger, Storage.getValue("scan-9"), null) && ok;
        ok = CycleCases.equal(logger, Storage.getValue("scan-10"), null) && ok;
        ok = CycleCases.equal(logger, store.handle("8"), "hX") && ok;
        return CycleCases.equal(logger, StoreCases.listed(store),
            "1=JBD-1; 2=JBD-2; 3=JBD-3; 4=JBD-4; 5=JBD-5; 6=JBD-6; 7=JBD-7; 8=JBD-X") && ok;
    } finally {
        box.restore();
    }
}

// last never outlives its BMS: a drop deletes the last that names it, so the new BMS under that key isn't current.
(:test)
function storeDeletesTheLastOfADroppedBms(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        StoreCases.seed(1, 8);
        Storage.setValue("last", "8");
        var ok = CycleCases.equal(logger, store.choose("JBD-9", "h9"), "8");
        ok = CycleCases.equal(logger, Storage.getValue("last"), null) && ok;
        ok = CycleCases.equal(logger, store.currentKey(), null) && ok;
        return CycleCases.equal(logger, Stored.glanceSource(), null) && ok;
    } finally {
        box.restore();
    }
}

// last never passes to a new BMS: one that a corrupt or hand-seeded bmses orphaned goes when its key is taken.
(:test)
function storeClearsAnOrphanedLastWhenACounterKeyIsReused(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        StoreCases.seed(1, 2);
        Storage.setValue("last", "3");
        var ok = CycleCases.equal(logger, store.choose("JBD-X", "hX"), "3");
        ok = CycleCases.equal(logger, Storage.getValue("last"), null) && ok;
        return CycleCases.equal(logger, store.currentKey(), null) && ok;
    } finally {
        box.restore();
    }
}

// A drop keeps the last of a BMS that survives it.
(:test)
function storeKeepsTheLastOfABmsThatSurvivesADrop(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        StoreCases.seed(1, 8);
        Storage.setValue("last", "2");
        var ok = CycleCases.equal(logger, store.choose("JBD-9", "h9"), "8");
        ok = CycleCases.equal(logger, store.currentKey(), "2") && ok;
        return StoreCases.glanceSource(logger, "JBD-2", 0) && ok;
    } finally {
        box.restore();
    }
}

// D29: with 8 saved, a BMS chosen again keeps its key, and nothing is dropped.
(:test)
function storeMatchesASavedBmsBeforeTheLimit(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var ok = StoreCases.fill(logger, store);
        ok = CycleCases.equal(logger, store.choose("JBD-3", "h3"), "3") && ok;
        ok = CycleCases.equal(logger, store.choose(null, "h8"), "8") && ok;
        return CycleCases.equal(logger, StoreCases.listed(store), StoreCases.filled()) && ok;
    } finally {
        box.restore();
    }
}

// D29: setCurrent writes last and moves the BMS to the front; an unknown key changes nothing.
(:test)
function storeSetCurrentMovesTheBmsToTheFront(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        store.choose("JBD-1", "h1");
        store.choose("JBD-2", "h2");
        store.choose("JBD-3", "h3");
        store.setCurrent("2");
        var ok = CycleCases.equal(logger, StoreCases.listed(store), "2=JBD-2; 1=JBD-1; 3=JBD-3");
        ok = CycleCases.equal(logger, Storage.getValue("last"), "2") && ok;
        store.setCurrent("3");
        ok = CycleCases.equal(logger, StoreCases.listed(store), "3=JBD-3; 2=JBD-2; 1=JBD-1") && ok;
        ok = CycleCases.equal(logger, store.currentKey(), "3") && ok;
        store.setCurrent("9");
        ok = CycleCases.equal(logger, StoreCases.listed(store), "3=JBD-3; 2=JBD-2; 1=JBD-1") && ok;
        return CycleCases.equal(logger, Storage.getValue("last"), "3") && ok;
    } finally {
        box.restore();
    }
}

// R12: a handle that equals a saved one, not the same object, finds its key.
(:test)
function storeKeyOfFindsAnEqualHandle(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var ok = CycleCases.equal(logger, store.keyOf("h1"), null);
        store.choose(StoreCases.NAME, "h1");
        store.choose("JBD-A", "h2");
        ok = CycleCases.equal(logger, store.keyOf("h" + 2), "2") && ok;
        ok = CycleCases.equal(logger, store.keyOf("h" + 1), "1") && ok;
        return CycleCases.equal(logger, store.keyOf("h3"), null) && ok;
    } finally {
        box.restore();
    }
}

(:test)
function storeRenamesABmsInPlace(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        store.choose("JBD-1", "h1");
        store.choose("JBD-2", "h2");
        store.choose("JBD-3", "h3");
        store.rename("2", "Van");
        store.rename("9", "Not saved");
        return CycleCases.equal(logger, StoreCases.listed(store), "1=JBD-1; 2=Van; 3=JBD-3");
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
        var ok = CycleCases.equal(logger, store.choose("Old battery", "old-handle"), "1");
        store.saveCycle("1", CycleCases.cycleAfter(2));
        Storage.setValue("bmses", "corrupt");
        ok = CycleCases.equal(logger, store.choose("New battery", "new-handle"), "1") && ok;
        return CycleCases.equal(logger, store.cycle("1").size(), 0) && ok;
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
        var ok = CycleCases.equal(logger, store.choose(null, "h0"), "1");
        ok = CycleCases.equal(logger, store.choose("JBD-A", "h1"), "2") && ok;
        ok = CycleCases.equal(logger, store.choose(null, "h2"), "3") && ok;
        ok = CycleCases.equal(logger, StoreCases.listed(store), "1=BMS 1; 2=JBD-A; 3=BMS 2") && ok;
        ok = CycleCases.equal(logger, store.choose(StoreCases.NAME, "h0"), "1") && ok;
        ok = CycleCases.equal(logger, store.choose(null, "h3"), "4") && ok;
        return CycleCases.equal(logger, StoreCases.listed(store),
            "1=" + StoreCases.NAME + "; 2=JBD-A; 3=BMS 2; 4=BMS 1") && ok;
    } finally {
        box.restore();
    }
}

// D29: last names a saved BMS or nothing.
(:test)
function storedCurrentKeyIsNullForAKeyNotSaved(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var ok = CycleCases.equal(logger, Stored.currentKey(), null);
        store.choose("JBD-1", "h1");
        store.choose("JBD-2", "h2");
        Storage.setValue("last", "9");
        ok = CycleCases.equal(logger, Stored.currentKey(), null) && ok;
        ok = CycleCases.equal(logger, store.currentKey(), null) && ok;
        Storage.setValue("last", 2);
        ok = CycleCases.equal(logger, Stored.currentKey(), null) && ok;
        Storage.setValue("last", "2");
        return CycleCases.equal(logger, Stored.currentKey(), "2") && ok;
    } finally {
        box.restore();
    }
}

// R24: the glance shows the current BMS only, and nothing while none is current.
(:test)
function storedGlanceSourceShowsTheCurrentBmsOnly(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var ok = CycleCases.equal(logger, Stored.glanceSource(), null);
        var store = new BmsStore();
        store.choose("JBD-1", "h1");
        store.choose(StoreCases.NAME, "h2");
        store.saveCycle("2", CycleCases.cycleAfter(2));
        ok = CycleCases.equal(logger, Stored.glanceSource(), null) && ok;
        // Second in bmses, so the BMS last names is told apart from the first saved.
        Storage.setValue("last", "2");
        ok = CycleCases.equal(logger, StoreCases.listed(store), "1=JBD-1; 2=" + StoreCases.NAME) && ok;
        ok = StoreCases.glanceSource(logger, StoreCases.NAME, 2) && ok;
        Storage.setValue("last", "9");
        return CycleCases.equal(logger, Stored.glanceSource(), null) && ok;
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
            ["1", StoreCases.NAME] as Array<Storage.ValueType>,
            [2, "JBD-2"] as Array<Storage.ValueType>,
            ["3"] as Array<Storage.ValueType>,
            "4",
            ["5", "JBD-5", "extra"] as Array<Storage.ValueType>,
            ["6", null] as Array<Storage.ValueType>,
            ["7", "JBD-7"] as Array<Storage.ValueType>
        ] as Array<Storage.ValueType>);
        return CycleCases.equal(logger, StoreCases.listed(store), "1=" + StoreCases.NAME + "; 7=JBD-7") && ok;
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
        var key = "cycle-1";
        Storage.setValue(key, 42);
        var ok = CycleCases.equal(logger, store.cycle("1").size(), 0);
        var a = CycleCases.a();
        var b = CycleCases.b();
        Storage.setValue(key, [
            a.toArray(),
            [a.time, 4000, CycleCases.NOMINAL, 32] as Array<Storage.ValueType>,
            "corrupt",
            [a.time, 4000, CycleCases.NOMINAL, 32, -500, 2600, 9] as Array<Storage.ValueType>,
            b.toArray()
        ] as Array<Storage.ValueType>);
        var cycle = Stored.cycle("1");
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
        store.saveCycle("1", CycleCases.cycleAfter(2));
        var raw = Storage.getValue("cycle-1");
        if (!(raw instanceof Array) || raw.size() != 2) {
            logger.error("cycle-<key> is <" + raw + ">, expected two snapshots");
            return false;
        }
        // S2's B: 13:00, 3612, 12500, 29%, -2.10 A, 25.95 V, Discharging.
        var b = [CycleCases.at(0, 13, 0), 3612, 12500, 29, -210, 2595, 0] as Array<Number>;
        var ok = CycleCases.equal(logger, "" + raw[1], b.toString());
        var cycle = store.cycle("1");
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
