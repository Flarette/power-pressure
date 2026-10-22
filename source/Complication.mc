import Toybox.Lang;
// Not imported: its class Complication would hide this module's name.
using Toybox.Complications;

// The SoC that watch faces show (R40, D33): complication 0 of resources/complications. The app publishes it with every
// reading and the background service every 15 min, so everything here is (:background).
(:background)
module Complication {

    // D33's id in resources/complications/complications.xml.
    const ID = 0;

    // The glance's SoC for the current BMS as "80%", or null when nothing is chosen, there's no snapshot, or the
    // estimate has stopped (D33). name is null only when nothing is chosen, as for Glances.glance.
    function value(name as String or Null, cycle as Array<Snapshot>, now as Number) as String or Null {
        if (name == null) {
            return null;
        }
        // R40: from 12 h after the last snapshot, no value rather than the glance's gray one.
        var estimate = Cycle.estimate(cycle, now);
        return estimate == null || estimate.stopped ? null : Format.percent(estimate.soc);
    }

    function publish(value as String or Null) as Void {
        // Data's :value type has no Null, but the docs list null, and a null clears the shown value (R40).
        Complications.updateComplication(ID, {:value => value} as Complications.Data);
    }
}
