import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Stand-ins that show the app name until the page and the glance views replace them.

// Roboto `size` tall (D9), or `fallback` where vector fonts are missing.
(:glance)
function placeholderFont(size as Number, fallback as FontType) as FontType {
    if (Graphics has :getVectorFont) {
        var font = Graphics.getVectorFont({:face => "RobotoRegular", :size => size});
        if (font != null) {
            return font;
        }
    }
    return fallback;
}

class PlaceholderView extends WatchUi.View {

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);
        var font = placeholderFont(dc.getHeight() * 8 / 100, Graphics.FONT_MEDIUM);
        dc.drawText(dc.getWidth() / 2, dc.getHeight() / 2, font, WatchUi.loadResource(Rez.Strings.AppName) as String,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

(:glance)
class PlaceholderGlance extends WatchUi.GlanceView {

    function initialize() {
        GlanceView.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setAntiAlias(true);
        var font = placeholderFont(dc.getHeight() * 16 / 100, Graphics.FONT_GLANCE);
        dc.drawText(0, dc.getHeight() / 2, font, WatchUi.loadResource(Rez.Strings.AppName) as String,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
