import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// The BMS list (R33, D35): each BMS advertising now, strongest first, three rows at a time. Only this view's drawing
// calls listEntries, so a tap's row refers to the order the last draw showed (D43).
class BmsListView extends WatchUi.View {

    private var session as BmsSession;
    private var painter as Painter = new Painter();
    // The first row to show, which swipes move. A tap refers to the first row and the row count the last draw showed
    // until the next draw shows the scroll (D43).
    private var first as Number = 0;
    private var drawnFirst as Number = 0;
    private var drawnCount as Number = 0;

    function initialize(session as BmsSession) {
        View.initialize();
        self.session = session;
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);
        var model = Pages.list(session.listEntries(), session.listWaited());
        var rows = model.rows;
        first = Layout.scrolled(first, 0, rows.size());
        drawnFirst = first;
        drawnCount = rows.size();
        painter.center(dc, Layout.CENTER, Layout.LIST_TITLE_BASELINE, "Choose a BMS", Layout.LIST_TITLE_SIZE,
            WEIGHT_SEMIBOLD, Palette.LABEL, null);
        for (var slot = 0; slot < Layout.ROWS_SHOWN && first + slot < drawnCount; slot++) {
            drawRow(dc, Layout.rowTop(slot), rows[first + slot]);
        }
        var empty = model.empty;
        if (empty != null) {
            painter.center(dc, Layout.CENTER, Layout.LIST_EMPTY_BASELINE, empty, Layout.LIST_EMPTY_SIZE,
                WEIGHT_MEDIUM, model.emptyColor, null);
        }
        var empty2 = model.empty2;
        if (empty2 != null) {
            painter.center(dc, Layout.CENTER, Layout.LIST_EMPTY2_BASELINE, empty2, Layout.LIST_EMPTY2_SIZE,
                WEIGHT_REGULAR, Palette.LABEL, null);
        }
        painter.center(dc, Layout.CENTER, Layout.LIST_HINT_BASELINE, "START scans again", Layout.LIST_HINT_SIZE,
            WEIGHT_REGULAR, Palette.LABEL, null);
    }

    // The row at x, y as the last draw showed it, an index into the last listEntries, or null.
    function rowAt(x as Number, y as Number) as Number or Null {
        var slot = Layout.slotAt(x, y);
        return slot != null && drawnFirst + slot < drawnCount ? drawnFirst + slot : null;
    }

    // Whether row is one of the rows the last draw had, which the session lists until they're dropped.
    function holds(row as Number) as Boolean {
        return row >= 0 && row < drawnCount;
    }

    function scroll(delta as Number) as Void {
        var next = Layout.scrolled(first, delta, drawnCount);
        if (next != first) {
            first = next;
            WatchUi.requestUpdate();
        }
    }

    // The session dropped its rows, by START or by the app leaving the screen: the rows start again from the top, and
    // none can be tapped until the next draw.
    function dropRows() as Void {
        first = 0;
        drawnCount = 0;
        WatchUi.requestUpdate();
    }

    // The current row has a ROW_CURRENT outline: the outline's color, then the row's color inset by its width.
    private function drawRow(dc as Dc, top as Number, row as ListRow) as Void {
        var inset = row.current ? Layout.ROW_OUTLINE : 0;
        if (row.current) {
            dc.setColor(Palette.ROW_CURRENT, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(Layout.ROW_LEFT, top, Layout.ROW_WIDTH, Layout.ROW_HEIGHT, Layout.ROW_RADIUS);
        }
        dc.setColor(Palette.ROW, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(Layout.ROW_LEFT + inset, top + inset, Layout.ROW_WIDTH - 2 * inset,
            Layout.ROW_HEIGHT - 2 * inset, Layout.ROW_RADIUS - inset);
        // The text keeps clear of the rounded corners.
        var textWidth = Layout.ROW_WIDTH - 2 * Layout.ROW_RADIUS;
        painter.center(dc, Layout.CENTER, top + Layout.ROW_NAME_DROP, row.name, Layout.ROW_NAME_SIZE, WEIGHT_MEDIUM,
            Graphics.COLOR_WHITE, textWidth);
        painter.center(dc, Layout.CENTER, top + Layout.ROW_SIGNAL_DROP, row.signal, Layout.ROW_SIGNAL_SIZE,
            WEIGHT_REGULAR, Palette.LABEL, textWidth);
    }
}
