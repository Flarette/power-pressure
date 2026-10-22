# Deferred

- WP1: when every test fails, `make test` prints `error: no tests ran`, because its `passed=0` check runs before the failure check; it still exits non-zero, and the summary line above the message is right. Rewording it touches the gate semantics.
- WP1: in the simulator, one synthetic click on the glance while the simulator was in the background did nothing; one click after bringing it to the front with `osascript` opened the app view. The connect-iq skill names only the Accessibility permission.
- WP3: the simulator never called `onProfileRegister` for the probe, so `BleLink` held its scan there and nothing in the simulator exercises it past `registerProfile`.
- WP3: in one simulator session, the fifth probe launch by `monkeydo` threw `ProfileRegistrationException: Too Many Profiles` from `registerProfile`; the probe caught and logged it. After `pkill -x simulator`, three launches ran without it. The SDK docs give a limit of 3 profiles but don't say whether a registration outlives an app run.
- WP3: the simulator window's owner name varies between launches, `Connect IQ Device Simulator` or `ConnectIQ`, with the title `CIQ Simulator`, whether or not the simulator is stuck. `make screenshot` matched only the first and printed `simulator window not found`; the orchestrator made it accept both.
- WP13: `docs/probe.md` still tells the owner to run `make probe`, which WP13 removed with the rest of the probe (D30).
- WP13: the comment above `indexOfHandle` in `source/BmsStore.mc` still calls probe question 9 open; probe v2 answered it (`equals` matched in all seven launches).
- WP14: `Glances.word` and `Glances.alone` in `source/GlanceModel.mc` have no case for `STATE_EMPTY`, and `Palette.state` colors it blue, so until WP15 and WP17 an Empty estimate reads `Disconnected` in blue on the page and the glance, not alone. WP14 deleted the X2 page and glance tests (`s3P12`, `s4G5`) rather than assert that.
- WP15: `s3P7ShowsALiveDischargeInTheRedZone` in `source-mock/PageModelTest.mc` now expects an orange ring, as R10's new zones put SoC 12 in orange, but its name still says red: WP15 could change only the expected colors in that file.
- WP15: `Format.temperatures` of an empty array returns ` °C`. S6 doesn't say what a BMS with no temperature sensors shows, so `DetailsModel.temperatures` (WP17) decides.
