# Deferred

- WP1: when every test fails, `make test` prints `error: no tests ran`, because its `passed=0` check runs before the failure check; it still exits non-zero, and the summary line above the message is right. Rewording it touches the gate semantics.
- WP1: in the simulator, one synthetic click on the glance while the simulator was in the background did nothing; one click after bringing it to the front with `osascript` opened the app view. The connect-iq skill names only the Accessibility permission.
