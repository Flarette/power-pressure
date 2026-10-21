import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// The glance constructs this class too, so initialize creates nothing; the session and the link
// exist only from getInitialView on (D17).
class PowerPressureApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    // Strict type checking (-l 3) rejects app-only views in an app that has a glance unless this check is off.
    // The probe build drops this :app view for the :probe one below (D19).
    (:typecheck(disableGlanceCheck), :app)
    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new PlaceholderView()];
    }

    // The probe's screen (D10), which measures the watch's BLE and input facts.
    (:typecheck(disableGlanceCheck), :probe)
    function getInitialView() as [Views] or [Views, InputDelegates] {
        var probe = new Probe();
        return [new ProbeView(probe), new ProbeDelegate(probe)];
    }

    (:glance)
    function getGlanceView() as [GlanceView] or [GlanceView, GlanceViewDelegate] or Null {
        return [new PlaceholderGlance()];
    }
}
