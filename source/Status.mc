// The session's link status, which the page shows (S3). App only: the glance never uses BLE (R5).
enum Status {
    STATUS_SCANNING,    // a scan for new BMSes (D8)
    STATUS_NONE_FOUND,  // the scan ended with nothing found
    STATUS_CONNECTING,
    STATUS_LIVE,        // readings arrive
    STATUS_NOT_FOUND,   // the page's BMS didn't connect
    STATUS_LOST         // a live connection dropped
}
