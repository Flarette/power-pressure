import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// Font weights from S5. The watch has Roboto Regular only (D9), so Painter draws the heavier ones with extra passes.
enum Weight {
    WEIGHT_REGULAR,
    WEIGHT_MEDIUM,
    WEIGHT_SEMIBOLD,
    WEIGHT_BOLD
}

// S5's layout on the 454 x 454 screen: positions in pixels, font sizes as the mockup's CSS sizes. The arithmetic lives
// here, apart from the drawing calls, so tests can check it.
module Layout {

    const CENTER = 227;

    const RING_RADIUS = 205;
    const RING_STROKE = 16;
    // drawArc counts degrees counter-clockwise from 3 o'clock and truncates them to whole ones; S5's start, 135°
    // clockwise from 3 o'clock, is 225 here.
    const RING_START = 225;
    const RING_SWEEP = 270;

    const NAME_BASELINE = 76;
    const NAME_SIZE = 21;
    const TOP_BASELINE = 97;
    const TOP_UNDER_NAME = 110;
    const TOP_SIZE = 24;
    const LIVE_SIZE = 26;
    const DOT_RADIUS = 7;
    // The dot's center: above the top line's baseline, and left of its text.
    const DOT_RISE = 9;
    const DOT_GAP = 14;
    const CONNECTING_BASELINE = 240;
    const CONNECTING_SIZE = 34;
    const SOC_BASELINE = 240;
    const SOC_SIZE = 124;
    const PERCENT_SIZE = 58;
    const WORD_BASELINE = 294;
    const WORD_SIZE = 28;
    // The triangle's left edge is this far left of the word.
    const TRIANGLE_GAP = 22;
    const TRIANGLE_SIZE = 14;
    const ALONE_BASELINE = 318;
    const ALONE_SIZE = 44;
    const LINE2_BASELINE = 342;
    const LINE2_SIZE = 30;
    const FOOT_BASELINE = 392;
    const FOOT_SIZE = 23;
    const ACTION_BASELINE = 420;
    const ACTION_SIZE = 21;
    const PAGE_DOTS_X = 46;
    const PAGE_DOTS_PITCH = 22;
    const PAGE_DOT_CURRENT = 6;
    const PAGE_DOT_OTHER = 4;
    const PAGE_DOT_COLOR = 0x55555B;
    const PAGES = 2;

    // The Details items, each [x, the label's baseline]: Temperatures, Capacity, Cycles, Balancing, Charge, and
    // Discharge. The value sits VALUE_DROP lower.
    const DETAILS = [[227, 150], [227, 214], [160, 278], [294, 278], [160, 342], [294, 342]] as Array<[Number, Number]>;
    const DETAILS_LABEL_SIZE = 19;
    const DETAILS_VALUE_SIZE = 26;
    const VALUE_DROP = 30;
    // The least space between two values side by side.
    const COLUMN_GAP = 16;

    const LIST_TITLE_BASELINE = 92;
    const LIST_TITLE_SIZE = 24;
    const ROWS_SHOWN = 3;
    const ROW_TOP = 120;
    const ROW_PITCH = 90;
    const ROW_LEFT = 62;
    const ROW_WIDTH = 330;
    const ROW_HEIGHT = 80;
    const ROW_RADIUS = 16;
    const ROW_OUTLINE = 2;
    // Baselines below a row's top.
    const ROW_NAME_DROP = 35;
    const ROW_NAME_SIZE = 25;
    const ROW_SIGNAL_DROP = 64;
    const ROW_SIGNAL_SIZE = 20;
    const LIST_EMPTY_BASELINE = 232;
    const LIST_EMPTY_SIZE = 32;
    const LIST_EMPTY2_BASELINE = 268;
    const LIST_EMPTY2_SIZE = 22;
    const LIST_HINT_BASELINE = 410;
    const LIST_HINT_SIZE = 20;

    // token-pressure measured Roboto's line height, which getVectorFont's size sets, at 1.17 times the CSS size.
    function fontSize(css as Number) as Number {
        return Math.round(css * 1.17).toNumber();
    }

    // The pixels a weight's extra passes add, from roughly how much wider Roboto's stems are than Regular's: 1.7% of
    // the size for Medium, 4% for Semibold and Bold, which Roboto draws alike. Semibold and Bold add at least 1 px.
    function extra(css as Number, weight as Weight) as Number {
        if (weight == WEIGHT_REGULAR) {
            return 0;
        }
        if (weight == WEIGHT_MEDIUM) {
            return Math.round(css * 0.017).toNumber();
        }
        var px = Math.round(css * 0.04).toNumber();
        return px < 1 ? 1 : px;
    }

    // The left edge of a run of text width wide, centered on the screen.
    function centered(width as Number) as Number {
        return CENTER - width / 2;
    }

    // The fill's end for a ring filled to fill percent, from RING_START clockwise, in whole degrees from 0 to 359.
    function ringEnd(fill as Number) as Number {
        var end = RING_START - ringSweep(fill);
        return end < 0 ? end + 360 : end;
    }

    // The fill's sweep in whole degrees; 0 draws the track only.
    function ringSweep(fill as Number) as Number {
        var clamped = fill < 0 ? 0 : fill > 100 ? 100 : fill;
        return Math.round(RING_SWEEP * clamped / 100.0).toNumber();
    }

    // The point at radius and degrees, counter-clockwise from 3 o'clock, around the screen's center: a ring cap.
    function pointOn(radius as Number, degrees as Number) as [Number, Number] {
        var radians = Math.toRadians(degrees);
        return [
            Math.round(CENTER + radius * Math.cos(radians)).toNumber(),
            Math.round(CENTER - radius * Math.sin(radians)).toNumber()
        ];
    }

    // [the dot's x, the text's left edge] for a top line textWidth wide: the dot and the text centered together.
    // Without a dot, the dot's x is the center and the text is centered alone.
    function topLine(textWidth as Number, dotted as Boolean) as [Number, Number] {
        if (!dotted) {
            return [CENTER, centered(textWidth)];
        }
        var left = centered(DOT_RADIUS + DOT_GAP + textWidth);
        return [left + DOT_RADIUS, left + DOT_RADIUS + DOT_GAP];
    }

    // [the triangle's left edge, the text's left edge] for a word line textWidth wide, centered as a whole.
    function wordLine(textWidth as Number, triangle as Boolean) as [Number, Number] {
        if (!triangle) {
            var left = centered(textWidth);
            return [left, left];
        }
        var left = centered(TRIANGLE_GAP + textWidth);
        return [left, left + TRIANGLE_GAP];
    }

    // A TRIANGLE_SIZE triangle with its left edge at left, centered on y middle, pointing up or down.
    function triangle(left as Number, middle as Number, up as Boolean) as Array<Point2D> {
        var half = TRIANGLE_SIZE / 2;
        // Half an equilateral triangle's height, which is 0.87 of its side.
        var rise = Math.round(TRIANGLE_SIZE * 0.433).toNumber();
        var base = up ? middle + rise : middle - rise;
        var tip = up ? middle - rise : middle + rise;
        return [[left, base], [left + TRIANGLE_SIZE, base], [left + half, tip]] as Array<Point2D>;
    }

    // The y of page dot index, from the top.
    function pageDotY(index as Number) as Number {
        return CENTER - (PAGES - 1) * PAGE_DOTS_PITCH / 2 + index * PAGE_DOTS_PITCH;
    }

    // The widest text centered on x whose box, from y top to y bottom, stays inside the ring's inner edge.
    function insideRing(x as Number, top as Number, bottom as Number) as Number {
        var dy = (top - CENTER).abs() > (bottom - CENTER).abs() ? top - CENTER : bottom - CENTER;
        var inner = RING_RADIUS - RING_STROKE / 2;
        if (dy.abs() >= inner) {
            return 0;
        }
        var half = Math.sqrt(inner * inner - dy * dy).toNumber() - (x - CENTER).abs();
        return half > 0 ? 2 * half : 0;
    }

    // The widest Details value centered on x, from y top to y bottom: inside the ring, and a value beside another
    // within its half of the screen, less half the gap between them.
    function detailWidth(x as Number, top as Number, bottom as Number) as Number {
        var width = insideRing(x, top, bottom);
        if (x == CENTER) {
            return width;
        }
        var column = 2 * ((x - CENTER).abs() - COLUMN_GAP / 2);
        return column < width ? column : width;
    }

    // The top of shown list row slot.
    function rowTop(slot as Number) as Number {
        return ROW_TOP + slot * ROW_PITCH;
    }

    // The slot of the list row at x, y, or null between and outside rows.
    function slotAt(x as Number, y as Number) as Number or Null {
        if (x < ROW_LEFT || x >= ROW_LEFT + ROW_WIDTH) {
            return null;
        }
        for (var slot = 0; slot < ROWS_SHOWN; slot++) {
            var top = rowTop(slot);
            if (y >= top && y < top + ROW_HEIGHT) {
                return slot;
            }
        }
        return null;
    }

    // The first row shown after scrolling first by delta rows, with count rows: never past the last full screen.
    function scrolled(first as Number, delta as Number, count as Number) as Number {
        var last = count - ROWS_SHOWN;
        var next = first + delta;
        if (next > last) {
            next = last;
        }
        return next < 0 ? 0 : next;
    }
}

// Draws text in Roboto at S5's CSS sizes from a baseline, as the mockup places it. A weight above Regular adds passes
// 1 px apart, as token-pressure's second pass for bold does, so its text is Layout.extra wider.
class Painter {

    private var fonts as Dictionary<Number, FontType> = {} as Dictionary<Number, FontType>;

    function initialize() {
    }

    // Roboto at a CSS size (D9), or a system font where vector fonts are missing.
    function font(css as Number) as FontType {
        var font = fonts.get(css);
        if (font == null) {
            font = Graphics.FONT_SMALL;
            if (Graphics has :getVectorFont) {
                var vector = Graphics.getVectorFont({:face => "RobotoRegular", :size => Layout.fontSize(css)});
                if (vector != null) {
                    font = vector;
                }
            }
            fonts.put(css, font);
        }
        return font;
    }

    function width(dc as Dc, text as String, css as Number, weight as Weight) as Number {
        return dc.getTextWidthInPixels(text, font(css)) + Layout.extra(css, weight);
    }

    // text from its left edge.
    function draw(dc as Dc, left as Number, baseline as Number, text as String, css as Number, weight as Weight,
            color as Number) as Void {
        var font = font(css);
        var top = baseline - Graphics.getFontAscent(font);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        for (var dx = 0; dx <= Layout.extra(css, weight); dx++) {
            dc.drawText(left + dx, top, font, text, Graphics.TEXT_JUSTIFY_LEFT);
        }
    }

    // text centered on x, cut with "..." to at most maxWidth when maxWidth isn't null (D1).
    function center(dc as Dc, x as Number, baseline as Number, text as String, css as Number, weight as Weight,
            color as Number, maxWidth as Number or Null) as Void {
        if (maxWidth != null) {
            text = Format.ellipsize(text, maxWidth, new Measure(dc, self, css, weight).method(:widthOf)
                as Method(text as String) as Number);
        }
        draw(dc, x - width(dc, text, css, weight) / 2, baseline, text, css, weight, color);
    }

    // The y of the middle of a line box at baseline: where a triangle sits beside text.
    function middle(dc as Dc, baseline as Number, css as Number) as Number {
        var font = font(css);
        return baseline - Graphics.getFontAscent(font) + dc.getFontHeight(font) / 2;
    }

    // [the top, the bottom] of a line at baseline: the box that must stay inside the ring.
    function extent(baseline as Number, css as Number) as [Number, Number] {
        var font = font(css);
        return [baseline - Graphics.getFontAscent(font), baseline + Graphics.getFontDescent(font)];
    }
}

// Painter's width as Format.ellipsize measures it.
class Measure {

    private var dc as Dc;
    private var painter as Painter;
    private var css as Number;
    private var weight as Weight;

    function initialize(dc as Dc, painter as Painter, css as Number, weight as Weight) {
        self.dc = dc;
        self.painter = painter;
        self.css = css;
        self.weight = weight;
    }

    function widthOf(text as String) as Number {
        return painter.width(dc, text, css, weight);
    }
}

// The main page and the Details page of the current BMS (R14, R37, R38), with S1's colors and S5's layout. Swipes move
// between them, so one view draws both.
class BatteryView extends WatchUi.View {

    static const DETAILS_LABELS = ["Temperatures", "Capacity", "Cycles", "Balancing", "Charge", "Discharge"]
        as Array<String>;
    static const JOINER = " · ";

    private var session as BmsSession;
    private var store as BmsStore;
    private var clock as Clock;
    private var painter as Painter = new Painter();
    // 0 for the main page, 1 for Details.
    private var page as Number = 0;

    function initialize(session as BmsSession, store as BmsStore, clock as Clock) {
        View.initialize();
        self.session = session;
        self.store = store;
        self.clock = clock;
    }

    function details() as Boolean {
        return page == 1;
    }

    function show(page as Number) as Void {
        if (page != self.page) {
            self.page = page;
            WatchUi.requestUpdate();
        }
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);
        var key = session.key();
        var cycle = key != null ? store.cycle(key) : [] as Array<Snapshot>;
        var now = clock.nowUtc();
        if (page == 0) {
            drawMain(dc, Pages.page(session.status(), session.reading(), session.liveSnapshot(), cycle, now,
                nameOf(key)));
        } else {
            drawDetails(dc, Pages.details(session.status(), session.reading(), session.liveSnapshot(), cycle, now));
        }
        drawPageDots(dc);
    }

    // R14: the name shows only with more than one chosen BMS.
    private function nameOf(key as String or Null) as String or Null {
        var saved = store.list();
        var at = Stored.indexOf(saved, key);
        return saved.size() > 1 && at >= 0 ? saved[at].name : null;
    }

    private function drawMain(dc as Dc, model as ScreenModel) as Void {
        var name = model.name;
        if (!model.connecting) {
            drawRing(dc, model.ringFill, model.ringColor);
        }
        if (name != null) {
            var box = painter.extent(Layout.NAME_BASELINE, Layout.NAME_SIZE);
            painter.center(dc, Layout.CENTER, Layout.NAME_BASELINE, name, Layout.NAME_SIZE, WEIGHT_SEMIBOLD,
                Palette.LABEL, Layout.insideRing(Layout.CENTER, box[0], box[1]));
        }
        drawTop(dc, model.dot, model.top, name != null ? Layout.TOP_UNDER_NAME : Layout.TOP_BASELINE);
        if (model.connecting) {
            drawConnecting(dc);
        } else {
            drawSoc(dc, model);
            drawWord(dc, model);
            var line2 = model.line2;
            if (line2 != null) {
                painter.center(dc, Layout.CENTER, Layout.LINE2_BASELINE, line2, Layout.LINE2_SIZE, WEIGHT_REGULAR,
                    model.line2Color, null);
            }
        }
        var foot = model.foot;
        if (foot != null) {
            painter.center(dc, Layout.CENTER, Layout.FOOT_BASELINE, foot, Layout.FOOT_SIZE,
                model.footBold ? WEIGHT_BOLD : WEIGHT_REGULAR, model.footColor, null);
        }
        // D28: the line under an ALERT foot is bold.
        var action = model.action;
        if (action != null) {
            painter.center(dc, Layout.CENTER, Layout.ACTION_BASELINE, action, Layout.ACTION_SIZE, WEIGHT_BOLD,
                model.actionColor, null);
        }
    }

    private function drawDetails(dc as Dc, model as DetailsModel) as Void {
        if (model.connecting) {
            drawTop(dc, model.dot, null, Layout.TOP_BASELINE);
            drawConnecting(dc);
            return;
        }
        drawRing(dc, model.ringFill, model.ringColor);
        drawTop(dc, model.dot, model.top, Layout.TOP_BASELINE);
        var values = [model.temperatures, model.capacity, model.cycles, model.balancing, model.charge,
            model.discharge] as Array<String or Null>;
        for (var i = 0; i < values.size(); i++) {
            var value = values[i];
            // D41: no temperatures, no line.
            if (value == null) {
                continue;
            }
            var x = Layout.DETAILS[i][0];
            var baseline = Layout.DETAILS[i][1];
            painter.center(dc, x, baseline, DETAILS_LABELS[i], Layout.DETAILS_LABEL_SIZE, WEIGHT_REGULAR,
                Palette.LABEL, null);
            var box = painter.extent(baseline + Layout.VALUE_DROP, Layout.DETAILS_VALUE_SIZE);
            painter.center(dc, x, baseline + Layout.VALUE_DROP, value, Layout.DETAILS_VALUE_SIZE, WEIGHT_MEDIUM,
                model.valueColor, Layout.detailWidth(x, box[0], box[1]));
        }
    }

    // The track, then the fill over it, each with round caps.
    private function drawRing(dc as Dc, fill as Number, color as Number) as Void {
        dc.setPenWidth(Layout.RING_STROKE);
        drawArc(dc, Palette.TRACK, 100);
        // drawArc draws a whole circle when its ends are equal, so an empty fill draws nothing.
        if (Layout.ringSweep(fill) > 0) {
            drawArc(dc, color, fill);
        }
        dc.setPenWidth(1);
    }

    private function drawArc(dc as Dc, color as Number, fill as Number) as Void {
        var ends = [Layout.RING_START, Layout.ringEnd(fill)] as Array<Number>;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(Layout.CENTER, Layout.CENTER, Layout.RING_RADIUS, Graphics.ARC_CLOCKWISE, ends[0], ends[1]);
        for (var i = 0; i < ends.size(); i++) {
            var cap = Layout.pointOn(Layout.RING_RADIUS, ends[i]);
            dc.fillCircle(cap[0], cap[1], Layout.RING_STROKE / 2);
        }
    }

    // R35 and D39: the dot and the top line centered together, or the dot alone at the top line's height.
    private function drawTop(dc as Dc, dot as Number or Null, top as String or Null, baseline as Number) as Void {
        var size = top != null && top.equals("Live") ? Layout.LIVE_SIZE : Layout.TOP_SIZE;
        var width = top != null ? painter.width(dc, top, size, WEIGHT_REGULAR) : 0;
        var at = Layout.topLine(width, dot != null);
        if (dot != null) {
            dc.setColor(dot, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(top != null ? at[0] : Layout.CENTER, baseline - Layout.DOT_RISE, Layout.DOT_RADIUS);
        }
        if (top != null) {
            painter.draw(dc, at[1], baseline, top, size, WEIGHT_REGULAR, Palette.LABEL);
        }
    }

    private function drawConnecting(dc as Dc) as Void {
        painter.center(dc, Layout.CENTER, Layout.CONNECTING_BASELINE, "Connecting...", Layout.CONNECTING_SIZE,
            WEIGHT_MEDIUM, Palette.LABEL, null);
    }

    // The SoC and its smaller "%", centered together.
    private function drawSoc(dc as Dc, model as ScreenModel) as Void {
        var soc = model.soc;
        if (soc == null) {
            return;
        }
        var digits = painter.width(dc, soc, Layout.SOC_SIZE, WEIGHT_SEMIBOLD);
        var left = Layout.centered(digits + painter.width(dc, "%", Layout.PERCENT_SIZE, WEIGHT_SEMIBOLD));
        painter.draw(dc, left, Layout.SOC_BASELINE, soc, Layout.SOC_SIZE, WEIGHT_SEMIBOLD, model.socColor);
        painter.draw(dc, left + digits, Layout.SOC_BASELINE, "%", Layout.PERCENT_SIZE, WEIGHT_SEMIBOLD,
            model.socColor);
    }

    // R27: a word alone, larger; otherwise the triangle, the word, and the watts after a LABEL joiner, centered as a
    // whole.
    private function drawWord(dc as Dc, model as ScreenModel) as Void {
        var word = model.word;
        if (word == null) {
            return;
        }
        if (model.alone) {
            painter.center(dc, Layout.CENTER, Layout.ALONE_BASELINE, word, Layout.ALONE_SIZE, WEIGHT_MEDIUM,
                model.wordColor, null);
            return;
        }
        var size = Layout.WORD_SIZE;
        var rest = model.rest;
        var wordWidth = painter.width(dc, word, size, WEIGHT_MEDIUM);
        var joinerWidth = rest != null ? painter.width(dc, JOINER, size, WEIGHT_MEDIUM) : 0;
        var restWidth = rest != null ? painter.width(dc, rest, size, WEIGHT_MEDIUM) : 0;
        var triangle = model.triangle;
        var at = Layout.wordLine(wordWidth + joinerWidth + restWidth, triangle != TRIANGLE_NONE);
        var baseline = Layout.WORD_BASELINE;
        if (triangle != TRIANGLE_NONE) {
            dc.setColor(model.wordColor, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(Layout.triangle(at[0], painter.middle(dc, baseline, size), triangle == TRIANGLE_UP));
        }
        painter.draw(dc, at[1], baseline, word, size, WEIGHT_MEDIUM, model.wordColor);
        if (rest != null) {
            painter.draw(dc, at[1] + wordWidth, baseline, JOINER, size, WEIGHT_MEDIUM, Palette.LABEL);
            painter.draw(dc, at[1] + wordWidth + joinerWidth, baseline, rest, size, WEIGHT_MEDIUM, model.restColor);
        }
    }

    // Always two, the current one larger and white.
    private function drawPageDots(dc as Dc) as Void {
        for (var i = 0; i < Layout.PAGES; i++) {
            var current = i == page;
            dc.setColor(current ? Graphics.COLOR_WHITE : Layout.PAGE_DOT_COLOR, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(Layout.PAGE_DOTS_X, Layout.pageDotY(i),
                current ? Layout.PAGE_DOT_CURRENT : Layout.PAGE_DOT_OTHER);
        }
    }
}
