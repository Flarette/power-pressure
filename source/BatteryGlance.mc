import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;
import Toybox.WatchUi;

// S5's glance layout: positions in pixels on the mockup's 303 x 164 glance, font sizes as the mockup's CSS sizes. Like
// token-pressure's glance, the content keeps clear of the glance's right 17.5%, which the round screen cuts off where
// the simulator draws the glance, at the top. So the mockup's x positions, widths, and font sizes shrink into the rest,
// and its baselines, the bar's height, and the triangle stay (D47). The arithmetic lives here, apart from the drawing
// calls, so tests can check it.
(:glance)
module GlanceLayout {

    // The mockup's glance width.
    const WIDTH = 303;
    const RIGHT_INSET = 0.175;

    const TITLE_X = 8;
    const TITLE_BASELINE = 34;
    const TITLE_SIZE = 22;
    const BAR_X = 8;
    const BAR_Y = 58;
    const BAR_WIDTH = 196;
    const BAR_HEIGHT = 12;
    const BAR_RADIUS = 6;
    const SOC_X = 218;
    const SOC_BASELINE = 72;
    const SOC_SIZE = 32;
    const RATE_X = 218;
    const RATE_BASELINE = 102;
    const RATE_SIZE = 19;
    // The line starts at LINE_X after a triangle, which starts at TRIANGLE_X, or at TRIANGLE_X without one.
    const TRIANGLE_X = 8;
    const TRIANGLE_SIZE = 13;
    const LINE_X = 28;
    const LINE_BASELINE = 116;
    const LINE_SIZE = 23;
    const AGE_X = 8;
    const AGE_BASELINE = 150;
    const AGE_SIZE = 21;

    // The x the content keeps left of, on a glance width wide.
    function right(width as Number) as Number {
        return width - Math.round(width * RIGHT_INSET).toNumber();
    }

    // A mockup x, width, or font size on a glance width wide: the mockup's width maps onto the glance's left of right.
    function scaled(mockup as Number, width as Number) as Number {
        return Math.round(mockup * right(width) / WIDTH.toFloat()).toNumber();
    }

    // token-pressure measured Roboto's line height, which getVectorFont's size sets, at 1.17 times the CSS size.
    function fontSize(css as Number) as Number {
        return Math.round(css * 1.17).toNumber();
    }

    // D45: semibold draws extra passes 1 px apart, 4% of the size and at least 1 px.
    function semibold(css as Number) as Number {
        var px = Math.round(css * 0.04).toNumber();
        return px < 1 ? 1 : px;
    }

    // The bar's fill for fill percent of a bar width wide: none at 0, and otherwise at least the bar's height, so the
    // rounded ends keep their shape.
    function barFill(width as Number, fill as Number) as Number {
        if (fill <= 0) {
            return 0;
        }
        var filled = width * (fill > 100 ? 100 : fill) / 100;
        return filled < BAR_HEIGHT ? BAR_HEIGHT : filled;
    }

    // D50: the rate as Format.rate gives it if it fits in space, else without its decimal, as "+100%/h", else cut with
    // "...".
    function fitRate(rate as String, space as Number, measure as Method(text as String) as Number) as String {
        var dot = rate.find(".");
        if (dot != null && measure.invoke(rate) > space) {
            rate = rate.substring(0, dot) + rate.substring(dot + 2, rate.length());
        }
        return Format.ellipsize(rate, space, measure);
    }

    // A TRIANGLE_SIZE triangle with its left edge at left, centered on y middle, pointing up or down.
    function triangle(left as Number, middle as Number, up as Boolean) as Array<Point2D> {
        // Half an equilateral triangle's height, which is 0.87 of its side.
        var rise = Math.round(TRIANGLE_SIZE * 0.433).toNumber();
        var base = up ? middle + rise : middle - rise;
        var tip = up ? middle - rise : middle + rise;
        return [[left, base], [left + TRIANGLE_SIZE, base], [left + TRIANGLE_SIZE / 2, tip]] as Array<Point2D>;
    }
}

// The current BMS's glance (R24, S4): the GlanceModel of what Storage holds, drawn with S1's colors and S5's layout.
// It never uses Bluetooth (R5) and reads Storage only through Stored (D17).
(:glance)
class BatteryGlance extends WatchUi.GlanceView {

    // The current BMS's name and cycle, as onShow read them; null when none is chosen.
    private var source as [String, Array<Snapshot>] or Null = null;
    // Roboto by scaled CSS size.
    private var fonts as Dictionary<Number, FontType> = {} as Dictionary<Number, FontType>;

    function initialize() {
        GlanceView.initialize();
    }

    // The app and the glance never run together, so Storage can't change while the glance shows.
    function onShow() as Void {
        source = Stored.glanceSource();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setAntiAlias(true);
        var source = self.source;
        var now = Time.now().value();
        draw(dc, source != null ? Glances.glance(source[0], source[1], now)
            : Glances.glance(null, [] as Array<Snapshot>, now));
    }

    private function draw(dc as Dc, model as GlanceModel) as Void {
        var width = dc.getWidth();
        var title = model.title;
        if (title != null) {
            var left = GlanceLayout.scaled(GlanceLayout.TITLE_X, width);
            var size = GlanceLayout.scaled(GlanceLayout.TITLE_SIZE, width);
            // D1: a name too long for the line ends in "...".
            title = Format.ellipsize(title, GlanceLayout.right(width) - left,
                new GlanceMeasure(dc, font(size), GlanceLayout.semibold(size)).method(:widthOf)
                as Method(text as String) as Number);
            drawText(dc, left, GlanceLayout.TITLE_BASELINE, title, size, true, Palette.LABEL);
        }
        // D48: the empty line takes the line's place, under the title or alone.
        var empty = model.empty;
        if (empty != null) {
            drawText(dc, GlanceLayout.scaled(GlanceLayout.BAR_X, width), GlanceLayout.LINE_BASELINE, empty,
                GlanceLayout.scaled(GlanceLayout.LINE_SIZE, width), false, Palette.LABEL);
            return;
        }
        drawBar(dc, width, model.barFill, model.barColor);
        var soc = model.soc;
        if (soc != null) {
            drawText(dc, GlanceLayout.scaled(GlanceLayout.SOC_X, width), GlanceLayout.SOC_BASELINE, soc,
                GlanceLayout.scaled(GlanceLayout.SOC_SIZE, width), true, model.socColor);
        }
        var rate = model.rate;
        if (rate != null) {
            var left = GlanceLayout.scaled(GlanceLayout.RATE_X, width);
            var size = GlanceLayout.scaled(GlanceLayout.RATE_SIZE, width);
            rate = GlanceLayout.fitRate(rate, GlanceLayout.right(width) - left,
                new GlanceMeasure(dc, font(size), 0).method(:widthOf) as Method(text as String) as Number);
            drawText(dc, left, GlanceLayout.RATE_BASELINE, rate, size, false, Palette.LABEL);
        }
        var line = model.line;
        if (line != null) {
            var left = GlanceLayout.scaled(GlanceLayout.TRIANGLE_X, width);
            var size = GlanceLayout.scaled(GlanceLayout.LINE_SIZE, width);
            if (model.triangle != TRIANGLE_NONE) {
                var font = font(size);
                var middle = GlanceLayout.LINE_BASELINE - Graphics.getFontAscent(font) + dc.getFontHeight(font) / 2;
                fillTriangle(dc, GlanceLayout.triangle(left, middle, model.triangle == TRIANGLE_UP),
                    model.triangleColor);
                left = GlanceLayout.scaled(GlanceLayout.LINE_X, width);
            }
            drawText(dc, left, GlanceLayout.LINE_BASELINE, line, size, false, model.lineColor);
        }
        var age = model.age;
        if (age != null) {
            drawText(dc, GlanceLayout.scaled(GlanceLayout.AGE_X, width), GlanceLayout.AGE_BASELINE, age,
                GlanceLayout.scaled(GlanceLayout.AGE_SIZE, width), false, Palette.LABEL);
        }
    }

    // The track, then the fill over it; a fill of 0 draws the track only.
    private function drawBar(dc as Dc, width as Number, fill as Number, color as Number) as Void {
        var left = GlanceLayout.scaled(GlanceLayout.BAR_X, width);
        var barWidth = GlanceLayout.scaled(GlanceLayout.BAR_WIDTH, width);
        fillBar(dc, left, barWidth, Palette.TRACK);
        var filled = GlanceLayout.barFill(barWidth, fill);
        if (filled > 0) {
            fillBar(dc, left, filled, color);
        }
    }

    // The glance draws through drawText, fillBar, and fillTriangle alone, so a test can override them to record what
    // it drew.

    // A rounded bar width wide from left, at the bar's height.
    protected function fillBar(dc as Dc, left as Number, width as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(left, GlanceLayout.BAR_Y, width, GlanceLayout.BAR_HEIGHT, GlanceLayout.BAR_RADIUS);
    }

    protected function fillTriangle(dc as Dc, points as Array<Point2D>, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(points);
    }

    // text from its left edge and baseline, as the mockup places it, at a scaled CSS size; semibold adds its passes
    // (D45).
    protected function drawText(dc as Dc, left as Number, baseline as Number, text as String, css as Number,
            semibold as Boolean, color as Number) as Void {
        var font = font(css);
        var top = baseline - Graphics.getFontAscent(font);
        var passes = semibold ? GlanceLayout.semibold(css) : 0;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        for (var dx = 0; dx <= passes; dx++) {
            dc.drawText(left + dx, top, font, text, Graphics.TEXT_JUSTIFY_LEFT);
        }
    }

    // Roboto at a CSS size (D9), or the glance font where vector fonts are missing.
    private function font(css as Number) as FontType {
        var font = fonts.get(css);
        if (font == null) {
            font = Graphics.FONT_GLANCE;
            if (Graphics has :getVectorFont) {
                var vector = Graphics.getVectorFont({:face => "RobotoRegular", :size => GlanceLayout.fontSize(css)});
                if (vector != null) {
                    font = vector;
                }
            }
            fonts.put(css, font);
        }
        return font;
    }
}

// A line's width as the glance draws it, for Format.ellipsize (D1).
(:glance)
class GlanceMeasure {

    private var dc as Dc;
    private var font as FontType;
    private var passes as Number;

    function initialize(dc as Dc, font as FontType, passes as Number) {
        self.dc = dc;
        self.font = font;
        self.passes = passes;
    }

    function widthOf(text as String) as Number {
        return dc.getTextWidthInPixels(text, font) + passes;
    }
}
