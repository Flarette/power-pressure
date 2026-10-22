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
    // Null for another command, a status other than 0, or a payload shorter than 23 bytes plus 2 per temperature.
    function decodeBasic(frame as ByteArray) as Reading or Null {
        if (!isFrame(frame) || frame[1] != BASIC || frame[2] != 0 || frame[3] < MIN_BASIC_PAYLOAD) {
            return null;
        }
        // Big-endian payload offsets from frame[4]: 0 voltage, 2 current, 4 remaining, 6 nominal,
        // 8 cycles, 10 production date, 12 balancing for cells 1 to 16, 14 for cells 17 to 32, 16 protection,
        // 18 software version, 19 SoC, 20 outputs, 21 cell count, 22 sensor count N, 23 N temperatures.
        // Bytes after the temperatures are ignored.
        var sensors = frame[26];
        if (frame[3] < MIN_BASIC_PAYLOAD + 2 * sensors) {
            return null;
        }
        // The BMS sends 0.1 K; the Reading holds 0.1 °C.
        var temperatures = [] as Array<Number>;
        for (var i = 0; i < sensors; i++) {
            temperatures.add(uint16(frame, 27 + 2 * i) - 2731);
        }
        var current = uint16(frame, 6);
        if (current >= 0x8000) {
            current -= 0x10000;
        }
        var outputs = frame[24];
        // Cell 32 is the sign bit.
        var balancing = uint16(frame, 16) | (uint16(frame, 18) << 16);
        return new Reading(uint16(frame, 4), current, uint16(frame, 8), uint16(frame, 10), frame[23],
            uint16(frame, 20) & 0x1FFF, (outputs & 0x01) != 0, (outputs & 0x02) != 0, uint16(frame, 12), balancing,
            frame[25], temperatures);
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
    var cycles as Number;
    var balancing as Number;   // bit 0 is cell 1, cells 1 to 32
    var cells as Number;       // cell count
    var temperatures as Array<Number>;  // 0.1 °C, in sensor order

    function initialize(voltage as Number, current as Number, remaining as Number, nominal as Number, soc as Number,
            protection as Number, chargeOn as Boolean, dischargeOn as Boolean, cycles as Number, balancing as Number,
            cells as Number, temperatures as Array<Number>) {
        self.voltage = voltage;
        self.current = current;
        self.remaining = remaining;
        self.nominal = nominal;
        self.soc = soc;
        self.protection = protection;
        self.chargeOn = chargeOn;
        self.dischargeOn = dischargeOn;
        self.cycles = cycles;
        self.balancing = balancing;
        self.cells = cells;
        self.temperatures = temperatures;
    }
}
