import Toybox.Lang;
import Toybox.Test;

// Frames written out by hand, with checksums computed outside the code under test.
(:test)
module JbdFrames {
    // The protocol document's basic-information reply.
    const DOCUMENT = [
        0xDD, 0x03, 0x00, 0x1B, 0x17, 0x00, 0x00, 0x00, 0x02, 0xD0, 0x03, 0xE8,
        0x00, 0x00, 0x20, 0x78, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x10, 0x48,
        0x03, 0x0F, 0x02, 0x0B, 0x76, 0x0B, 0x82, 0xFB, 0xFF, 0x77
    ]b;
    // DOCUMENT with current 0xFD0E, protection 0xE001, and outputs 0x02.
    const SIGNED = [
        0xDD, 0x03, 0x00, 0x1B, 0x17, 0x00, 0xFD, 0x0E, 0x02, 0xD0, 0x03, 0xE8,
        0x00, 0x00, 0x20, 0x78, 0x00, 0x00, 0x00, 0x00, 0xE0, 0x01, 0x10, 0x48,
        0x02, 0x0F, 0x02, 0x0B, 0x76, 0x0B, 0x82, 0xFA, 0x14, 0x77
    ]b;
    // DOCUMENT with status 0x80 and a checksum that matches it.
    const STATUS_ERROR = [
        0xDD, 0x03, 0x80, 0x1B, 0x17, 0x00, 0x00, 0x00, 0x02, 0xD0, 0x03, 0xE8,
        0x00, 0x00, 0x20, 0x78, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x10, 0x48,
        0x03, 0x0F, 0x02, 0x0B, 0x76, 0x0B, 0x82, 0xFB, 0x7F, 0x77
    ]b;
    // DOCUMENT with 6 payload bytes after the temperatures.
    const EXTRA = [
        0xDD, 0x03, 0x00, 0x21, 0x17, 0x00, 0x00, 0x00, 0x02, 0xD0, 0x03, 0xE8,
        0x00, 0x00, 0x20, 0x78, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x10, 0x48,
        0x03, 0x0F, 0x02, 0x0B, 0x76, 0x0B, 0x82, 0x01, 0x02, 0x03, 0x04, 0x05,
        0x06, 0xFB, 0xE4, 0x77
    ]b;
    // DOCUMENT's first 22 payload bytes.
    const SHORT = [
        0xDD, 0x03, 0x00, 0x16, 0x17, 0x00, 0x00, 0x00, 0x02, 0xD0, 0x03, 0xE8,
        0x00, 0x00, 0x20, 0x78, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x10, 0x48,
        0x03, 0x0F, 0xFD, 0x14, 0x77
    ]b;
    // DOCUMENT padded with 30 zero payload bytes to 64 bytes, the longest frame FrameBuffer keeps.
    const LONGEST = [
        0xDD, 0x03, 0x00, 0x39, 0x17, 0x00, 0x00, 0x00, 0x02, 0xD0, 0x03, 0xE8,
        0x00, 0x00, 0x20, 0x78, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x10, 0x48,
        0x03, 0x0F, 0x02, 0x0B, 0x76, 0x0B, 0x82, 0x00, 0x00, 0x00, 0x00, 0x00,
        0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
        0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
        0x00, 0xFB, 0xE1, 0x77
    ]b;
    // DOCUMENT with the first temperature's high byte at 0xDD, so a chunk from byte 27 starts with DD
    // and has a nonzero byte where a status would be.
    const DD_INSIDE = [
        0xDD, 0x03, 0x00, 0x1B, 0x17, 0x00, 0x00, 0x00, 0x02, 0xD0, 0x03, 0xE8,
        0x00, 0x00, 0x20, 0x78, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x10, 0x48,
        0x03, 0x0F, 0x02, 0xDD, 0x76, 0x0B, 0x82, 0xFB, 0x2D, 0x77
    ]b;

    function equal(logger as Logger, actual as Object or Null, expected as Object or Null) as Boolean {
        var ok = expected == null ? actual == null : expected.equals(actual);
        if (!ok) {
            logger.error("expected <" + expected + "> got <" + actual + ">");
        }
        return ok;
    }

    function sameBytes(logger as Logger, actual as ByteArray or Null, expected as ByteArray) as Boolean {
        if (actual == null || actual.size() != expected.size()) {
            logger.error("expected " + expected.size() + " bytes got <" + actual + ">");
            return false;
        }
        for (var i = 0; i < expected.size(); i++) {
            if (actual[i] != expected[i]) {
                logger.error("byte " + i + ": expected " + expected[i] + " got " + actual[i]);
                return false;
            }
        }
        return true;
    }

    function changed(frame as ByteArray, index as Number, value as Number) as ByteArray {
        var bytes = frame.slice(0, null);
        bytes[index] = value;
        return bytes;
    }

    // Complete frames that only the checksum check, or only the end-byte check, rejects.
    function corrupted() as Dictionary<String, ByteArray> {
        return {
            "checksum" => changed(DOCUMENT, 32, 0xFE),
            "end byte 00" => changed(DOCUMENT, 33, 0x00)
        } as Dictionary<String, ByteArray>;
    }

    // Feeds frame in chunks of size bytes: no add returns a frame until the last, which returns frame.
    function completesOnLastChunk(logger as Logger, buffer as FrameBuffer, frame as ByteArray,
            size as Number) as Boolean {
        var ok = true;
        for (var start = 0; start < frame.size(); start += size) {
            var stop = start + size < frame.size() ? start + size : frame.size();
            var done = buffer.add(frame.slice(start, stop));
            if (stop < frame.size()) {
                if (done != null) {
                    logger.error("completed early, at byte " + stop);
                    ok = false;
                }
            } else {
                ok = sameBytes(logger, done, frame) && ok;
            }
        }
        return ok;
    }

    function isDocumentReading(logger as Logger, reading as Reading or Null) as Boolean {
        if (reading == null) {
            logger.error("frame rejected");
            return false;
        }
        var ok = equal(logger, reading.voltage, 5888);
        ok = equal(logger, reading.current, 0) && ok;
        ok = equal(logger, reading.remaining, 720) && ok;
        ok = equal(logger, reading.nominal, 1000) && ok;
        ok = equal(logger, reading.soc, 72) && ok;
        ok = equal(logger, reading.protection, 0) && ok;
        ok = equal(logger, reading.chargeOn, true) && ok;
        return equal(logger, reading.dischargeOn, true) && ok;
    }
}

(:test)
function requestBasicIsTheReadCommand(logger as Logger) as Boolean {
    var request = Jbd.REQUEST_BASIC;
    if (!JbdFrames.sameBytes(logger, request, [0xDD, 0xA5, 0x03, 0x00, 0xFF, 0xFD, 0x77]b)) {
        return false;
    }
    return JbdFrames.equal(logger, Jbd.checksum(request, 2, 4), (request[4] << 8) | request[5]);
}

(:test)
function decodeBasicReadsTheDocumentFrame(logger as Logger) as Boolean {
    return JbdFrames.isDocumentReading(logger, Jbd.decodeBasic(JbdFrames.DOCUMENT));
}

(:test)
function decodeBasicSignsTheCurrent(logger as Logger) as Boolean {
    var reading = Jbd.decodeBasic(JbdFrames.SIGNED);
    if (reading == null) {
        logger.error("frame rejected");
        return false;
    }
    return JbdFrames.equal(logger, reading.current, -754);
}

(:test)
function decodeBasicMasksProtectionAndSplitsOutputs(logger as Logger) as Boolean {
    var reading = Jbd.decodeBasic(JbdFrames.SIGNED);
    if (reading == null) {
        logger.error("frame rejected");
        return false;
    }
    var ok = JbdFrames.equal(logger, reading.protection, 0x0001);
    ok = JbdFrames.equal(logger, reading.chargeOn, false) && ok;
    return JbdFrames.equal(logger, reading.dischargeOn, true) && ok;
}

(:test)
function decodeBasicIgnoresBytesAfterTheTemperatures(logger as Logger) as Boolean {
    return JbdFrames.isDocumentReading(logger, Jbd.decodeBasic(JbdFrames.EXTRA));
}

(:test)
function decodeBasicRejectsBrokenFrames(logger as Logger) as Boolean {
    var cases = JbdFrames.corrupted();
    cases.put("status 0x80", JbdFrames.STATUS_ERROR);
    cases.put("no end byte", JbdFrames.DOCUMENT.slice(0, 33));
    cases.put("22-byte payload", JbdFrames.SHORT);
    var names = cases.keys();
    var ok = true;
    for (var i = 0; i < names.size(); i++) {
        if (Jbd.decodeBasic(cases[names[i]] as ByteArray) != null) {
            logger.error(names[i] + ": decoded");
            ok = false;
        }
    }
    return ok;
}

(:test)
function frameBufferCompletesTwentyByteChunksOnce(logger as Logger) as Boolean {
    return JbdFrames.completesOnLastChunk(logger, new FrameBuffer(), JbdFrames.DOCUMENT, 20);
}

(:test)
function frameBufferCompletesOneByteChunksOnce(logger as Logger) as Boolean {
    return JbdFrames.completesOnLastChunk(logger, new FrameBuffer(), JbdFrames.DOCUMENT, 1);
}

(:test)
function frameBufferRestartsOnAFrameStart(logger as Logger) as Boolean {
    var buffer = new FrameBuffer();
    var ok = JbdFrames.equal(logger, buffer.add(JbdFrames.DOCUMENT.slice(0, 20)), null);
    return JbdFrames.sameBytes(logger, buffer.add(JbdFrames.DOCUMENT), JbdFrames.DOCUMENT) && ok;
}

(:test)
function frameBufferKeepsAChunkThatOnlyStartsWithDd(logger as Logger) as Boolean {
    var buffer = new FrameBuffer();
    var ok = JbdFrames.equal(logger, buffer.add(JbdFrames.DD_INSIDE.slice(0, 27)), null);
    return JbdFrames.sameBytes(logger, buffer.add(JbdFrames.DD_INSIDE.slice(27, null)), JbdFrames.DD_INSIDE) && ok;
}

(:test)
function frameBufferDropsFramesOver64Bytes(logger as Logger) as Boolean {
    var ok = JbdFrames.sameBytes(logger, new FrameBuffer().add(JbdFrames.LONGEST), JbdFrames.LONGEST);
    var buffer = new FrameBuffer();
    // Length 0x3A makes 65 bytes. One-byte chunks never restart the buffer, so only the drop lets them complete.
    ok = JbdFrames.equal(logger, buffer.add([0xDD, 0x03, 0x00, 0x3A]b), null) && ok;
    return JbdFrames.completesOnLastChunk(logger, buffer, JbdFrames.DOCUMENT, 1) && ok;
}

(:test)
function frameBufferResetDropsAPartialFrame(logger as Logger) as Boolean {
    var buffer = new FrameBuffer();
    buffer.add(JbdFrames.DOCUMENT.slice(0, 20));
    buffer.reset();
    return JbdFrames.completesOnLastChunk(logger, buffer, JbdFrames.DOCUMENT, 1);
}

(:test)
function frameBufferRejectsCorruptFrames(logger as Logger) as Boolean {
    var cases = JbdFrames.corrupted();
    var names = cases.keys();
    var buffer = new FrameBuffer();
    var ok = true;
    for (var i = 0; i < names.size(); i++) {
        if (buffer.add(cases[names[i]] as ByteArray) != null) {
            logger.error(names[i] + ": completed");
            ok = false;
        }
        // One-byte chunks never restart the buffer, so they complete only if the rejected frame was cleared.
        if (!JbdFrames.completesOnLastChunk(logger, buffer, JbdFrames.DOCUMENT, 1)) {
            logger.error(names[i] + ": the next frame did not complete");
            ok = false;
        }
    }
    return ok;
}

(:test)
function addressFromReversesTheManufacturerData(logger as Logger) as Boolean {
    var ok = JbdFrames.equal(logger, Jbd.addressFrom(0xBBCC, [0xAA, 0x37, 0xC1, 0xA4]b), "A4:C1:37:AA:BB:CC");
    ok = JbdFrames.equal(logger, Jbd.addressFrom(0xBBCC, [0xAA, 0x37, 0xC1]b), null) && ok;
    return JbdFrames.equal(logger, Jbd.addressFrom(0xBBCC, [0xAA, 0x37, 0xC1, 0xA4, 0x00]b), null) && ok;
}
