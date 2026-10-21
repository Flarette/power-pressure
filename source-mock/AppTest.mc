import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

(:test)
function appHandsOutOneGlance(logger as Logger) as Boolean {
    var glance = (Application.getApp() as PowerPressureApp).getGlanceView();
    if (glance == null) {
        logger.error("getGlanceView returned null");
        return false;
    }
    if (glance.size() != 1) {
        logger.error("getGlanceView returned " + glance.size() + " elements, expected 1");
        return false;
    }
    return true;
}
