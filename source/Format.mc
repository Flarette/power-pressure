import Toybox.Lang;
import Toybox.Math;

// The screen text for numbers and times (S6, D11, D26, D27). The glance formats its lines too, and the complication's
// background service its SoC, so this is (:glance, :background).
// Inputs are the BMS's integer units and UTC seconds (D2); English only, in code (D5).
(:glance, :background)
module Format {

    function timeLeft(seconds as Number) as String {
        return duration(seconds) + " left";
    }

    function fullIn(seconds as Number) as String {
        return "Full in " + duration(seconds);
    }

    // D11: rounded down.
    function age(seconds as Number) as String {
        if (seconds < 60) {
            return "just now";
        }
        if (seconds < 3600) {
            return seconds / 60 + " min ago";
        }
        if (seconds < 86400) {
            return seconds / 3600 + " h ago";
        }
        return seconds / 86400 + " d ago";
    }

    function watts(watts as Number) as String {
        return watts + " W";
    }

    // Volts and amps from 10 mV and 10 mA, two decimals each; the amps carry no sign.
    function voltsAmps(voltage as Number, current as Number) as String {
        return hundredths(voltage) + " V · " + hundredths(current.abs()) + " A";
    }

    // D27: one decimal, half away from zero, as the magnitude is rounded; the input's sign unless it reads 0.0.
    function rate(percentPerHour as Float) as String {
        var tenths = Math.round(percentPerHour.abs() * 10).toNumber();
        var sign = tenths == 0 ? "" : percentPerHour < 0 ? "-" : "+";
        return sign + tenths / 10 + "." + tenths % 10 + "%/h";
    }

    // D1 and D27: text that fits in width as it is, or the longest start of it that fits with "..." after it, or
    // "..." alone, even when the dots are wider than width.
    function ellipsize(text as String, width as Number, measure as Method(text as String) as Number) as String {
        if (measure.invoke(text) <= width) {
            return text;
        }
        for (var n = text.length() - 1; n > 0; n--) {
            var cut = text.substring(0, n) + "...";
            if (measure.invoke(cut) <= width) {
                return cut;
            }
        }
        return "...";
    }

    // Tenths of a degree (D34), one decimal each, in sensor order.
    function temperatures(tenths as Array<Number>) as String {
        var text = "";
        for (var i = 0; i < tenths.size(); i++) {
            text += (i == 0 ? "" : " · ") + tenth(tenths[i]);
        }
        return text + " °C";
    }

    // From 10 mAh, each to the nearest 0.1 Ah.
    function capacity(remaining as Number, nominal as Number) as String {
        return tenth(nearest(remaining, 10)) + " / " + tenth(nearest(nominal, 10)) + " Ah";
    }

    // D34: bit 0 is cell 1, cells 1 to 32. S6: a bit from the cell count on doesn't count.
    function balancing(bits as Number, cells as Number) as String {
        var text = "";
        for (var i = 0; i < cells && i < 32; i++) {
            if ((bits & (1 << i)) != 0) {
                text += (text.length() == 0 ? "Cells " : ", ") + (i + 1);
            }
        }
        return text.length() == 0 ? "Off" : text;
    }

    function onOff(on as Boolean) as String {
        return on ? "On" : "Off";
    }

    function signal(rssi as Number) as String {
        return rssi + " dBm";
    }

    // The SoC as given: the 99 that reads 100 (R25) is the caller's.
    function percent(soc as Number) as String {
        return soc + "%";
    }

    // The helpers below are public only because Monkey C modules can't hold private functions.

    // D26: under 24 h, to the nearest minute and at least 1 min; from 24 h, to the nearest hour. Whether the time
    // reaches 24 h is decided after the minute rounding, so 23 h 59 min 30 s reads 1 d.
    function duration(seconds as Number) as String {
        var minutes = nearest(seconds, 60);
        if (minutes < 1) {
            minutes = 1;
        }
        if (minutes < 60) {
            return minutes + " min";
        }
        if (minutes < 24 * 60) {
            return withPart(minutes / 60 + " h", minutes % 60, " min");
        }
        var hours = nearest(seconds, 3600);
        return withPart(hours / 24 + " d", hours % 24, " h");
    }

    // A quotient and remainder, as seconds + unit / 2 can overflow (D27).
    function nearest(seconds as Number, unit as Number) as Number {
        return seconds / unit + (seconds % unit * 2 >= unit ? 1 : 0);
    }

    function withPart(text as String, part as Number, unit as String) as String {
        return part == 0 ? text : text + " " + part + unit;
    }

    // A value of 0 or more in hundredths, with two decimals.
    function hundredths(value as Number) as String {
        return value / 100 + "." + (value % 100).format("%02d");
    }

    // A value in tenths, with one decimal. The sign is taken apart, as -5 / 10 is 0 and -5 % 10 is -5.
    function tenth(value as Number) as String {
        var magnitude = value.abs();
        return (value < 0 ? "-" : "") + magnitude / 10 + "." + magnitude % 10;
    }
}
