import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;

// The background service the app registers every 15 min (R40, D8): it republishes the complication's value from
// Storage, as the glance reads it, with no Bluetooth (R7, D17).
(:background)
class ComplicationService extends System.ServiceDelegate {

    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() as Void {
        var source = Stored.glanceSource();
        var now = Time.now().value();
        Complication.publish(source != null ? Complication.value(source[0], source[1], now)
            : Complication.value(null, [] as Array<Snapshot>, now));
        Background.exit(null);
    }
}
