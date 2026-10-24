import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Test;

// Expected positions are worked out by hand from S5.
(:test)
module LayoutCases {

    function equal(logger as Logger, label as String, actual as Object or Null, expected as Object or Null)
            as Boolean {
        var shown = actual == null ? "null" : actual.toString();
        var ok = expected == null ? actual == null : expected.toString().equals(shown);
        if (!ok) {
            logger.error(label + ": expected <" + expected + "> got <" + actual + ">");
        }
        return ok;
    }
}

// token-pressure's measured line height: 1.17 times the CSS size, rounded.
(:test)
function layoutFontSizeIsTheLineHeightOfTheCssSize(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "SoC", Layout.fontSize(124), 145);
    ok = LayoutCases.equal(logger, "name", Layout.fontSize(21), 25) && ok;
    return LayoutCases.equal(logger, "top line", Layout.fontSize(24), 28) && ok;
}

(:test)
function layoutWeightsAddPassesByStemWidth(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "regular", Layout.extra(124, WEIGHT_REGULAR), 0);
    ok = LayoutCases.equal(logger, "SoC semibold", Layout.extra(124, WEIGHT_SEMIBOLD), 5) && ok;
    ok = LayoutCases.equal(logger, "% semibold", Layout.extra(58, WEIGHT_SEMIBOLD), 2) && ok;
    ok = LayoutCases.equal(logger, "name semibold", Layout.extra(21, WEIGHT_SEMIBOLD), 1) && ok;
    ok = LayoutCases.equal(logger, "action bold", Layout.extra(21, WEIGHT_BOLD), 1) && ok;
    ok = LayoutCases.equal(logger, "tiny bold keeps 1 px", Layout.extra(10, WEIGHT_BOLD), 1) && ok;
    ok = LayoutCases.equal(logger, "word line medium", Layout.extra(28, WEIGHT_MEDIUM), 0) && ok;
    return LayoutCases.equal(logger, "word alone medium", Layout.extra(44, WEIGHT_MEDIUM), 1) && ok;
}

// S5: 270° from 135° clockwise from 3 o'clock, which drawArc counts as 225 down to -45, that is 315.
(:test)
function layoutRingRunsClockwiseFromTheBottomLeft(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "0% sweep", Layout.ringSweep(0), 0);
    ok = LayoutCases.equal(logger, "0% end", Layout.ringEnd(0), 225) && ok;
    ok = LayoutCases.equal(logger, "1% sweep", Layout.ringSweep(1), 3) && ok;
    ok = LayoutCases.equal(logger, "37% end", Layout.ringEnd(37), 125) && ok;
    ok = LayoutCases.equal(logger, "50% end at 12 o'clock", Layout.ringEnd(50), 90) && ok;
    ok = LayoutCases.equal(logger, "100% sweep", Layout.ringSweep(100), 270) && ok;
    ok = LayoutCases.equal(logger, "100% end", Layout.ringEnd(100), 315) && ok;
    ok = LayoutCases.equal(logger, "above 100%", Layout.ringSweep(150), 270) && ok;
    return LayoutCases.equal(logger, "below 0%", Layout.ringSweep(-5), 0) && ok;
}

// 205 × cos 45° is 144.96.
(:test)
function layoutRingCapsSitOnTheRing(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "start", Layout.pointOn(205, 225), [82, 372]);
    ok = LayoutCases.equal(logger, "full end", Layout.pointOn(205, 315), [372, 372]) && ok;
    return LayoutCases.equal(logger, "half end", Layout.pointOn(205, 90), [227, 22]) && ok;
}

// A dot of radius 7, 14 px left of a 40 px text: the group runs 61 px, from 197 to 258.
(:test)
function layoutTopLineCentersTheDotAndTheTextTogether(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "dotted", Layout.topLine(40, true), [204, 218]);
    return LayoutCases.equal(logger, "no dot", Layout.topLine(40, false), [227, 207]) && ok;
}

// The triangle starts 22 px left of a 200 px word line: the group runs 222 px, from 116.
(:test)
function layoutWordLineCentersTheTriangleAndTheText(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "triangle", Layout.wordLine(200, true), [116, 138]);
    return LayoutCases.equal(logger, "no triangle", Layout.wordLine(200, false), [127, 127]) && ok;
}

// 14 px wide and 12 px tall, centered on the middle.
(:test)
function layoutTrianglePointsDownOrUp(logger as Logger) as Boolean {
    var down = Layout.triangle(100, 284, false);
    var ok = LayoutCases.equal(logger, "down", down, [[100, 278], [114, 278], [107, 290]]);
    var up = Layout.triangle(100, 284, true);
    return LayoutCases.equal(logger, "up", up, [[100, 290], [114, 290], [107, 278]]) && ok;
}

// Two dots 22 px apart, centered on y 227.
(:test)
function layoutPageDotsCenterOnTheMiddle(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "main", Layout.pageDotY(0), 216);
    return LayoutCases.equal(logger, "Details", Layout.pageDotY(1), 238) && ok;
}

// The ring's inner edge has radius 197. A box from y 56 reaches 171 px above the center: √(197² − 171²) is 97.8. The
// right Details column, at x 294, down to y 314: √(197² − 87²) is 176.7, less its 67 px off the center.
(:test)
function layoutTextWidthStaysInsideTheRing(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "the name's line", Layout.insideRing(227, 56, 81), 194);
    ok = LayoutCases.equal(logger, "a right column", Layout.insideRing(294, 284, 314), 218) && ok;
    ok = LayoutCases.equal(logger, "a left column", Layout.insideRing(160, 284, 314), 218) && ok;
    ok = LayoutCases.equal(logger, "past the ring", Layout.insideRing(227, 0, 10), 0) && ok;
    return LayoutCases.equal(logger, "beside the ring", Layout.insideRing(430, 200, 220), 0) && ok;
}

// The Details columns' centers are 67 px either side of the screen's; with the 16 px gap, a value in one is at most
// 2 × (67 − 8) = 118 px wide. Near the ring's bottom the ring is narrower: at x 294 down to y 395, √(197² − 168²) is
// 102.9, less 67 is 35. A value on the center line has only the ring: √(197² − 71²) is 183.8.
(:test)
function layoutDetailsValuesStayInTheirColumnAndInsideTheRing(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "a right column", Layout.detailWidth(294, 284, 314), 118);
    ok = LayoutCases.equal(logger, "a left column", Layout.detailWidth(160, 284, 314), 118) && ok;
    ok = LayoutCases.equal(logger, "near the ring's bottom", Layout.detailWidth(294, 360, 395), 70) && ok;
    return LayoutCases.equal(logger, "the center line", Layout.detailWidth(227, 156, 186), 366) && ok;
}

// Rows of 330 × 80 from x 62 and y 120, 90 px apart, with 10 px gaps.
(:test)
function layoutListRowsAreHitWithinTheirRectangles(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "first top", Layout.slotAt(227, 120), 0);
    ok = LayoutCases.equal(logger, "first bottom", Layout.slotAt(227, 199), 0) && ok;
    ok = LayoutCases.equal(logger, "gap", Layout.slotAt(227, 205), null) && ok;
    ok = LayoutCases.equal(logger, "second", Layout.slotAt(227, 210), 1) && ok;
    ok = LayoutCases.equal(logger, "third bottom", Layout.slotAt(227, 379), 2) && ok;
    ok = LayoutCases.equal(logger, "below", Layout.slotAt(227, 380), null) && ok;
    ok = LayoutCases.equal(logger, "above", Layout.slotAt(227, 119), null) && ok;
    ok = LayoutCases.equal(logger, "left edge", Layout.slotAt(62, 150), 0) && ok;
    ok = LayoutCases.equal(logger, "left of it", Layout.slotAt(61, 150), null) && ok;
    ok = LayoutCases.equal(logger, "right edge", Layout.slotAt(391, 150), 0) && ok;
    ok = LayoutCases.equal(logger, "right of it", Layout.slotAt(392, 150), null) && ok;
    return LayoutCases.equal(logger, "third top", Layout.rowTop(2), 300) && ok;
}

// D35
(:test)
function layoutListScrollsNoFurtherThanTheLastThreeRows(logger as Logger) as Boolean {
    var ok = LayoutCases.equal(logger, "three rows", Layout.scrolled(0, 1, 3), 0);
    ok = LayoutCases.equal(logger, "five rows", Layout.scrolled(0, 1, 5), 1) && ok;
    ok = LayoutCases.equal(logger, "at the end", Layout.scrolled(2, 1, 5), 2) && ok;
    ok = LayoutCases.equal(logger, "back", Layout.scrolled(1, -1, 5), 0) && ok;
    ok = LayoutCases.equal(logger, "at the top", Layout.scrolled(0, -1, 5), 0) && ok;
    return LayoutCases.equal(logger, "rows went", Layout.scrolled(4, 0, 2), 0) && ok;
}

(:test)
function painterFindsRobotoOnVenu3(logger as Logger) as Boolean {
    return LayoutCases.equal(logger, "vector font", new Painter().font(24) instanceof Graphics.VectorFont, true);
}

// token-pressure's measured line height, 1.17 times the CSS size, is 28 px at 24 and 33 px at 28, and the font's ascent
// on venu3 is 22 and 26 px. The middle is half the line height below the top.
(:test)
function painterBoxesALineAroundItsBaseline(logger as Logger) as Boolean {
    var painter = new Painter();
    var dc = ViewCases.dc();
    var ok = LayoutCases.equal(logger, "top line box", painter.extent(97, 24), [75, 103]);
    ok = LayoutCases.equal(logger, "top line middle", painter.middle(dc, 97, 24), 89) && ok;
    ok = LayoutCases.equal(logger, "word line box", painter.extent(294, 28), [268, 301]) && ok;
    return LayoutCases.equal(logger, "word line middle", painter.middle(dc, 294, 28), 284) && ok;
}
