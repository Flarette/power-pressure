import Toybox.Lang;

// The JBD BMS's UART protocol over BLE. A reply frame is DD, the command, a status byte, the payload
// length, the payload, a 16-bit checksum over the status, length, and payload, and 77.
module Jbd {

    // Read basic information: the only command the app sends (R26).
    const REQUEST_BASIC = [0xDD, 0xA5, 0x03, 0x00, 0xFF, 0xFD, 0x77]b;

    const START = 0xDD;
    const END = 0x77;
    const BASIC = 0x03;
    // Header and trailer bytes around the payload.
    const OVERHEAD = 7;
    // The payload through the sensor count; the temperatures follow it.
    const MIN_BASIC_PAYLOAD = 23;

    // (0x10000 - sum of bytes[from, to)) & 0xFFFF
    function checksum(bytes as ByteArray, from as Number, to as Number) as Number {
        var sum = 0;
        for (var i = from; i < to; i++) {
            sum += bytes[i];
        }
        return (0x10000 - sum) & 0xFFFF;
    }

    // True when frame starts with DD, holds its whole payload, ends in 77, and its checksum matches.
    // Bytes after the 77 are not read.
    function isFrame(frame as ByteArray) as Boolean {
        if (frame.size() < OVERHEAD || frame[0] != START) {
            return false;
        }
        var length = frame[3];
        if (frame.size() < OVERHEAD + length || frame[length + 6] != END) {
            return false;
        }
        return checksum(frame, 2, length + 4) == uint16(frame, length + 4);
    }

    // A complete 0x03 frame: DD 03 status length payload checksumHi checksumLo 77.
    // Null for another command, a status other than 0, or a payload shorter than 23 bytes.
    function decodeBasic(frame as ByteArray) as Reading or Null {
        if (!isFrame(frame) || frame[1] != BASIC || frame[2] != 0 || frame[3] < MIN_BASIC_PAYLOAD) {
            return null;
        }
        // Big-endian payload offsets from frame[4]: 0 voltage, 2 current, 4 remaining, 6 nominal,
        // 8 cycles, 10 production date, 16 protection, 18 software version, 19 SoC, 20 outputs,
        // 21 cell count, 22 sensor count N, 23 N temperatures.
        var current = uint16(frame, 6);
        if (current >= 0x8000) {
            current -= 0x10000;
        }
        var outputs = frame[24];
        return new Reading(uint16(frame, 4), current, uint16(frame, 8), uint16(frame, 10), frame[23],
            uint16(frame, 20) & 0x1FFF, (outputs & 0x01) != 0, (outputs & 0x02) != 0);
    }

    // "A4:C1:37:AA:BB:CC" from company ID 0xBBCC and data [0xAA, 0x37, 0xC1, 0xA4]b: the advertisement
    // carries the address with its bytes reversed (R12).
    function addressFrom(companyId as Number, data as ByteArray) as String or Null {
        if (data.size() != 4) {
            return null;
        }
        var bytes = [data[3], data[2], data[1], data[0], (companyId >> 8) & 0xFF, companyId & 0xFF] as Array<Number>;
        var address = bytes[0].format("%02X");
        for (var i = 1; i < bytes.size(); i++) {
            address += ":" + bytes[i].format("%02X");
        }
        return address;
    }

    function uint16(bytes as ByteArray, at as Number) as Number {
        return (bytes[at] << 8) | bytes[at + 1];
    }
}

// Joins notification chunks into one frame.
class FrameBuffer {

    // Frames whose length byte claims more are dropped, so a bad length can't hold the buffer.
    static const MAX_FRAME = 64;

    // Holds the bytes of at most one frame; never aliases a caller's chunk.
    private var bytes as ByteArray;

    function initialize() {
        bytes = []b;
    }

    // A complete, checked frame, or null while incomplete or invalid.
    function add(chunk as ByteArray) as ByteArray or Null {
        // DD with a zero status byte starts a reply, so whatever came before was a broken frame.
        if (chunk.size() >= 3 && chunk[0] == Jbd.START && chunk[2] == 0) {
            reset();
        }
        bytes.addAll(chunk);
        if (bytes.size() < 4) {
            return null;
        }
        var size = Jbd.OVERHEAD + bytes[3];
        if (size > MAX_FRAME) {
            reset();
            return null;
        }
        if (bytes.size() < size) {
            return null;
        }
        var frame = bytes.slice(0, size);
        reset();
        return Jbd.isFrame(frame) ? frame : null;
    }

    function reset() as Void {
        bytes = []b;
    }
}

// One basic-information reply, in the BMS's integer units (D2).
class Reading {
    var voltage as Number;     // 10 mV
    var current as Number;     // 10 mA, positive while charging
    var remaining as Number;   // 10 mAh
    var nominal as Number;     // 10 mAh
    var soc as Number;         // %, as the BMS reports it
    var protection as Number;  // bits 0 to 12 of the protection field
    var chargeOn as Boolean;
    var dischargeOn as Boolean;

    function initialize(voltage as Number, current as Number, remaining as Number, nominal as Number, soc as Number,
            protection as Number, chargeOn as Boolean, dischargeOn as Boolean) {
        self.voltage = voltage;
        self.current = current;
        self.remaining = remaining;
        self.nominal = nominal;
        self.soc = soc;
        self.protection = protection;
        self.chargeOn = chargeOn;
        self.dischargeOn = dischargeOn;
    }
}
