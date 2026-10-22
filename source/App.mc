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
    (:typecheck(disableGlanceCheck), :app)
    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new PlaceholderView()];
    }

    (:glance)
    function getGlanceView() as [GlanceView] or [GlanceView, GlanceViewDelegate] or Null {
        return [new PlaceholderGlance()];
    }
}
