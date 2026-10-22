import Toybox.Lang;

// The screen colors as 0xRRGGBB (S1). The glance colors its bar and lines too, so this is (:glance).
(:glance)
module Palette {

    // The top line, the name, the joiner, the voltage and current line, the Details labels, the list's title, signal,
    // and hint, Connecting..., and the glance age and rate.
    const LABEL = 0x9A9AA0;
    // Bold, for Tap to reconnect and Press START to scan.
    const ACTION = 0xD8D8DC;
    // Bold, for a protection label (R16) and Bluetooth not responding (R32).
    const ALERT = 0xFF453A;
    // The ring and bar tracks.
    const TRACK = 0x242428;
    const LIVE_DOT = 0x34C759;
    // The connection dot (R35): while readings arrive, while trying, and after 10 s of trying (D8).
    const DOT_LIVE = 0x34C759;
    const DOT_TRYING = 0xFF9F0A;
    const DOT_LOST = 0xFF453A;
    // A list row, and the current row's outline.
    const ROW = 0x1C1C20;
    const ROW_CURRENT = 0x34C759;

    // S1's rows: the full and live color, the muted one, and the gray one.
    const GREEN = [0x34C759, 0x2C6A45, 0x4A4A50] as Array<Number>;
    const ORANGE = [0xFF9F0A, 0x8A5A1C, 0x4A4A50] as Array<Number>;
    const RED = [0xFF453A, 0x8C302B, 0x4A4A50] as Array<Number>;
    const BLUE = [0x40C8FF, 0x3B7D99, 0x6E6E74] as Array<Number>;
    const VIOLET = [0xBF9BFF, 0x7D6CA3, 0x6E6E74] as Array<Number>;
    const BLUE_GRAY = [0x9AA7B4, 0x66707A, 0x6E6E74] as Array<Number>;
    const WHITE = [0xFFFFFF, 0xA4A4AA, 0x6E6E74] as Array<Number>;

    // R10, by displayed SoC; R23: the ring shows the zone, not the direction.
    function zone(soc as Number, tier as Tier) as Number {
        var row = soc > 30 ? GREEN : soc >= 10 ? ORANGE : RED;
        return row[column(tier)];
    }

    // R11: the state word and its triangle; Empty takes the Discharging row.
    function state(state as State, tier as Tier) as Number {
        var row = state == STATE_DISCHARGING || state == STATE_EMPTY ? VIOLET
            : state == STATE_DISCONNECTED ? BLUE_GRAY : BLUE;
        return row[column(tier)];
    }

    // The SoC, the watts, line 2, the Details values, and the other numbers (R11).
    function number(tier as Tier) as Number {
        return WHITE[column(tier)];
    }

    // Public only because Monkey C modules can't hold private functions.
    // A row's index for tier: live shows the full color.
    function column(tier as Tier) as Number {
        if (tier == TIER_MUTED) {
            return 1;
        }
        return tier == TIER_GRAY ? 2 : 0;
    }
}
