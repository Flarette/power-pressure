// The session's connection status, which the pages show as the dot (R35, D39). App only: the glance never uses BLE
// (R5).
enum Status {
    STATUS_TRYING,  // orange: searching, connecting, or 2 replies in a row missed (D8)
    STATUS_LIVE,    // green: readings arrive
    STATUS_LOST,    // red: 10 s of trying (D8)
    STATUS_STUCK    // red, with R32's bottom lines
}
