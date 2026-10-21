import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// The probe's one screen: the clock and the link status on top, then the log, newest at the bottom.
class ProbeView extends WatchUi.View {

    private var probe as Probe;

    function initialize(probe as Probe) {
        View.initialize();
        self.probe = probe;
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);
        var size = dc.getWidth();
        var font = vectorFont(size * 5 / 100, Graphics.FONT_XTINY);
        var height = dc.getFontHeight(font);
        dc.drawText(size / 2, size * 11 / 100, font, probe.clock(), Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(size / 2, size * 11 / 100 + height, font, probe.status(), Graphics.TEXT_JUSTIFY_CENTER);

        // On the 454 px round screen, a 290 px wide log still fits at its bottom edge.
        var left = size * 18 / 100;
        var width = size * 64 / 100;
        var top = size * 11 / 100 + height * 2 + height / 3;
        var y = size * 88 / 100;
        var lines = probe.lines;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        for (var i = lines.size() - 1 - probe.scroll; i >= 0 && y > top; i--) {
            var text = Graphics.fitTextToArea(lines[i], font, width, height * 6, true);
            if (text == null) {
                text = lines[i];
            }
            // Drawn row by row: drawText spaces the rows of a multi-line string wider than getFontHeight.
            var rows = [] as Array<String>;
            for (var at = text.find("\n"); at != null; at = text.find("\n")) {
                rows.add(text.substring(0, at) as String);
                text = text.substring(at + 1, null) as String;
            }
            rows.add(text);
            y -= rows.size() * height;
            if (y < top) {
                break;
            }
            for (var r = 0; r < rows.size(); r++) {
                dc.drawText(left, y + r * height, font, rows[r], Graphics.TEXT_JUSTIFY_LEFT);
            }
        }
    }

    function onHide() as Void {
        probe.heartbeat();
    }

    // Roboto size px tall (D9), or fallback where vector fonts are missing.
    private function vectorFont(size as Number, fallback as FontType) as FontType {
        if (Graphics has :getVectorFont) {
            var font = Graphics.getVectorFont({:face => "RobotoRegular", :size => size});
            if (font != null) {
                return font;
            }
        }
        return fallback;
    }
}

// Logs each input with what it carries. onSelect returns false, so the tap or key under it is logged
// next (question 3). START is KEY_ENTER; BACK ends the run, and holding it connects with the scan on.
class ProbeDelegate extends WatchUi.BehaviorDelegate {

    private var probe as Probe;

    function initialize(probe as Probe) {
        BehaviorDelegate.initialize();
        self.probe = probe;
    }

    function onSelect() as Boolean {
        probe.input("input: select");
        return false;
    }

    function onTap(clickEvent as ClickEvent) as Boolean {
        var at = clickEvent.getCoordinates();
        probe.input("input: tap at " + at[0] + "," + at[1]);
        probe.tap();
        return true;
    }

    function onKey(keyEvent as KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        var names = {WatchUi.KEY_ENTER => "START", WatchUi.KEY_ESC => "BACK", WatchUi.KEY_MENU => "MENU"}
            as Dictionary<Number, String>;
        var name = names[key];
        probe.input("input: key " + key + (name != null ? " " + name : ""));
        if (key == WatchUi.KEY_ENTER) {
            probe.pressStart();
            return true;
        }
        return false;
    }

    // Holding BACK, on the Venu 3.
    function onMenu() as Boolean {
        probe.input("input: menu");
        probe.hold();
        return true;
    }

    function onNextPage() as Boolean {
        probe.input(null);
        probe.scrollBy(-1);
        return true;
    }

    function onPreviousPage() as Boolean {
        probe.input(null);
        probe.scrollBy(1);
        return true;
    }

    function onBack() as Boolean {
        probe.input("input: back");
        probe.exit();
        return false;
    }
}
