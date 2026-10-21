# Deferred

- WP1: when every test fails, `make test` prints `error: no tests ran`, because its `passed=0` check runs before the failure check; it still exits non-zero, and the summary line above the message is right. Rewording it touches the gate semantics.
- WP1: in the simulator, one synthetic click on the glance while the simulator was in the background did nothing; one click after bringing it to the front with `osascript` opened the app view. The connect-iq skill names only the Accessibility permission.
- WP3: the simulator never called `onProfileRegister` for the probe, so `BleLink` held its scan there and nothing in the simulator exercises it past `registerProfile`.
- WP3: in one simulator session, the fifth probe launch by `monkeydo` threw `ProfileRegistrationException: Too Many Profiles` from `registerProfile`; the probe caught and logged it. After `pkill -x simulator`, three launches ran without it. The SDK docs give a limit of 3 profiles but don't say whether a registration outlives an app run.
- WP3: a stuck simulator, with a blank window, had the window owner `ConnectIQ` and the title `CIQ Simulator`, so `make screenshot` printed `simulator window not found`. After `pkill -x simulator` and a restart, the owner was `Connect IQ Device Simulator` again.
