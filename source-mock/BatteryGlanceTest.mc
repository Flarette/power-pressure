import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Test;
import Toybox.Time;

// The glance as the system runs it, onShow then onUpdate, recording each call it draws through: text with its left
// edge, baseline, scaled CSS size, weight, and color; bars with their left edge, width, and color; and triangles.
(:test)
class RecordingGlance extends BatteryGlance {
    var calls as Array<String> = [] as Array<String>;
    var texts as Array<String> = [] as Array<String>;

    function initialize() {
        BatteryGlance.initialize();
    }

    protected function drawText(dc as Dc, left as Number, baseline as Number, text as String, css as Number,
            semibold as Boolean, color as Number) as Void {
        texts.add(text);
        calls.add(text + " at " + left + "," + baseline + " size " + css + (semibold ? " semibold" : "") + " "
            + GlanceDrawCases.hex(color));
        BatteryGlance.drawText(dc, left, baseline, text, css, semibold, color);
    }

    protected function fillBar(dc as Dc, left as Number, width as Number, color as Number) as Void {
        calls.add("bar at " + left + " width " + width + " " + GlanceDrawCases.hex(color));
        BatteryGlance.fillBar(dc, left, width, color);
    }

    protected function fillTriangle(dc as Dc, points as Array<Point2D>, color as Number) as Void {
        calls.add("triangle " + (points[2][1] > points[0][1] ? "down" : "up") + " at " + points[0][0] + " "
            + GlanceDrawCases.hex(color));
        BatteryGlance.fillTriangle(dc, points, color);
    }
}

(:test)
module GlanceDrawCases {

    // A Dc the size of the Venu 3's glance.
    function dc() as Dc {
        var bitmap = Graphics.createBufferedBitmap({:width => 303, :height => 164}).get() as BufferedBitmap;
        return bitmap.getDc();
    }

    // Mock scenario index, seeded now as the app seeds it, then shown and drawn.
    function scenario(logger as Logger, index as Number, dc as Dc) as RecordingGlance or Null {
        var box = new Sandbox();
        try {
            var scenario = MockCases.load(logger, index);
            if (scenario == null) {
                return null;
            }
            scenario.seed(new BmsStore(), Time.now().value());
            return shown(dc);
        } finally {
            box.restore();
        }
    }

    function shown(dc as Dc) as RecordingGlance {
        var glance = new RecordingGlance();
        glance.onShow();
        glance.onUpdate(dc);
        return glance;
    }

    function hex(color as Number) as String {
        return "#" + color.format("%06X");
    }

    function joined(lines as Array<String>) as String {
        var text = "";
        for (var i = 0; i < lines.size(); i++) {
            text += (i > 0 ? " | " : "") + lines[i];
        }
        return text;
    }
}

// Positions are worked out by hand from S5 and D47, not taken from the code under test. The Venu 3's glance is 303 px
// wide, so the content keeps left of 303 - 53 = 250, and the mockup's x positions, widths, and CSS sizes shrink by
// 250 / 303: x 8, 28, and 218 to 7, 23, and 180; the 196 px bar to 162; sizes 22, 32, 19, 23, and 21 to 18, 26, 16,
// 19, and 17. Baselines stay. G1's bar fills 35% of 162 px, whole pixels down: 56. GlanceModelTest owns S4's fields.
(:test)
function glanceDrawsG1AtTheShrunkenMockupsPositions(logger as Logger) as Boolean {
    var glance = GlanceDrawCases.scenario(logger, 23, GlanceDrawCases.dc());
    if (glance == null) {
        return false;
    }
    return CycleCases.equal(logger, GlanceDrawCases.joined(glance.calls), GlanceDrawCases.joined([
        "JBD-SP16S020-L8S at 7,34 size 18 semibold #9A9AA0",
        "bar at 7 width 162 #242428",
        "bar at 7 width 56 #34C759",
        "35% at 180,72 size 26 semibold #FFFFFF",
        "-6.0%/h at 180,102 size 16 #9A9AA0",
        "triangle down at 7 #BF9BFF",
        "5 h 47 min left at 23,116 size 19 #FFFFFF",
        "Updated 20 min ago at 7,150 size 17 #9A9AA0"
    ] as Array<String>));
}

// D48
(:test)
function glanceDrawsTheEmptyTextInTheLinesPlace(logger as Logger) as Boolean {
    var dc = GlanceDrawCases.dc();
    var g7 = GlanceDrawCases.scenario(logger, 29, dc);
    var g8 = GlanceDrawCases.scenario(logger, 30, dc);
    if (g7 == null || g8 == null) {
        return false;
    }
    var ok = CycleCases.equal(logger, GlanceDrawCases.joined(g7.calls), "No BMS yet at 7,116 size 19 #9A9AA0");
    return CycleCases.equal(logger, GlanceDrawCases.joined(g8.calls), GlanceDrawCases.joined([
        "JBD-SP16S020-L8S at 7,34 size 18 semibold #9A9AA0",
        "No data yet at 7,116 size 19 #9A9AA0"
    ] as Array<String>)) && ok;
}

// S4's G1 to G8 from mock scenarios 23 to 30.
(:test)
function glanceDrawsEachS4StateFromStorage(logger as Logger) as Boolean {
    var expected = [
        "JBD-SP16S020-L8S | 35% | -6.0%/h | 5 h 47 min left | Updated 20 min ago",
        "JBD-SP16S020-L8S | 21% | -2.0%/h | 10 h 20 min left | Updated 4 h ago",
        "JBD-SP16S020-L8S | 65% | +16.0%/h | Full in 2 h 10 min | Updated 20 min ago",
        "JBD-SP16S020-L8S | 100% | Full | Updated 8 h ago",
        "JBD-SP16S020-L8S | 0% | Empty | Updated 3 h ago",
        "JBD-SP16S020-L8S | 100% | Full | Last seen 12 h ago",
        "No BMS yet",
        "JBD-SP16S020-L8S | No data yet"
    ] as Array<String>;
    var dc = GlanceDrawCases.dc();
    var ok = true;
    for (var i = 0; i < expected.size(); i++) {
        var glance = GlanceDrawCases.scenario(logger, 23 + i, dc);
        ok = glance != null && CycleCases.equal(logger, GlanceDrawCases.joined(glance.texts), expected[i]) && ok;
    }
    return ok;
}

// D50: a 5 Ah battery at 50% charging at 5 A gains 100.0% an hour, and "+100.0%/h" is wider than the 70 px from the
// rate's x to the inset's edge, so the glance drops the decimal.
(:test)
function glanceFitsAThreeDigitRate(logger as Logger) as Boolean {
    var box = new Sandbox();
    try {
        var store = new BmsStore();
        var key = store.choose("JBD-5AH", "h5");
        var now = Time.now().value();
        store.saveCycle(key, [new Snapshot(now, 250, 500, 50, 500, 2600, STATE_CHARGING)] as Array<Snapshot>);
        store.setCurrent(key);
        var glance = GlanceDrawCases.shown(GlanceDrawCases.dc());
        return CycleCases.equal(logger, glance.calls[4], "+100%/h at 180,102 size 16 #9A9AA0");
    } finally {
        box.restore();
    }
}

// S4: a bar of 0 draws the track only (G5); a sliver keeps the 12 px rounded ends.
(:test)
function glanceBarFillsItsShareOfTheTrack(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "empty", GlanceLayout.barFill(162, 0), 0);
    ok = LayoutCases.equal(logger, "below 0", GlanceLayout.barFill(162, -5), 0) && ok;
    ok = LayoutCases.equal(logger, "a sliver", GlanceLayout.barFill(162, 1), 12) && ok;
    ok = LayoutCases.equal(logger, "35%", GlanceLayout.barFill(162, 35), 56) && ok;
    ok = LayoutCases.equal(logger, "full", GlanceLayout.barFill(162, 100), 162) && ok;
    return LayoutCases.equal(logger, "above 100%", GlanceLayout.barFill(162, 150), 162) && ok;
}

// 13 px wide and 12 px tall, centered on the middle.
(:test)
function glanceTrianglePointsDownOrUp(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "down", GlanceLayout.triangle(7, 100, false), [[7, 94], [20, 94], [13, 106]]);
    return LayoutCases.equal(logger, "up", GlanceLayout.triangle(7, 100, true), [[7, 106], [20, 106], [13, 94]]) && ok;
}

// token-pressure's measured line height, 1.17 times the CSS size; D45's semibold passes, 4% of the size and at least 1.
(:test)
function glanceFontsTakeRobotosLineHeightAndSemiboldPasses(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "SoC line height", GlanceLayout.fontSize(26), 30);
    ok = LayoutCases.equal(logger, "title line height", GlanceLayout.fontSize(18), 21) && ok;
    ok = LayoutCases.equal(logger, "SoC semibold", GlanceLayout.semibold(26), 1) && ok;
    ok = LayoutCases.equal(logger, "small semibold keeps 1 px", GlanceLayout.semibold(10), 1) && ok;
    return LayoutCases.equal(logger, "large semibold", GlanceLayout.semibold(50), 2) && ok;
}

// Ten pixels a character, so a text's width is plain to count.
(:test)
class CharacterMeasure {
    function initialize() {
    }

    function widthOf(text as String) as Number {
        return text.length() * 10;
    }
}

// D50 in 70 px, the space the Venu 3 leaves the rate.
(:test)
function glanceRateDropsItsDecimalThenCuts(logger as Logger) as Boolean {
    var measure = new CharacterMeasure().method(:widthOf) as Method(text as String) as Number;
    var ok = CycleCases.equal(logger, GlanceLayout.fitRate("-6.0%/h", 70, measure), "-6.0%/h");
    ok = CycleCases.equal(logger, GlanceLayout.fitRate("+100.0%/h", 70, measure), "+100%/h") && ok;
    ok = CycleCases.equal(logger, GlanceLayout.fitRate("-100.0%/h", 70, measure), "-100%/h") && ok;
    // D50 drops the decimal rather than rounding again.
    ok = CycleCases.equal(logger, GlanceLayout.fitRate("+100.6%/h", 70, measure), "+100%/h") && ok;
    ok = CycleCases.equal(logger, GlanceLayout.fitRate("-100.6%/h", 70, measure), "-100%/h") && ok;
    return CycleCases.equal(logger, GlanceLayout.fitRate("+1000.0%/h", 70, measure), "+100...") && ok;
}

// With no triangle, the line starts where the triangle would: S4's G4 at mock scenario 26.
(:test)
function glanceStartsALineWithNoTriangleAtTheTrianglesX(logger as Logger) as Boolean {
    var glance = GlanceDrawCases.scenario(logger, 26, GlanceDrawCases.dc());
    if (glance == null) {
        return false;
    }
    return CycleCases.equal(logger, GlanceDrawCases.joined(glance.calls), GlanceDrawCases.joined([
        "JBD-SP16S020-L8S at 7,34 size 18 semibold #9A9AA0",
        "bar at 7 width 162 #242428",
        "bar at 7 width 162 #2C6A45",
        "100% at 180,72 size 26 semibold #A4A4AA",
        "Full at 7,116 size 19 #3B7D99",
        "Updated 8 h ago at 7,150 size 17 #9A9AA0"
    ] as Array<String>));
}
