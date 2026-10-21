import Toybox.Lang;
import Toybox.Math;

// The screen text for numbers and times (S6, D11). The glance formats its lines too, so this is (:glance).
// Inputs are the BMS's integer units and UTC seconds (D2); English only, in code (D5).
(:glance)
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

    // "21:42" or "9:42 PM", the seconds dropped. tzOffset is System.getClockTime().timeZoneOffset.
    function clock(utc as Number, tzOffset as Number, is24h as Boolean) as String {
        var second = (utc + tzOffset) % 86400;
        if (second < 0) {
            second += 86400;
        }
        var hour = second / 3600;
        var minute = (second % 3600 / 60).format("%02d");
        if (is24h) {
            return hour.format("%02d") + ":" + minute;
        }
        return (hour % 12 == 0 ? 12 : hour % 12) + ":" + minute + (hour < 12 ? " AM" : " PM");
    }

    function watts(watts as Number) as String {
        return watts + " W";
    }

    // Volts and amps from 10 mV and 10 mA, two decimals each; the amps carry no sign.
    function voltsAmps(voltage as Number, current as Number) as String {
        return hundredths(voltage) + " V · " + hundredths(current.abs()) + " A";
    }

    // One decimal and a sign; the magnitude is rounded, so the sign is the input's.
    function rate(percentPerHour as Float) as String {
        var tenths = Math.round(percentPerHour.abs() * 10).toNumber();
        return (percentPerHour < 0 ? "-" : "+") + tenths / 10 + "." + tenths % 10 + "%/h";
    }

    // D1: text that fits in width as it is, or the longest start of it that fits with "..." after it, or "..."
    // alone.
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

    // The helpers below are public only because Monkey C modules can't hold private functions.

    // S6: rounded to the nearest minute once; the larger units are whole parts of that, so from 24 h on the
    // minutes are dropped rather than rounded into the hours.
    function duration(seconds as Number) as String {
        var minutes = (seconds + 30) / 60;
        if (minutes < 60) {
            return minutes + " min";
        }
        if (minutes < 24 * 60) {
            return withPart(minutes / 60 + " h", minutes % 60, " min");
        }
        return withPart(minutes / (24 * 60) + " d", minutes % (24 * 60) / 60, " h");
    }

    // text, then part and its unit unless part is 0.
    function withPart(text as String, part as Number, unit as String) as String {
        return part == 0 ? text : text + " " + part + unit;
    }

    // A value of 0 or more in hundredths, with two decimals.
    function hundredths(value as Number) as String {
        return value / 100 + "." + (value % 100).format("%02d");
    }
}
