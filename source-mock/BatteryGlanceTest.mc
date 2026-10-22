import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Test;
import Toybox.Time;

// Expected positions are worked out by hand from S5 and D47, not taken from the code under test. The Venu 3's glance
// is 303 px wide, so the content keeps left of 303 - 53 = 250, and the mockup's 303 px shrink by 250 / 303.
(:test)
function glanceLayoutShrinksTheMockupIntoTheLeft82Percent(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "right edge", GlanceLayout.right(303), 250);
    ok = LayoutCases.equal(logger, "title, bar, and age x", GlanceLayout.scaled(8, 303), 7) && ok;
    ok = LayoutCases.equal(logger, "SoC and rate x", GlanceLayout.scaled(218, 303), 180) && ok;
    ok = LayoutCases.equal(logger, "line x after a triangle", GlanceLayout.scaled(28, 303), 23) && ok;
    return LayoutCases.equal(logger, "bar width", GlanceLayout.scaled(196, 303), 162) && ok;
}

// D47: title 18, SoC 26, rate 16, line 19, and age 17 px, each a line height 1.17 times that.
(:test)
function glanceLayoutShrinksTheFontSizes(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "title", GlanceLayout.scaled(22, 303), 18);
    ok = LayoutCases.equal(logger, "SoC", GlanceLayout.scaled(32, 303), 26) && ok;
    ok = LayoutCases.equal(logger, "rate", GlanceLayout.scaled(19, 303), 16) && ok;
    ok = LayoutCases.equal(logger, "line", GlanceLayout.scaled(23, 303), 19) && ok;
    ok = LayoutCases.equal(logger, "age", GlanceLayout.scaled(21, 303), 17) && ok;
    ok = LayoutCases.equal(logger, "SoC line height", GlanceLayout.fontSize(26), 30) && ok;
    ok = LayoutCases.equal(logger, "SoC semibold", GlanceLayout.semibold(26), 1) && ok;
    return LayoutCases.equal(logger, "large semibold", GlanceLayout.semibold(50), 2) && ok;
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

// S4's G1 to G8, seeded now from mock scenarios 23 to 30 as the app seeds them, and drawn by the glance from Storage on
// a glance-sized bitmap: a draw that throws would crash the glance on the watch. Each row's line or empty text shows
// which state the draw covered.
(:test)
function glanceDrawsEachS4State(logger as Logger) as Boolean {
    var expected = ["5 h 47 min left", "10 h 20 min left", "Full in 2 h 10 min", "Full", "Empty", "Full",
        "No BMS yet", "No data yet"] as Array<String>;
    var bitmap = Graphics.createBufferedBitmap({:width => 303, :height => 164}).get() as BufferedBitmap;
    var ok = true;
    for (var i = 0; i < expected.size(); i++) {
        var box = new Sandbox();
        try {
            var scenario = MockCases.load(logger, 23 + i);
            if (scenario == null) {
                ok = false;
                continue;
            }
            var now = Time.now().value();
            scenario.seed(new BmsStore(), now);
            var source = Stored.glanceSource();
            var model = source == null ? Glances.glance(null, [] as Array<Snapshot>, now)
                : Glances.glance(source[0], source[1], now);
            var text = model.empty != null ? model.empty : model.line;
            ok = CycleCases.equal(logger, text, expected[i]) && ok;
            var glance = new BatteryGlance();
            glance.onShow();
            glance.onUpdate(bitmap.getDc());
        } finally {
            box.restore();
        }
    }
    return ok;
}
