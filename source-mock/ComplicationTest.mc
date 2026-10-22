import Toybox.Lang;
import Toybox.Test;

// D33: the complication's value for S4's glance states, for the BMS named JBD-SP16S020-L8S on S2's battery
// (CycleCases). It is the glance's SoC text, except that a stopped estimate publishes none.

(:test)
function s4G1PublishesTheGlanceSoc(logger as Logger) as Boolean {
    return CycleCases.equal(logger,
        Complication.value(ModelCases.NAME, CycleCases.cycleAfter(1), CycleCases.at(0, 9, 22)), "35%");
}

// R25: a projected Full reads 100%.
(:test)
function s4G4PublishesAProjectedFullAs100(logger as Logger) as Boolean {
    return CycleCases.equal(logger,
        Complication.value(ModelCases.NAME, CycleCases.cycleAfter(5), CycleCases.at(1, 20, 0)), "100%");
}

// R34: a projected Empty reads 0%.
(:test)
function s4G5PublishesAProjectedEmptyAs0(logger as Logger) as Boolean {
    return CycleCases.equal(logger,
        Complication.value(ModelCases.NAME, [CycleCases.l()] as Array<Snapshot>, CycleCases.at(0, 23, 0)), "0%");
}

// R40 and D32: exactly 12 h after E the estimate has stopped, so the glance's gray 100% isn't published.
(:test)
function s4G6PublishesNothingOnceTheEstimateStops(logger as Logger) as Boolean {
    return CycleCases.equal(logger,
        Complication.value(ModelCases.NAME, CycleCases.cycleAfter(5), CycleCases.at(2, 0, 0)), null);
}

// Null with nothing chosen, as the glance's empty cycle gives, and even with a cycle.
(:test)
function s4G7PublishesNothingWithNothingChosen(logger as Logger) as Boolean {
    var ok = CycleCases.equal(logger, Complication.value(null, [] as Array<Snapshot>, CycleCases.MON), null);
    return CycleCases.equal(logger, Complication.value(null, CycleCases.cycleAfter(1), CycleCases.at(0, 9, 22)), null)
        && ok;
}

(:test)
function s4G8PublishesNothingForAChosenBmsWithNoSnapshot(logger as Logger) as Boolean {
    return CycleCases.equal(logger, Complication.value(ModelCases.NAME, [] as Array<Snapshot>, CycleCases.MON), null);
}
