// The session's connection status, which the pages show as the dot (R35, D39).
enum Status {
    STATUS_TRYING,  // D8
    STATUS_LIVE,
    STATUS_LOST,    // D8
    STATUS_STUCK    // R32
}
