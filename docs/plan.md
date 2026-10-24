# Power Pressure v1 implementation plan

This plan turns [design.md](design.md) into work packages (WPs). Each WP is
one agent, one commit, and one review round. WP1 to WP7 are done. The probe
results and the redesign of 22 October 2026 add WP13 to WP18, which rework
the built code before the session; the order is in
[Work packages](#work-packages). The orchestrator owns
this file, the design doc, and the screens; agents don't edit them.

An agent's prompt holds this plan's Protocol, Conventions register,
Environment, Building blocks, the Spec tables its entry cites, and its WP
entry, pasted exactly. Everything an agent needs is in that slice; agents
don't read `docs/`.

## Protocol

- **One WP per agent.** A fresh agent gets one WP. Where its entry and the
  register disagree, it stops and asks.
- **Branch `v1`, or a lane.** The agent works in the repository on the
  branch named in [Environment](#environment), or, for a lane WP, in the
  worktree and on the lane branch its prompt names. Its first actions are
  `git status --short`, which must be clean, and noting the branch and
  `HEAD`.
- **This WP only.** Findings outside the WP become one line each in
  `docs/DEFERRED.md`. The agent edits no other doc and reports back.
- **A scope boundary is a design fork.** If the WP can't be done without
  touching a file, API, behavior, or Storage format outside its entry, or
  anything on the [out-of-scope list](#out-of-scope-ask-before-touching),
  the agent stops and asks. It never works around the boundary and never
  builds past it on the assumption that it will be approved.
- **Ask, don't invent.** On an ambiguity, a gate that stays red for reasons
  outside the WP, a suspected design gap, or a needed scope crossing, the
  agent writes `## QUESTIONS`: the question and the two answers it
  considered. A scope question also gives why the change is needed, the
  evidence (the failing test or the code path), and the in-scope
  alternative it tried or rejected. Then it ends its turn and waits.
- **Edits** match the surrounding code's naming, idiom, and comment density.
  Comments state constraints and invariants, not what the next line does.
- **Commit:** every gate green, exactly one commit unless the entry says
  otherwise, local only, history
  untouched. The message follows the owner's rules: an imperative,
  capitalized subject of 50 characters or fewer with no trailing period,
  completing "If applied, this commit will ___"; a blank line; a body
  wrapped at 72 that says what and why. No attribution lines.
- **Report:** each changed file in one line; the gate outputs with exact
  counts; deviations and why; questions, if blocked; a self-assessed risk.
  Measured numbers only, never predictions. Then wait.
- **Review:** the orchestrator reviews the diff against the entry, and an
  adversarial Codex review runs alongside. A change outside the entry that
  the agent didn't ask about first is a finding, even when it's correct.
  Substantive fixups go back to the same agent; trivial ones the
  orchestrator lands. Each WP gets a score out of 10.
- **Rulings become errata.** Every answer to a question is appended to
  [Errata](#errata), dated, and the register is edited to match at the same
  time. When a landed WP's API differs from the building blocks, the
  orchestrator updates the building blocks before the next dispatch.

## Conventions register

None of these is a bug or a gap. Don't fix, soften, or add alternatives to
them.

### Owner rulings

Decided with the owner on 21 October 2026. The numbers match the design
doc's decisions; R22 to R27 come from the owner's feedback on the screens,
R28 to R32 from the probe results, and R33 to R40 from the redesign, both
on 22 October 2026.

| # | Ruling |
|---|---|
| R1 | One snapshot per BLE session: the last reading's time, remaining capacity, nominal capacity, SoC, and voltage, plus the session's mean current. |
| R3 | The dead band is ±0.5 A on the session's mean current. |
| R4 | While live, SoC and watts come from the latest reading; the time left comes from the cycle's rate with the session's snapshot so far included, never from the instantaneous current. |
| R5 | The glance never uses BLE. |
| R6 | START opens the BMS list (R33). A tap on the main and Details pages does nothing; in the list, a tap chooses a BMS. |
| R7 | No background Bluetooth. A background service only republishes the complication's value (R40). |
| R8 | The bottom line shows voltage and current only while live. |
| R9 | Colors are full under 60 min since the last snapshot, muted from 60 min, and gray from 12 h. A gap of more than 12 h between snapshots starts a new cycle. |
| R10 | Ring zones by displayed SoC: green above 30%, orange from 10% to 30%, red below 10%. |
| R11 | Only the state word and its triangle carry a state color: blue for `Charging` and `Full`, violet for `Discharging` and `Empty`, blue-gray for `Disconnected`. Watts and other numbers are white, muted, or gray by freshness. |
| R12 | The watch never receives a BMS's address, so a saved BMS is keyed by a counter (D29) and matched by its saved `ScanResult`: a scan result that `equals` the saved one is the same BMS. Screens show the name. With only one battery in range, it's unproven that a second JBD battery wouldn't match; the owner fixes that if it happens. |
| R13 | Discovery keeps advertisements that list service `FF00` or whose name starts with `JBD-`, and saves each one's `ScanResult`. Connecting always scans first: the app takes the scan result that matches the page's BMS (R12) and calls `pairDevice` on it with the scan still running, then stops the scan once connected. It never calls `pairDevice` on a stored result. |
| R14 | The pages show the current BMS, the last one that was live. A BMS the app falls back to (R36) shows only from its first reading, which makes it current (D37); a BMS chosen in the list shows at once (R33). Its name is on top only when more than one BMS has been chosen. Swiping up or down moves between the main page and the Details page (R37); only the current BMS connects. |
| R15 | Removed on 22 October 2026: version 1 has no `Forget` (R39). |
| R16 | While live, an active protection bit or a switched-off output replaces voltage and current on the bottom line, in red. Estimates never show it. |
| R17 | At 12 h after the last snapshot, the projection stops where it was and turns gray: the SoC and state it had at 12 h, the state word alone, no watts, no time left. |
| R18 | SoC of 99% or more without discharging is Full: `100%` and the word `Full`, no watts, no time left. Discharging stays Discharging even at 100%. |
| R19 | SoC from 1% to 98% with a mean current within the dead band is Disconnected: the word alone, no watts, no time left. |
| R20 | Any change of state among Charging, Discharging, Full, and Disconnected starts a new cycle. |
| R21 | A charging projection that reaches full shows Full, muted, until 12 h after the snapshot. |
| R22 | Estimates carry no `~`, and the power line never says `avg`. Estimates look like readings apart from their colors and the `Live` mark. |
| R23 | The ring shows the SoC zone, not the direction. |
| R24 | The glance shows the current BMS, titled with its name. Under the SoC it shows the rate in percent per hour, smaller and gray, such as `-6.0%/h`; the rate is hidden for Full, Empty, Disconnected, and a stopped projection. |
| R25 | A displayed SoC of 99% or more reads `100%`. |
| R26 | The app is read-only. The only command it sends is `DD A5 03 00 FF FD 77`. |
| R27 | `Full`, `Empty`, and `Disconnected` stand alone on their line, larger and centered. |
| R28 | When the app leaves the screen (`AppBase.onInactive`) or closes, it releases the BMS. Coming back (`onActive`) scans and reconnects. |
| R29 | A dropped connection keeps its pairing: the page keeps the last reading and shows that it's reconnecting, and the watch reconnects on its own when the BMS is back in range. |
| R30 | Closing the app is the only cutoff. No timeout ends a search, a connection attempt, or a reconnect; timeouts only decide when a message appears, and the app keeps trying underneath. |
| R31 | Messages are short and don't list causes. The connection shows only as the dot (R35); an unreachable BMS, out of range or held by the phone app, is a red dot. |
| R32 | If the watch doesn't confirm the profile registration or a scan-state change within 5 s, the main page's bottom lines read `Bluetooth not responding` over `Restart the watch`. A connection attempt doesn't count: out of range, one never completes. |
| R33 | START opens the BMS list from either page; the first launch, with nothing chosen, opens on it. The list scans while open and shows each BMS advertising now, strongest signal first, with its name and its signal in dBm, updated live; the current BMS is marked. A tap on a row makes that BMS current, returns to the main page, and connects. START clears the list and scans again. BACK returns to the page it was opened from, or closes the app on the first launch. Until a BMS appears it reads `Searching...`, and after 10 s with none, `No BMS found` over `Still searching`. Opening the list releases the current BMS, since a connected BMS doesn't advertise. |
| R34 | `Empty` mirrors `Full`: SoC 0% while not charging is Empty, shown as `0%` and the word alone; charging at 0% stays Charging. A discharging projection that reaches empty shows Empty, as a charging one that reaches full shows Full (R21). |
| R35 | A dot before the top line shows the connection: green while readings arrive; orange while trying (searching, connecting, or 2 replies in a row missed, with the values frozen on the latest reading); red after 10 s of trying. The app keeps trying until it leaves the screen. The top line reads `Live` over this session's reading, frozen or not, and the age otherwise. |
| R36 | The app switches by itself only among BMSes the owner has chosen: it connects to the current one as soon as a scan hears it; if it isn't heard within 2 s and other chosen ones are, it connects to the most recently used of those. It never connects to a BMS that wasn't chosen. |
| R37 | The Details page shows the current BMS's latest reading from this session: the temperatures, remaining and nominal capacity, the cycle count, the balancing cells, and the charge and discharge switches. Cell voltages wait for version 2. |
| R38 | A page with no data, the main page of a BMS with no snapshot yet or the Details page before this session's first reading, shows `Connecting...` and nothing else but the page dots. |
| R39 | The app keeps up to 8 chosen BMSes and drops the least recently used, with its cycle, when a ninth is chosen. |
| R40 | The app publishes the SoC as a public complication, a string such as `80%`, for watch faces: Glance Ultra in use, Face It for testing. It publishes with every reading while open; a background service woken every 15 min republishes the projection from Storage, with no Bluetooth. From 12 h after the last snapshot it publishes no value. |
| R41 | A balancing list too wide for its Details column shows how many cells are balancing instead, such as `8 cells`. |

### Orchestrator defaults

Chosen by the orchestrator, not the owner, and listed for the owner at each
review.

| # | Default |
|---|---|
| D1 | The name Power Pressure; a battery-outline icon with a green fill on black; time left as in [S6](#s6-text-formats); a snapshot from one complete reading; names too long for their line end in `...`; the glance reads `No BMS yet` until a BMS is chosen. |
| D2 | Readings and snapshots hold the BMS's integer units: voltage in 10 mV, current in 10 mA (positive while charging), capacity in 10 mAh, time in UTC seconds. Conversion to V, A, W, and % happens only for display. |
| D3 | Pure functions take the time as a parameter. The session reads time from an injected `Clock`. One app `Timer` at 1 s calls `session.tick()` and requests redraws. |
| D4 | The BLE link is an interface typedef with three implementations: `BleLink` `(:live)`, `MockLink` `(:mock)`, and `FakeLink` `(:test)`. |
| D5 | Screen text is English, in code. Only the app name and the complication's two labels, which the system shows and the resource compiler requires as string resources, live in `strings.xml`. |
| D6 | Storage keys: `bmses` holds `[key, name]` pairs, most recently used first; `scan-<key>` holds one BMS's handle, to recognize it in scans and never to connect to; `cycle-<key>` holds its snapshots; `last` holds the current BMS's key. Every load validates its value; a snapshot with an unknown state or a non-number field is dropped. |
| D7 | Every 60 s while live, the session saves `Cycle.append(cycle at session start, session snapshot)` as the cycle, so a crash loses at most a minute and the glance always sees the session. The pages and the complication append the session snapshot to that same cycle at session start, `BmsSession.cycle()`, never to the saved cycle, which already holds it. |
| D8 | Timings: poll every 5 s, one request at a time; a request with no reply in 3 s is resent, and resends continue until a reply comes or the connection drops; the dot turns orange after 2 missed replies in a row and red 10 s after trying began (the search's start, or the first missed reply); the auto-switch waits 2 s for the current BMS; the list reads `No BMS found` after 10 s; Bluetooth counts as stuck 5 s after a profile registration or a scan-state change that isn't confirmed; the background service runs every 15 min. |
| D9 | Fonts are vector Roboto through `Graphics.getVectorFont`, as in token-pressure's `source/Draw.mc`. |
| D10 | A probe build measured the watch facts in WP3; WP13 retires it (D30). |
| D11 | Ages read `just now` under 1 min, then `5 min ago`, `3 h ago`, and `2 d ago`, rounded down. |
| D12 | A cycle's rate is the change in remaining capacity over time when the cycle spans 10 min or more, otherwise the last snapshot's mean current. |
| D13 | The bounce tolerance is 1% of the nominal capacity. |
| D14 | A cycle holds at most 32 snapshots; when full, the second-oldest is dropped. |
| D15 | The app ID is `283F848D5725470394E656F2661D2BE5`. |
| D16 | While live, the state shown is the session snapshot's state: `Cycle.stateOf` of the session's mean current and the latest SoC. |
| D17 | The session and the link are created only in `getInitialView`. Code that the glance or the background service reaches never constructs them and never reads `scan-<key>`. |
| D18 | A BMS whose advertisement has no name is saved as `BMS <n>`, numbered in the order found, until a scan reports a name. |
| D19 | Build tags: the app's `getInitialView` is tagged `(:app)` and `(:typecheck(disableGlanceCheck))`. `monkey.jungle` excludes `mock` and `mock.jungle` excludes `live`; until WP13 retires the probe, they also exclude `probe`, and `probe.jungle` adds `source-probe` and excludes `mock;app`. Every later rewrite of `getInitialView` keeps `(:app)`. |
| D20 | R13's keep rule is the pure function `Links.keeps` in `source/Link.mc`, with a unit test. |
| D22 | When a cycle's slope is smaller than the dead band (50, which includes 0), or its sign disagrees with the last snapshot's state (a discharging cycle that rose within the tolerance, say), `Cycle.rate` falls back to the last snapshot's mean current, which `stateOf` keeps below -50 for Discharging and above +50 for Charging. |
| D23 | Tier precedence: gray from 12 h after the last snapshot, whatever the state. Otherwise full color under 60 min and muted from 60 min, including a Full or Empty reached by a projection. |
| D24 | A stopped estimate (from 12 h) keeps the SoC and state the projection had at 12 h; its watts, time left, and rate per hour are null. The projected SoC is the last snapshot's SoC plus the rate times the elapsed time over the nominal capacity, rounded and clamped to 0 to 100; time left comes from the remaining and nominal capacities. A projection that reached Full or Empty has null watts, time left, and rate per hour. `Cycle.append` returns a new array and never changes its input. |
| D25 | `Cycle.estimate` never divides by zero: a nominal capacity of 0 or less gives a null estimate, and a rate that is still 0 after D22, or one whose sign disagrees with the state (both only from a stored snapshot whose state disagrees with its current), projects flat with null watts, time left, and rate per hour, until it stops at 12 h. `Snapshot.fromArray` also rejects a nominal of 0 or less. |
| D26 | Durations: under 24 h they're rounded to the nearest minute, with a floor of `1 min`, so a time under 30 s reads `1 min left`. From 24 h they're rounded to the nearest hour: 2 d 3 h 50 min reads `2 d 4 h left`. A rounding that reaches the next unit moves to it: 23 h 59 min 30 s reads `1 d left`. |
| D27 | Format edge rules: a rate rounds half away from zero to one decimal and keeps its sign, and a rate that rounds to zero reads `0.0%/h`. `ellipsize` returns `...` alone when nothing else fits, even if the dots are wider than the space; callers give a line at least that wide. Arithmetic on durations never overflows a 32-bit Number. |
| D28 | Page and glance edges: a BMS with no snapshot yet gets the main page `Connecting...` (R38), and its glance shows the title and `No data yet` as `empty`. The glance with nothing chosen shows `No BMS yet`. Every ALERT foot is bold, and the line under it is LABEL, bold. `live` is appended to the cycle at session start (D7) whenever it isn't null, whatever the status. The top line reads `Live` whenever the page shows this session's reading, `Last seen <age>` when the estimate has stopped, and `Updated <age>` otherwise. |
| D29 | Saved-BMS details. A counter key is the smallest positive whole number not already used as a saved key, as a decimal string such as `"1"`. `BMS <n>` takes the smallest `n` that no saved BMS is named. Choosing a BMS matches its handle against the saved ones with `equals` first: a match keeps its key and takes any reported name. A ninth BMS drops the least recently used one with its `scan-` and `cycle-` keys. Going live makes a BMS current and most recently used. `list()` drops anything but pairs of two strings; `cycle(key)` drops snapshots that `fromArray` rejects; `currentKey()` is null unless `last` names a saved BMS. The `scan-` prefix lives only in `BmsStore.mc`. |
| D21 | `BleLink` keeps the `Device` that `pairDevice` returned, unpairs an earlier device before pairing another, reports scan results only while a scan is wanted, and acts on a GATT or connection callback only when `owns` says it's for that device (probe question 8: the same object every time). It reports profile registration and scan-state confirmations to its listener, for R32. It starts with a no-op `SilentListener`, since monkeyc needs some class to define the listener methods. |
| D30 | WP13 retires the probe: it deletes `source-probe/`, `probe.jungle`, and the `probe` target, and gate 4 goes. The probe's answers are in the errata, and git keeps its code. |
| D31 | A session lasts while the app stays on screen with the same BMS: a drop that the watch restores continues it. Leaving the screen, opening the list, choosing another BMS, or closing the app ends it and saves its snapshot. |
| D32 | The 12 h boundary: an estimate stops at an elapsed time of exactly 12 h or more. `Cycle.append`'s new-cycle rule stays a gap of more than 12 h. |
| D33 | The complication: ID 0, access `public`, long label `Battery SoC`, short label `BATT`, the launcher icon's battery as its SVG icon, `glancePreview="true"`, and a `faceIt` default text of `Battery SoC`. Its value is the glance's SoC as a string such as `80%`, or null when nothing is chosen, there's no snapshot, or the estimate has stopped. The manifest's `minApiLevel` becomes 4.2.3, which `onInactive`, `onActive`, and complications need. |
| D34 | `Reading` adds the cycle count, the balancing bits (bit 0 is cell 1, cells 1 to 32), the cell count, and the temperatures in tenths of a degree Celsius, `raw - 2731`. |
| D35 | The list's rows are the advertisements `Links.keeps` accepts, merged by `equals`, each with the signal and the name of its latest advertisement, a missing name included (D43), sorted strongest first. Three rows fit; swipes scroll. |
| D36 | A stopped estimate's word stands alone on its line, larger and centered (`alone` true), whatever its state: R17's "the state word alone" means what it means in R19 and R34, R27's layout. A stopped `Discharging` or `Charging` page has no triangle, watts, or line 2. |
| D37 | The store's order is use, and use is going live: a newly chosen BMS goes last, a re-chosen one keeps its place and its saved handle, and only `setCurrent` reorders. `setCurrent` with an unsaved key changes nothing. A ninth choice drops from the end until 8 remain, then adds the new one. A key that leaves the list, or a counter key handed to a new BMS, never stays in `last`. |
| D38 | `Format.capacity` rounds each value from 10 mAh to the nearest 0.1 Ah, half up, as `nearest` does for durations: 10044 reads `100.4`, 10045 reads `100.5`. |
| D39 | A page with no data (R38) still shows the connection. TRYING adds nothing, as P1 shows. LOST and STUCK add the red dot, on the main and Details pages alike, and STUCK adds R32's two bottom lines on the main page, which is the only page with bottom lines. With no top line, the view draws the dot alone, centered on x 227 at the top line's height. |
| D40 | Any R16 alert, a protection bit or a switched-off output, outranks STUCK's bottom lines while a reading shows. An output off with no protection bit keeps its foot, with no action line. |
| D41 | With no temperature sensors, `DetailsModel.temperatures` is null and the view leaves that line out. |
| D42 | Poll pacing, as the Link has no write callback: the first `REQUEST_BASIC` goes from `onReady`; each later one from `tick`, 5 s after the previous send and only once its reply has arrived; a request with no reply 3 s after its send is resent from `tick`; nothing is sent while disconnected. |
| D43 | A list row's name is the advertisement's latest name, else the saved name through `keyOf`, else `BMS <n>` by D29's rule, counting saved names and earlier nameless rows in the order found (D18). `choose` saves the name the row showed. |
| D44 | `tick` returns true when a callback or call changed what the pages show, when the status or `listWaited` changes, and when the UTC minute turns over, so ages and estimates are at most 59 s late. |
| D45 | The watch has only Roboto Regular, so a heavier weight is drawn as extra passes, about 1.7% of the size for medium and 4% (at least 1 px) for semibold and bold. Medium below about 30 px therefore draws as regular; the simulator's screens match the mockup that way. |
| D46 | The rule that behavior callbacks return false applies to `onSelect`, which START and a tap both raise first (probe question 3). BACK raises `onBack` and then `onKey`, so the delegates may act on BACK in `onBack`. |
| D47 | The glance keeps S5's baselines but scales its x positions, widths, and font sizes by 0.825, so everything sits in the left 82.5%, inset 17.5% on the right like token-pressure's glance: title 18, SoC 26, rate 16, line 19, and age 17 px; the bar 162 px wide; x 7, 180, and 23. The 13 px triangle and the 12 px bar height stay. |
| D48 | The glance's `empty` text (`No BMS yet`, `No data yet`) takes the line's place: x as the bar, the line's baseline, the line's size, regular, LABEL. |
| D49 | The glance title is LABEL, as the BMS name is on the main page. |
| D50 | The glance's rate must fit the 70 px between its x and the inset's edge: when the one-decimal text is wider, it drops the decimal (`+100%/h`); if that is still wider, it is cut with `...`. |
| D51 | The link's one request is `requestBasic()`, R26's read written to FF02 without response. No `Link` takes command bytes, so the app can't express another command (R26). |

## Environment

| Item | Value |
|---|---|
| Repository | `/Users/geruch/repos/garmin/power-pressure` |
| Branch | `v1`, created from `main` after this plan is committed. Agents work in the repository itself, with no worktree, and never switch branches. |
| Lanes | WP16 and WP9 run beside the main sequence, each in the worktree `/Users/geruch/repos/garmin/power-pressure-<wp>` on the branch `lane/<wp>`, created from `v1`. The orchestrator cherry-picks a lane's commit onto `v1` between main-sequence WPs, reruns gates 1 to 3 there, and removes the worktree. |
| SDK | The path in `~/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg` (SDK 9.3.0); its `bin/` has `monkeyc`, `monkeydo`, and `connectiq` |
| Device | `venu3` |
| Signing key | `~/.config/token-pressure/developer_key.der` |
| Reference app | `/Users/geruch/repos/garmin/token-pressure`: read it for patterns; never edit it |
| Baseline failures | None. `make test` passes 137 tests at `939a5bb` (WP13). |

### Commands

These exist from WP1 on, except `make sideload`, from WP12. One simulator
serves every checkout, so the commands that drive it hold a lock in
`/tmp`, one checkout at a time, and wait up to 15 min for it.

| Command | Does |
|---|---|
| `make build` | Builds the live app; fails on any compiler warning. |
| `make build-mock` | Builds the mock app. |
| `make test` | Builds the unit tests, starts the simulator if needed, and runs them with a 60 s limit. Fails on a timeout, a missing summary, zero tests, or any failure or error. |
| `make shot SCENARIO=<n> OUT=<file>` | Runs mock scenario `n` on fresh settings and Storage, captures the simulator window after `WAIT` seconds (default 5), and ends the run. |
| `make sim SCENARIO=<n>` | Runs mock scenario `n` on fresh settings and Storage, and holds the simulator until `monkeydo` ends, such as with Ctrl-C. For the owner; agents use `make shot`. |
| `make screenshot OUT=<file>` | Captures the simulator window as it is. |
| `make restart-sim` | Quits a stuck simulator and starts it again. |
| `make hold-sim RUN='<commands>'` | Holds the simulator across several steps, such as the View Memory measurement. `RUN` must end on its own. |
| `make sideload` | Builds the release app and opens OpenMTP (WP12). |

### Gate ladder

Before every commit, in order:

1. `make build`: exit 0, no `WARNING` in its log.
2. `make build-mock`: exit 0.
3. `make test`: the summary shows `failed=0, errors=0` and `passed` above 0.
   Report the summary line exactly.
4. Retired by WP13.
5. WPs that draw: `make shot SCENARIO=<n> OUT=bin/shots/<name>.png` for
   each scenario the WP touches. Report the paths.

### Known quirks

- macOS has no `timeout` command; bound every wait with a shell loop.
- macOS make is GNU make 3.81, which ignores `.SHELLFLAGS`: set
  `pipefail` inside the recipe, or `monkeyc … | tee` hides its exit code.
- zsh expands a word that starts with `=`, so quote such words in shell
  commands.
- Jungle files passed together with `;` overlay each other. A later
  `excludeAnnotations` replaces the earlier list rather than adding to it.
- In an app with a glance, app-only code such as `getInitialView` needs
  `(:typecheck(disableGlanceCheck))`, and everything the glance reaches
  needs `(:glance)`.
- A blank simulator window, or a test run that never returns, means the
  simulator is stuck: run `make restart-sim` and run the command again.
- Drive the simulator only through the make targets above, which take the
  lock. Never run `monkeydo`, `connectiq`, or `pkill` on it directly: another
  checkout may be running its tests. `monkeydo` doesn't return while an app
  runs, so `make sim` followed by `make screenshot` never reaches the
  screenshot; use `make shot`.
- The simulator window's owner name varies between launches, `Connect IQ
  Device Simulator` or `ConnectIQ`; `make screenshot` accepts both.
- The simulator keeps settings and Storage under the first `.prg` name it
  ran for the app ID, so all builds share them. `make shot` and `make sim` with a scenario
  deletes them. Never delete `MEDIA/*.PRG` while the simulator runs.
- The SDK docs don't describe BLE in the simulator. Nothing may depend on
  it; real BLE is tested on the watch.
- Unit tests run synchronously: they can't wait for a `Timer` or a BLE
  callback. Tests call the functions those would call.
- On the watch, `System.println` appends to
  `GARMIN/APPS/LOGS/<PRG name>.TXT` only if that file already exists. Past
  5 KB the watch moves it to `.BAK`, overwriting the last one. OpenMTP holds
  the USB connection, so quit it before `mtp-files` or `mtp-getfile`.
- On the watch, `pairDevice` on a stored `ScanResult` once hung and left
  the Connect IQ Bluetooth layer unresponsive until a restart (R13). After
  an app is killed mid-scan, such as by plugging in USB, the next launch's
  profile registration may never be confirmed; end the app with BACK first.
- Tests use the simulator's real `Application.Storage`. A test saves every
  key it touches, clears it, and restores it in a `finally` block, like
  token-pressure's `Sandbox` class in `source-mock/UsageServiceTest.mc`.
- The SDK docs don't say whether GATT requests can overlap. The first
  request waits for the CCCD write's callback, and later ones go from the
  1 s tick, at least a second apart, against writes measured at about
  50 ms (D42).

## Building blocks

Signatures are the contract between WPs. An agent may adjust syntax to
compile under strict type checking (`-l 3`) and says so in its report; it
asks before changing a name, a type's meaning, or a unit.

Entries marked with a WP number of 13 or more replace the earlier contract
when that WP lands; until then the code matches the earlier one.

```monkeyc
// WP2, source/Jbd.mc; WP13 adds the Details fields (D34)
module Jbd {
    const REQUEST_BASIC = [0xDD, 0xA5, 0x03, 0x00, 0xFF, 0xFD, 0x77]b;
    // (0x10000 - sum of bytes[from, to)) & 0xFFFF
    function checksum(bytes as ByteArray, from as Number, to as Number) as Number;
    // A complete 0x03 frame: DD 03 status length payload checksumHi checksumLo 77.
    function decodeBasic(frame as ByteArray) as Reading or Null;
    // Also public, as Monkey C modules can't hold private functions:
    function isFrame(frame as ByteArray) as Boolean;  // DD, whole payload, 77, checksum
    function uint16(bytes as ByteArray, at as Number) as Number;  // big-endian
    // constants START 0xDD, END 0x77, BASIC 0x03, OVERHEAD 7, MIN_BASIC_PAYLOAD 23
    // WP13 deletes addressFrom: the watch never receives the manufacturer data.
}
class FrameBuffer {
    static const MAX_FRAME = 64;
    function initialize();
    // A complete, checked frame, or null while incomplete or invalid.
    function add(chunk as ByteArray) as ByteArray or Null;
    function reset() as Void;
}
class Reading {
    var voltage as Number;     // 10 mV
    var current as Number;     // 10 mA, positive while charging
    var remaining as Number;   // 10 mAh
    var nominal as Number;     // 10 mAh
    var soc as Number;         // %, as the BMS reports it
    var protection as Number;  // bits 0 to 12 of the protection field
    var chargeOn as Boolean;
    var dischargeOn as Boolean;
    var cycles as Number;                // WP13
    var balancing as Number;             // WP13: bit 0 is cell 1, cells 1 to 32
    var cells as Number;                 // WP13: cell count
    var temperatures as Array<Number>;   // WP13: 0.1 °C, raw - 2731, in sensor order
    // WP13 extends initialize with the four new fields, in this order.
}

// WP3, source/Link.mc; WP13 changes LinkListener; WP19 replaces write with requestBasic
typedef Handle as BluetoothLowEnergy.ScanResult or String;  // String in mock and test builds
typedef Link as interface {
    function setListener(listener as LinkListener) as Void;
    function scan(on as Boolean) as Void;
    // pairDevice on a fresh scan result; the scan keeps running (R13).
    function connect(handle as Handle) as Void;
    function enableNotifications() as Void;      // writes the CCCD on FF01
    function requestBasic() as Void;             // R26's read to FF02, without response (D51)
    function release() as Void;                  // stop scanning, unpairDevice
};
module Links {
    // R13: a name that starts with "JBD-", or service FF00 among the advertised ones.
    function keeps(name as String or Null, listsFf00 as Boolean) as Boolean;
}
typedef LinkListener as interface {  // WP13
    function onRegistered(ok as Boolean) as Void;        // profile registration confirmed
    function onScanState(scanning as Boolean, ok as Boolean) as Void;  // setScanState confirmed
    function onFound(name as String or Null, rssi as Number, handle as Handle) as Void;
    function onConnected() as Void;
    function onReady() as Void;                  // the CCCD write finished
    function onChunk(bytes as ByteArray) as Void;
    function onDisconnected() as Void;
};

// WP3, source/BleLink.mc (:live): implements Link and extends BleDelegate; see D21.
// From WP13: onRegistered(true) comes after a held scan and connect have started;
// onScanState reports every scan-state change, whether or not a scan is wanted.
class BleLink {
    function initialize();  // registers the FF00 profile
}

// WP4, source/Cycle.mc, all (:glance) and, from WP18, (:background); WP14 changes it
enum State { STATE_DISCHARGING, STATE_CHARGING, STATE_FULL, STATE_DISCONNECTED,
             STATE_EMPTY }  // WP14 appends EMPTY, so stored values keep their meaning
enum Tier { TIER_LIVE, TIER_FULL_COLOR, TIER_MUTED, TIER_GRAY }
class Snapshot {
    var time as Number;       // UTC s
    var remaining as Number;  // 10 mAh
    var nominal as Number;    // 10 mAh
    var soc as Number;        // %
    var current as Number;    // session mean, 10 mA
    var voltage as Number;    // 10 mV
    var state as State;
    function toArray() as Array<Number>;
    static function fromArray(value as Object or Null) as Snapshot or Null;
}
class Estimate {  // WP14: runOut and runOutAt go; stopped replaces them
    var soc as Number;                 // displayed: 99 or more reads 100
    var state as State;
    var watts as Number or Null;       // null for Full, Empty, Disconnected, and stopped
    var timeLeft as Number or Null;    // s to empty or full; null as for watts
    var ratePerHour as Float or Null;  // % of nominal per hour, signed; null as for watts
    var stopped as Boolean;            // from 12 h after the last snapshot (R17, D32)
    var last as Snapshot;
}
module Cycle {
    function stateOf(meanCurrent as Number, soc as Number) as State;
    function append(cycle as Array<Snapshot>, snapshot as Snapshot) as Array<Snapshot>;
    function rate(cycle as Array<Snapshot>) as Float;  // 10 mA, negative while discharging
    function estimate(cycle as Array<Snapshot>, now as Number) as Estimate or Null;
    function tierOf(estimate as Estimate, now as Number) as Tier;  // never TIER_LIVE
}

// WP5, source/Format.mc and source/Palette.mc, all (:glance); WP15 changes them
module Format {
    function timeLeft(seconds as Number) as String;  // S6
    function fullIn(seconds as Number) as String;    // S6
    function age(seconds as Number) as String;       // D11
    function watts(watts as Number) as String;       // "197 W"
    function voltsAmps(voltage as Number, current as Number) as String;  // "26.08 V · 7.54 A"
    function rate(percentPerHour as Float) as String;  // "-6.0%/h", "+16.0%/h"
    function ellipsize(text as String, width as Number,
            measure as Method(text as String) as Number) as String;
    // WP15 deletes clock and adds:
    function temperatures(tenths as Array<Number>) as String;  // "35.7 · 33.4 · 33.7 °C"
    function capacity(remaining as Number, nominal as Number) as String;  // "100.4 / 140.0 Ah"
    function balancing(bits as Number, cells as Number) as String;  // "Cells 3, 5", "Off"
    function balancingCount(bits as Number, cells as Number) as String;  // "8 cells" (R41); WP19
    function onOff(on as Boolean) as String;          // "On", "Off"
    function signal(rssi as Number) as String;        // "-58 dBm"
    function percent(soc as Number) as String;        // "80%", for the glance and complication
}
module Palette {  // colors as 0xRRGGBB; S1
    function zone(soc as Number, tier as Tier) as Number;
    function state(state as State, tier as Tier) as Number;
    function number(tier as Tier) as Number;
    // constants LABEL, ALERT, TRACK, and from WP15 DOT_LIVE, DOT_TRYING, DOT_LOST,
    // ROW, ROW_CURRENT; WP17 deletes ACTION and LIVE_DOT
}

// WP6, source/Status.mc: the session's status, which the pages show. App only. WP17 replaces it.
enum Status { STATUS_TRYING, STATUS_LIVE, STATUS_LOST, STATUS_STUCK }
// TRYING: orange dot. LIVE: green. LOST: red, after 10 s of trying (D8).
// STUCK: red, with R32's bottom lines.

// WP6, source/PageModel.mc: app only, so the glance never reaches Reading or Status.
// WP17 rewrites it to this.
class ScreenModel {
    var connecting as Boolean;         // R38: "Connecting...", the page dots, and the dot and foot D39 sets
    var ringFill as Number;            // 0 to 100; 0 draws the track only
    var ringColor as Number;
    var name as String or Null;        // only with 2 or more chosen BMSes
    var dot as Number or Null;         // the dot's color (R35)
    var top as String or Null;         // "Live", "Updated 20 min ago", "Last seen 12 h ago"
    var soc as String or Null;         // "37"; the view draws the "%"
    var socColor as Number;
    var word as String or Null;        // "Discharging", "Charging", "Full", "Empty", "Disconnected"
    var wordColor as Number;
    var rest as String or Null;        // "197 W"
    var restColor as Number;
    var triangle as Triangle;
    var alone as Boolean;              // R27
    var line2 as String or Null;       // "6 h 7 min left", "Full in 2 h 30 min"
    var line2Color as Number;
    var foot as String or Null;        // "26.08 V · 7.54 A", "Cell undervoltage", "Bluetooth not responding"
    var footColor as Number;
    var footBold as Boolean;
    var action as String or Null;      // the line under an ALERT foot: "Discharge off", "Restart the watch"
    var actionColor as Number;
    var page as Number;                // 0 main, 1 Details; there are always 2 page dots
}
class DetailsModel {  // WP17
    var connecting as Boolean;         // R38: "Connecting...", the page dots, and the dot D39 sets
    var ringFill as Number;
    var ringColor as Number;
    var dot as Number or Null;
    var top as String or Null;
    var temperatures as String or Null;  // null with no sensors (D41)
    var capacity as String or Null;
    var cycles as String or Null;
    var balancing as String or Null;
    var balancingCount as String or Null;  // R41: drawn when balancing is wider than its column; WP19
    var charge as String or Null;      // "On", "Off"
    var discharge as String or Null;
    var valueColor as Number;
}
class ListRow {  // WP17
    var name as String;
    var signal as String;              // "-58 dBm", or "-58 dBm · current"
    var current as Boolean;            // drawn with the ROW_CURRENT outline
}
class ListModel {  // WP17
    var rows as Array<ListRow>;        // strongest first (D35)
    var empty as String or Null;       // "Searching...", "No BMS found"
    var emptyColor as Number;
    var empty2 as String or Null;      // "Still searching"
}
// WP6, source/GlanceModel.mc, all (:glance)
enum Triangle { TRIANGLE_NONE, TRIANGLE_DOWN, TRIANGLE_UP }
class GlanceModel {
    var title as String or Null;       // the BMS name
    var empty as String or Null;       // "No BMS yet", "No data yet"; replaces everything below
    var barFill as Number;
    var barColor as Number;
    var soc as String or Null;         // "35%"
    var socColor as Number;
    var rate as String or Null;        // "-6.0%/h"
    var triangle as Triangle;
    var triangleColor as Number;
    var line as String or Null;        // "5 h 47 min left", "Full", "Empty"
    var lineColor as Number;
    var age as String or Null;         // "Updated 20 min ago", "Last seen 12 h ago"
}
module Pages {  // PageModel.mc; WP17 signatures
    function page(status as Status, reading as Reading or Null, live as Snapshot or Null,
            cycle as Array<Snapshot>, now as Number, name as String or Null) as ScreenModel;
    function details(status as Status, reading as Reading or Null, live as Snapshot or Null,
            cycle as Array<Snapshot>, now as Number) as DetailsModel;
    // entries: [name, rssi, current] for each row; waited: 10 s passed with none (D8)
    function list(entries as Array<[String, Number, Boolean]>, waited as Boolean) as ListModel;
}
module Glances {  // GlanceModel.mc, (:glance); WP17 drops the time zone parameters
    function glance(name as String or Null, cycle as Array<Snapshot>, now as Number) as GlanceModel;
}

// WP7, source/Stored.mc, all (:glance) and, from WP18, (:background): key names and
// the reads the glance needs, with no Bluetooth types. WP16 changes it.
class SavedBms { var key as String; var name as String; }
module Stored {
    function list() as Array<SavedBms>;                 // from bmses, most recently used first
    function cycle(key as String) as Array<Snapshot>;   // from cycle-<key>, validated
    function currentKey() as String or Null;            // WP16 renames lastKey
    // The current BMS's name and cycle; null when none is chosen. WP16 drops the
    // fallback to the first saved BMS.
    function glanceSource() as [String, Array<Snapshot>] or Null;
}

// WP7, source/BmsStore.mc: app only; uses Stored for the shared reads. WP16 changes it.
class BmsStore {
    function list() as Array<SavedBms>;
    function handle(key as String) as Handle or Null;
    function keyOf(handle as Handle) as String or Null;  // a saved handle that equals it
    // Saves a chosen BMS, matching saved handles with equals first, and drops the least
    // recently used one at 9 (R39, D29). Returns its key.
    function choose(name as String or Null, handle as Handle) as String;
    function rename(key as String, name as String) as Void;
    function cycle(key as String) as Array<Snapshot>;
    function saveCycle(key as String, cycle as Array<Snapshot>) as Void;
    function currentKey() as String or Null;
    function setCurrent(key as String) as Void;  // also makes it most recently used
    // WP16 deletes add, forget, lastKey, and setLast.
}

// WP8, source/BmsSession.mc
typedef Clock as interface {
    function nowMs() as Number;   // System.getTimer()
    function nowUtc() as Number;  // Time.now().value()
};
class BmsSession {  // implements LinkListener
    function initialize(link as Link, store as BmsStore, clock as Clock);
    function resume() as Void;    // onActive and launch: searches for the current BMS (R36)
    function suspend() as Void;   // onInactive: saves the snapshot, releases the link (R28)
    function close() as Void;     // onStop: as suspend
    function openList() as Void;  // R33: saves the snapshot, releases, scans for the list
    function rescan() as Void;    // START in the list
    function choose(row as Number) as Void;  // a tap on a list row: chooses and connects
    function closeList() as Void; // BACK in the list: searches for the current BMS again
    function tick() as Boolean;   // 1 s; true when a page should redraw
    function status() as Status;
    function key() as String or Null;             // the BMS the pages show (R14); WP19
    // key()'s cycle at session start: its stored cycle until this session's first reading (D7); WP19
    function cycle() as Array<Snapshot>;
    function reading() as Reading or Null;        // this session's latest reading
    function liveSnapshot() as Snapshot or Null;  // the session's snapshot so far
    function listEntries() as Array<[String, Number, Boolean]>;
    function listWaited() as Boolean;             // 10 s in the list with no row
}

// WP18, source/Complication.mc, (:background) and app: R40, D33
module Complication {
    // The glance's SoC for the current BMS as "80%", or null (D33). Pure.
    function value(name as String or Null, cycle as Array<Snapshot>, now as Number) as String or Null;
    function publish(value as String or Null) as Void;  // Complications.updateComplication(0, ...)
}
```

## Spec tables

WP entries cite these. Values come from the design doc and the mockup and
are exact.

### S1: Palette

Colors are 0xRRGGBB. "Full" is the full-color and live tier; "muted" is
from 60 min; "gray" is from 12 h (WP15).

| Use | Full | Muted | Gray |
|---|---|---|---|
| Ring, SoC above 30% | `0x34C759` | `0x2C6A45` | `0x4A4A50` |
| Ring, SoC 10% to 30% | `0xFF9F0A` | `0x8A5A1C` | `0x4A4A50` |
| Ring, SoC below 10% | `0xFF453A` | `0x8C302B` | `0x4A4A50` |
| Word and triangle, Charging and Full | `0x40C8FF` | `0x3B7D99` | `0x6E6E74` |
| Word and triangle, Discharging and Empty | `0xBF9BFF` | `0x7D6CA3` | `0x6E6E74` |
| Word, Disconnected | `0x9AA7B4` | `0x66707A` | `0x6E6E74` |
| SoC, watts, line 2, and Details values | `0xFFFFFF` | `0xA4A4AA` | `0x6E6E74` |

Constants: `LABEL` `0x9A9AA0` for the top line, the name, the joiner, the
voltage and current line, the Details labels, the list's title, signal,
and hint, `Connecting...`, and the glance age and rate; `ALERT`
`0xFF453A`, bold, for a protection label and `Bluetooth not responding`;
`TRACK` `0x242428` for the ring and bar tracks; `DOT_LIVE` `0x34C759`,
`DOT_TRYING` `0xFF9F0A`, and `DOT_LOST` `0xFF453A` for the dot (R35);
`ROW` `0x1C1C20` for a list row and `ROW_CURRENT` `0x34C759` for the
current row's outline. The list's names and `No BMS found` are white.

### S2: Worked example

Nominal capacity 12500 (125.00 Ah). Times are local; tests may use any base
and a zero time zone offset. "Est." columns are `Cycle.estimate` at that
step's time. Time left is rounded to the nearest minute.

| Step | Time | Event | Cycle | Est. SoC | Est. time left | Est. watts | Tier |
|---|---|---|---|---|---|---|---|
| 1 | Mon 09:02 | A: Discharging, remaining 4612, SoC 37, mean -754, voltage 2608 | [A] | 37 | 6 h 7 min | 197 | full |
| 2 | Mon 09:22 | none | [A] | 35 | 5 h 47 min | 197 | full |
| 3 | Mon 11:02 | none | [A] | 25 | 4 h 7 min | 197 | muted |
| 4 | Mon 13:00 | B: Discharging, remaining 3612, SoC 29, mean -210, voltage 2595 | [A, B] | 29 | 14 h 20 min | 65 | full |
| 5 | Mon 17:00 | none | [A, B] | 21 | 10 h 20 min | 65 | muted |
| 6 | Mon 18:00 | C: Discharging, remaining 6250, SoC 50, mean -300, voltage 2630. Capacity rose past the tolerance. | [C] | 50 | 20 h 50 min | 79 | full |
| 7 | Tue 09:00 | D: Discharging, remaining 5200, SoC 42, mean -350, voltage 2620. Gap of 15 h. | [D] | 42 | 14 h 51 min | 92 | full |
| 8 | Tue 12:00 | E: Charging, remaining 7500, SoC 60, mean +2000, voltage 2740. State changed. | [E] | 60 | full in 2 h 30 min | 548 | full |
| 9 | Tue 20:00 | none; the projection reached full at 14:30 | [E] | 100, Full | none | none | muted |
| 10 | Wed 00:00 | none; exactly 12 h since E (D32) | [E] | 100, Full, stopped | none | none | gray |

The rate at step 4 is (3612 - 4612) / 3 h 58 min = -252.1, which is
-2.02%/h. More cases:

- **X1, decision 20:** F at Mon 08:00 is Full (remaining 12500, SoC 100,
  mean +10, voltage 2840). D′ at Mon 15:00 is Discharging (remaining
  11750, SoC 94, mean -754, voltage 2600). The cycle after D′ is [D′]; its
  rate is -754, -6.03%/h, and its time left is 15 h 35 min. Keeping F would
  have given -0.86%/h.
- **X2, reaching empty (R34):** L at Mon 20:00 is Discharging (remaining
  1500, SoC 12, mean -880, voltage 2560). At 21:00: SoC 5, 225 W,
  `42 min left`, muted. It reaches empty at 20:00 + 6136 s, 21:42. At
  23:00: SoC 0, Empty, null watts and time left, muted, not stopped. At Tue
  08:00, exactly 12 h after L: still SoC 0 and Empty, stopped, gray.
- **X3, tolerance:** a discharging cycle at remaining 5000 takes a
  discharging snapshot at 5100: 100 is within the tolerance of 125, so the
  cycle grows.
- **X4, Disconnected:** mean +20 at SoC 64 is Disconnected. It projects flat
  at 64, and from 12 h it's stopped and gray, still 64 and Disconnected.
- **X5, Empty's state (R34):** at SoC 0, a mean of 0 or -100 is Empty, and
  +100 is Charging. At SoC 1, a mean of 0 is Disconnected.
- **X6, stopping mid-projection (R17):** G at Mon 08:00 is Discharging
  (remaining 6000, SoC 48, mean -200, voltage 2600). At 19:59: SoC 29, 52 W,
  `18 h 1 min left`, muted. At 20:00, exactly 12 h: SoC 29, Discharging,
  stopped, gray, with null watts, time left, and rate per hour. At Tue
  08:00 it's still 29.

### S3: Page states

Each row is what WP17's `Pages` returns. Colors name S1 entries; a page
with one chosen BMS has `name` null, and every main page has `page` 0.
"Live" in the top column means `Live` with the dot named.

**Main page, `Pages.page`:**

| # | Input | dot, top | soc | ring | word, rest, triangle | line2 | foot / action |
|---|---|---|---|---|---|---|---|
| P1 | TRYING, no reading, empty cycle | none, none | `connecting` true; nothing else | none | none | none | none |
| P2 | LIVE, step 1's reading: 2608, -754, SoC 37 | DOT_LIVE, `Live` | `37` white | 37, green | `Discharging` violet, `197 W` white, down | `6 h 7 min left` white | `26.08 V · 7.54 A` |
| P3 | LIVE, step 8's reading: 2740, +2000, SoC 60 | DOT_LIVE, `Live` | `60` | 60, green | `Charging` blue, `548 W`, up | `Full in 2 h 30 min` | `27.40 V · 20.00 A` |
| P4 | LIVE: 2840, +14, SoC 100 | DOT_LIVE, `Live` | `100` | 100, green | `Full` blue, alone | none | `28.40 V · 0.14 A` |
| P5 | LIVE: 2640, 0, SoC 64 | DOT_LIVE, `Live` | `64` | 64, green | `Disconnected` blue-gray, alone | none | `26.40 V · 0.00 A` |
| P6 | LIVE: 2560, -880, remaining 1000, SoC 8 | DOT_LIVE, `Live` | `8` | 8, red | `Discharging`, `225 W`, down | `1 h 8 min left` | `25.60 V · 8.80 A` |
| P7 | TRYING with step 1's reading: 2 replies missed | DOT_TRYING, `Live` | as P2 | as P2 | as P2 | as P2 | as P2 |
| P8 | LOST with step 1's reading: a drop not back after 10 s | DOT_LOST, `Live` | as P2 | as P2 | as P2 | as P2 | as P2 |
| P9 | TRYING, no reading, step 3 | DOT_TRYING, `Updated 2 h ago` | `25` muted | 25, orange muted | violet muted, `197 W` muted, down | `4 h 7 min left` muted | none |
| P10 | LOST, no reading, step 2 | DOT_LOST, `Updated 20 min ago` | `35` white | 35, green full | `Discharging` violet, `197 W` white, down | `5 h 47 min left` white | none |
| P11 | LOST, no reading, step 9 | DOT_LOST, `Updated 8 h ago` | `100` muted | 100, green muted | `Full` blue muted, alone | none | none |
| P12 | LOST, no reading, X2 at 23:00 | DOT_LOST, `Updated 3 h ago` | `0` muted | 0, track only | `Empty` violet muted, alone | none | none |
| P13 | LOST, no reading, step 10 | DOT_LOST, `Last seen 12 h ago` | `100` gray | 100, gray | `Full` gray, alone | none | none |
| P14 | LIVE: 2240, 0, SoC 0, protection bit 1, discharge output off | DOT_LIVE, `Live` | `0` | 0, track only | `Empty` violet, alone | none | `Cell undervoltage` (ALERT, bold) / `Discharge off` (LABEL, bold) |
| P15 | STUCK, no reading, step 2 | DOT_LOST, `Updated 20 min ago` | as P10 | as P10 | as P10 | as P10 | `Bluetooth not responding` (ALERT, bold) / `Restart the watch` (LABEL, bold) |
| P16 | P2 with two chosen BMSes | as P2 | as P2 | as P2 | as P2 | as P2 | as P2; name `JBD-SP16S020-L8S` (LABEL) |

Protection labels, by the lowest set bit: 0 `Cell overvoltage`, 1 `Cell
undervoltage`, 2 `Pack overvoltage`, 3 `Pack undervoltage`, 4 `Charge
overheat`, 5 `Charge too cold`, 6 `Discharge overheat`, 7 `Discharge too
cold`, 8 `Charge overcurrent`, 9 `Discharge overcurrent`, 10 `Short
circuit`, 11 `BMS chip error`, 12 `Outputs locked`. The action names the
switched-off output: `Discharge off`, `Charge off`, or `Outputs off`. With
an output off and no protection bit, the foot is the output in ALERT and
the action is null. A protection or output-off alert outranks STUCK's
lines (D40). A page with no data shows the dot and STUCK's lines as D39
says.

**Details page, `Pages.details`:** the dot and top line as on the main
page; the ring as on the main page; values in the SoC's color.

| # | Input | temperatures | capacity | cycles | balancing | charge, discharge |
|---|---|---|---|---|---|---|
| E1 | LIVE: SoC 80, remaining 10040, nominal 14000, cycles 16, balancing 0, 8 cells, temperatures 357, 334, 337, both outputs on | `35.7 · 33.4 · 33.7 °C` | `100.4 / 140.0 Ah` | `16` | `Off` | `On`, `On` |
| E2 | E1 with balancing bits `0b10100` | as E1 | as E1 | as E1 | `Cells 3, 5` | as E1 |
| E3 | TRYING, no reading | `connecting` true; nothing else | | | | |
| E4 | E1 with temperature -52 and charge off | `-5.2 · 33.4 · 33.7 °C` | as E1 | as E1 | as E1 | `Off`, `On` |
| E5 | E1 with balancing bits `0xFF` | as E1 | as E1 | as E1 | `Cells 1, 2, 3, 4, 5, 6, 7, 8`, count `8 cells`; drawn as `8 cells` (R41) | as E1 |

**BMS list, `Pages.list`:**

| # | Input | rows | empty, empty2 |
|---|---|---|---|
| L1 | No entries, not waited | none | `Searching...` (LABEL), none |
| L2 | `JBD-SP04S034-L4S` -81; `JBD-SP16S020-L8S` -58, current | `JBD-SP16S020-L8S`, `-58 dBm · current`, current; `JBD-SP04S034-L4S`, `-81 dBm` | none |
| L3 | No entries, waited | none | `No BMS found` (white), `Still searching` |

### S4: Glance states

Each row is the `GlanceModel` that `Glances.glance` returns, for the BMS named
`JBD-SP16S020-L8S`.

| # | Input | bar | soc | rate | triangle, line | age |
|---|---|---|---|---|---|---|
| G1 | Step 2 | 35, green full | `35%` white | `-6.0%/h` | down violet, `5 h 47 min left` white | `Updated 20 min ago` |
| G2 | Step 5 | 21, orange muted | `21%` muted | `-2.0%/h` | down violet muted, `10 h 20 min left` muted | `Updated 4 h ago` |
| G3 | 20 min after step 8 | 65, green full | `65%` white | `+16.0%/h` | up blue, `Full in 2 h 10 min` white | `Updated 20 min ago` |
| G4 | Step 9 | 100, green muted | `100%` muted | null | none, `Full` blue muted | `Updated 8 h ago` |
| G5 | X2 at 23:00 | 0, track only | `0%` muted | null | none, `Empty` violet muted | `Updated 3 h ago` |
| G6 | Step 10 | 100, gray | `100%` gray | null | none, `Full` gray | `Last seen 12 h ago` |
| G7 | Nothing chosen | none | none | none | none | none; title null, empty `No BMS yet` |
| G8 | Chosen, empty cycle | none | none | none | none | none; title the name, empty `No data yet` |

### S5: Layout

Positions from the mockup, in mockup pixels on the 454 × 454 screen and the
303 × 164 glance. Font sizes are CSS sizes; token-pressure found that
Roboto line heights are 1.17 times them (`source/UsageGlance.mc`).

| Element | Position and size |
|---|---|
| Ring | center (227, 227), radius 205, stroke 16, round caps, 270° from 135° clockwise, open at the bottom |
| Name | center x, baseline 76, 21 px, semibold |
| Top line | baseline 97, or 110 under a name; 24 px, `Live` 26 px; the dot, radius 7, centered 9 px above the baseline and 14 px left of the text, with the dot and the text centered together on x 227 |
| Connecting | center x, baseline 240, 34 px medium, LABEL |
| SoC | center x, baseline 240, 124 px semibold; `%` 58 px after it |
| Word line | baseline 294, 28 px medium, centered as a whole with the triangle 22 px to its left; triangle 14 px |
| Word alone | center x, baseline 318, 44 px medium |
| Line 2 | center x, baseline 342, 30 px |
| Foot | center x, baseline 392, 23 px |
| Action | center x, baseline 420, 21 px |
| Page dots | x 46, 22 px apart, centered on y 227; current 6 px radius white, others 4 px `0x55555B`; always 2, on the main and Details pages |
| Details | each item a label, 19 px LABEL, centered over a value, 26 px medium, 30 px lower: Temperatures at (227, 150), Capacity at (227, 214), Cycles at (160, 278) and Balancing at (294, 278), Charge at (160, 342) and Discharge at (294, 342); the ring as on the main page |
| List title | `Choose a BMS`, center x, baseline 92, 24 px semibold, LABEL |
| List rows | up to 3, the first at y 120, 90 px apart: a rectangle at x 62, 330 × 80, radius 16, fill ROW, the current row with a 2 px ROW_CURRENT outline; the name at baseline +35, 25 px medium, white; the signal at baseline +64, 20 px, LABEL |
| List empty | center x, baseline 232, 32 px medium; the second line at baseline 268, 22 px, LABEL |
| List hint | `START scans again`, center x, baseline 410, 20 px, LABEL |
| Glance title | x 8, baseline 34, 22 px semibold (the glance rows are scaled by D47) |
| Glance bar | x 8, y 58, 196 × 12, radius 6 |
| Glance SoC | x 218, baseline 72, 32 px semibold |
| Glance rate | x 218, baseline 102, 19 px |
| Glance line | x 28 with a 13 px triangle at x 8, or x 8 without; baseline 116; 23 px |
| Glance age | x 8, baseline 150, 21 px |

### S6: Text formats

- Time left, rounded to the nearest minute: `42 min left` under 1 h;
  `6 h 7 min left` under 24 h, and `13 h left` when the minutes are 0;
  `2 d 3 h left` from 24 h, and `2 d left` when the hours are 0.
- Time to full: `Full in 2 h 30 min`, with the same rules.
- Ages per D11. No clock times: WP15 deletes `Format.clock`.
- Volts and amps with two decimals, amps without a sign: `26.08 V · 7.54 A`.
- Rates with one decimal and a sign: `-6.0%/h`, `+16.0%/h`.
- Temperatures with one decimal, joined by ` · `, then ` °C`:
  `35.7 · 33.4 · 33.7 °C`; below zero, `-5.2`.
- Capacity with one decimal: `100.4 / 140.0 Ah`.
- Balancing: `Off` with no bit set, otherwise `Cells ` and the cell numbers
  joined by `, `: `Cells 3, 5`. Only bits below the cell count count.
  When that is wider than its Details column, the count instead: `8 cells`,
  or `1 cell` (R41).
- Signal: `-58 dBm`; the current row adds ` · current`.
- Percent for the glance and complication: `80%`.

## Work packages

WP1 to WP7 and WP13 are done. The main sequence runs WP14, WP15, WP17,
WP8, WP10, WP11, WP18, and WP12, in that order, then WP19, the external
audit's fixes. Two lanes run beside it:
WP16 from now, and WP9 once WP14 and WP16 are on `v1`. A rework WP deletes the tests its
change makes obsolete in the same commit, and its report names each one;
its gate is `failed=0, errors=0`, not a fixed count.

### WP1: Scaffold and gates

**Done** at `60740f1`, with fix `f38131e`. WP13 and WP18 change its jungles
and manifest.


**Scope:** `manifest.xml`, `monkey.jungle`, `mock.jungle`, `Makefile`,
`.gitignore` additions, `resources/` (strings, the launcher icon, empty
properties), `resources-mock/settings/properties.xml` with `mockScenario`,
`source/App.mc`, a placeholder app view and glance, and one smoke test in
`source-mock/`.

**After:**

- The manifest declares a `watch-app` with ID D15, entry `PowerPressureApp`,
  product `venu3` only, `minApiLevel` 3.2.0, the `BluetoothLowEnergy`
  permission and no other, language `eng`, and the launcher icon.
- The launcher icon is an SVG battery outline with a green fill on black.
- `monkey.jungle` excludes `mock`; `mock.jungle` adds `source-mock` and
  `resources-mock` and excludes `live`, both as in token-pressure.
- The Makefile is token-pressure's, trimmed to `build`, `build-mock`,
  `test`, `sim`, `sim-scenario`, `simulator`, and `screenshot`, with the
  names changed to power-pressure. It keeps the compile macro's warning
  gate, `pipefail`, the test timeout, and the summary checks. Its
  `SIM_STORAGE` glob matches this app's `.prg` names.
- `App.mc` returns a placeholder view and a placeholder `(:glance)` glance,
  and creates nothing in `initialize` (D17).

**Acceptance:** gates 1 to 3 pass; the placeholder app and glance start in
the simulator with `make sim`.

**Tests:** one smoke test, run and passed through `make test`.

### WP2: JBD protocol

**Done** at `4a7cf4f`, with fix `58c67e6`. WP13 extends `Reading`.


**Scope:** `source/Jbd.mc` (the `Jbd` module, `FrameBuffer`, and `Reading`)
and `source-mock/JbdTest.mc`.

**After:** the WP2 building blocks, with:

- `decodeBasic` returns null for a status other than 0, a bad checksum, a
  missing `77`, or a payload shorter than 23 bytes. It reads the length byte
  and ignores payload bytes after the temperatures.
- `FrameBuffer.add` resets on a chunk whose byte 0 is `DD` and whose byte
  2, the status, is 0 (byte 1 is the command), completes at `4 + length + 3` bytes, and drops a frame
  whose length byte would make it longer than 64 bytes.
- `addressFrom` returns null unless the data has exactly 4 bytes.
- The payload layout, big-endian: 0 voltage, 2 current (signed), 4
  remaining, 6 nominal, 8 cycles, 10 production date, 16 protection, 18
  software version, 19 SoC, 20 outputs (bit 0 charge, bit 1 discharge), 21
  cell count, 22 sensor count N, 23 N temperatures.

**Tests, red first:**

- `REQUEST_BASIC` equals `DD A5 03 00 FF FD 77`, and its checksum bytes
  equal `checksum` over `03 00`.
- The protocol document's frame,
  `DD 03 00 1B 17 00 00 00 02 D0 03 E8 00 00 20 78 00 00 00 00 00 00 10 48 03 0F 02 0B 76 0B 82 FB FF 77`,
  decodes to voltage 5888, current 0, remaining 720, nominal 1000, SoC 72,
  protection 0, both outputs on.
- The same frame fed in 20-byte chunks, and in 1-byte chunks, completes
  once, on the last chunk.
- A current of `0xFD0E` decodes as -754.
- A changed checksum byte, status `0x80`, and a missing `77` each give
  null.
- A frame with 6 extra payload bytes after the temperatures, its length and
  checksum adjusted, still decodes.
- `addressFrom(0xBBCC, [0xAA, 0x37, 0xC1, 0xA4]b)` is
  `"A4:C1:37:AA:BB:CC"`; 3 bytes of data give null.

### WP3: BLE link and probe

**Done** at `5e66b57`, with fixes `199ee58`, `3c39611`, `d2c09e2`, and
`42430e1`, and probe v2 at `713001c`. WP13 changes the listener and retires
the probe.


**Scope:** `source/Link.mc` (the typedefs), `source/BleLink.mc` `(:live)`,
`source-probe/` (a probe view and its delegate), `probe.jungle`, the
`probe` Makefile target, the probe's view factory in `App.mc`, the
`probe` exclusion in `monkey.jungle` and `mock.jungle` and the `(:app)`
tag on the app's `getInitialView` (D19), `Links.keeps` and its test in
`source-mock/` (D20), and
`docs/probe.md`, the owner's checklist. This WP may write `docs/probe.md`.

**After:**

- `BleLink` implements `Link` with `Toybox.BluetoothLowEnergy`. It
  registers one profile, service `FF00` with `FF01` and its CCCD and
  `FF02`, once, and holds scan and connect requests until
  `onProfileRegister` reports success. Scanning reports the advertisements
  R13 keeps. For each, it rebuilds the key with `Jbd.addressFrom` from the
  manufacturer data and confirms it with `hasAddress`; an unconfirmed key
  is null. `connect` calls `pairDevice`; `release` stops any scan and calls
  `unpairDevice`.
- The probe build uses `BleLink` and lists on one scrolling screen, with
  seconds since start: each advertisement's name, key, and whether it
  carried manufacturer data and `FF00`; connection events; each
  notification's size; the decoded voltage, current, and SoC; whether a tap
  and START arrive as different events; and the time since the last input.
  It saves the first found `ScanResult` in Storage under a key that starts
  with `probe-`, so the app's own keys never meet it, and on its next
  launch offers to connect to the saved one with no scan.
- `docs/probe.md` gives the owner the steps that answer each question
  below, and what to write down. It names the `.prg` that `make probe`
  writes and how to install it: connect the watch by USB, copy the `.prg`
  into `GARMIN/Apps` with OpenMTP (`/Applications/OpenMTP.app`), and
  disconnect; the watch installs it and empties the folder. The probe
  shares the app's ID, so the real app later installs over it.

The probe answers these questions:

1. Does `pairDevice` on a `ScanResult` saved by an earlier run connect?
2. Does the watch receive the advertised name and the manufacturer data?
3. Do a tap and START reach the app as different events?
4. Does the Venu 3 send an open watch app back to the watch face on its
   own, and after how long?
5. Does the BMS advertise while the phone app is connected to it?
6. Do replies arrive as notifications of 20 bytes or fewer?
7. Does the first request after the BMS has slept for over a minute get an
   answer, or does it need a resend?
8. Is the `Device` in the connection and GATT callbacks the same object as
   the one `pairDevice` returned? And does a write without response call
   back at all?

**Acceptance:** every gate passes, including `make probe`. The probe starts
in the simulator without crashing, though the simulator may show no BLE.
The owner's watch run is a separate step; the orchestrator records its
answers as errata before WP8 starts.

**Tests:** none for `BleLink`, which needs a watch, or for the probe's
classes (D20). `Links.keeps` gets a unit test: a `JBD-` name, FF00 with
no name, both, neither, and a name that only contains `JBD-`.

### WP4: Snapshots, cycles, and estimates

**Done** at `df32618`, with fixes `cae7a10` and `bb498c6`. WP14 adds Empty
and the 12 h stop.


**Scope:** `source/Cycle.mc` and `source-mock/CycleTest.mc`.

**After:** the WP4 building blocks, implementing R1, R3, R9, R17, R18, R19,
R20, R21, R25, D12, D13, and D14:

- `stateOf`: below -50 is Discharging; from -50 to +50 is Full at SoC 99 or
  more and Disconnected below; above +50 is Charging below SoC 99 and Full
  from it.
- `append`: a new cycle on an empty cycle, a gap of more than 12 h, a
  change of state, a discharging snapshot whose remaining capacity exceeds
  the last one's by more than the tolerance, or a charging snapshot whose
  remaining capacity is below the last one's by more than the tolerance;
  otherwise the snapshot joins the cycle.
- `estimate`: null for an empty cycle. A discharging projection that
  reached empty within 12 h of the last snapshot runs out at empty, with
  `runOutAt`, and stays so however late it's read (R17, whichever comes
  first). Otherwise, past 12 h it runs out with the cap. Full and
  Disconnected project flat. Discharging
  projects at the rate and runs out at empty, with `runOutAt` the projected
  time. Charging projects at the rate and becomes Full at the nominal
  capacity (R21). Watts are the rate's size in A times the last voltage in
  V, rounded to whole watts.
- `tierOf`: gray once the estimate has run out; otherwise full color under
  60 min since the last snapshot and muted after (D23).
- `fromArray` rejects anything but an array of 7 numbers with a known state.

**Tests, red first:** each step of S2 as its own test, asserting the cycle's
length and the four "Est." columns; X1 to X4; the 33rd snapshot dropping
the second-oldest; exactly 12 h since the last snapshot still projecting;
`fromArray` on a wrong length, a string field, and state 7; a discharging
cycle with a flat or rising slope falling back to the mean current (D22);
X2 read at Tue 08:01 still `RUN_OUT_EMPTY` at 21:42; a run-out within 60
min gray; a charging projection full within 60 min in full color.

### WP5: Text and colors

**Done** at `6f34eca`, with fix `50ac0ab`. WP15 changes the zones and adds
formats.


**Scope:** `source/Format.mc`, `source/Palette.mc`, and their tests.

**After:** the WP5 building blocks, with the formats in S6 and the colors in
S1.

**Tests, red first:** each format at its boundaries (59 min, 1 h, 13 h 0
min, 23 h 59 min, 24 h); `age` at 0 s, 59 s, 60 s, 60 min, and 24 h; both
clock forms at 00:00, 09:42, and 12:00; `rate` signs and rounding; every S1
cell; zone boundaries at SoC 14, 15, 40, and 41.

### WP6: Page and glance models

**Done** at `78a66cc`, with fix `ac3348d`. WP17 rewrites the models.


**Scope:** `source/Status.mc`, `source/PageModel.mc`,
`source/GlanceModel.mc`, and their tests.

**After:** the WP6 building blocks. `Pages.page` and `Glances.glance` are
pure, and nothing the glance reaches refers to `Reading`, `Status`, or
`Pages`. While live, the SoC and watts come from the reading, the state from
D16, and the time left from the cycle with `live` appended (R4).

**Tests, red first:** one test per row of S3 and S4, asserting every field
the row names.

### WP7: Saved BMSes

**Done** at `da639ae`, with fix `46bf45e`. WP16 reworks the store.


**Scope:** `source/Stored.mc`, `source/BmsStore.mc`, and
`source-mock/BmsStoreTest.mc`.

**After:** the WP7 building blocks, with D6, D17, and D18. `forget` deletes
the `bmses` entry, `scan-<key>`, `cycle-<key>`, and `last` when it pointed
there. `Stored` reads only `bmses`, `last`, and `cycle-<key>`, and never
names a Bluetooth type.

**Tests, red first:** add; a duplicate add; a null-key add matched by
handle; the ninth add refused; rename; forget with and without `last`;
the glance fallback; a corrupt `bmses` or `cycle-<key>` loading as empty;
`BMS <n>` naming. Tests use string handles.

### WP13: Link contract, Details decode, and probe retirement

**Done** at `939a5bb`, with no fixes.

**Scope:** `source/Jbd.mc`, `source/Link.mc`, `source/BleLink.mc`,
`source/App.mc`'s probe `getInitialView`, `source-mock/JbdTest.mc`,
`monkey.jungle`, `mock.jungle`, the `Makefile`'s probe target, and the
deletion of `source-probe/` and `probe.jungle` (D30).

**After:** the WP13 building blocks.

- `decodeBasic` fills D34's fields: the cycle count at payload offset 8;
  the balancing bits from the words at 12 (cells 1 to 16) and 14 (cells 17
  to 32, shifted up 16); the cell count at 21; the N temperatures from 23,
  each `raw - 2731`. A payload shorter than 23 + 2N gives null; bytes after
  the temperatures are ignored (this BMS sends 9).
- `addressFrom` and its tests go.
- `LinkListener` is the WP13 interface. `BleLink` reports
  `onRegistered(status == STATUS_SUCCESS)` from `onProfileRegister`,
  `onScanState(state == SCAN_STATE_SCANNING, status == STATUS_SUCCESS)`
  from `onScanStateChange`, and `onFound(name, rssi, result)` for each
  result `Links.keeps` accepts, with `getRssi()`. `connect` never stops the
  scan. Protected hooks that only the probe used become private or go
  (D21).
- The probe is gone: no `source-probe/`, `probe.jungle`, `probe` target,
  or `(:probe)` code, and the jungles drop `probe` from their exclusions.

**Tests, red first:** the protocol's test vector decodes 2 sensors as 203
and 215 and 15 cells; a frame with balancing words `0x0014` and `0x0001`
decodes `0x00010014`; a raw temperature of 2679 decodes -52; a payload one
byte short of its N temperatures gives null; a 38-byte payload with 3
temperatures and 9 trailing bytes decodes.

**Acceptance:** gates 1 to 3 pass; gate 4 no longer exists.

### WP14: Empty and the 12 h stop

**Done** at `39ba4f2`, with no fixes from its agent. WP17 presents Empty
and stopped words on the page and glance (D36).

**Scope:** `source/Cycle.mc`, `source-mock/CycleTest.mc`, and, only so the
build stays green, the lines of `source/PageModel.mc` and
`source/GlanceModel.mc` that read `runOut` or `runOutAt`, with their tests.

**After:** the WP14 building blocks, implementing R9, R17, R19, R21, R34,
D23, D24, D25, and D32.

- `STATE_EMPTY` is appended to `State`, and `fromArray` accepts it.
- `stateOf`, as R34's table: below -50 is Empty at SoC 0 and Discharging
  above it; from -50 to +50 is Full at SoC 99 or more, Empty at 0, and
  Disconnected between; above +50 is Full at 99 or more and Charging below.
- `estimate`: the elapsed time is capped at 12 h, and `stopped` is true from
  exactly 12 h. Full, Empty, and Disconnected project flat. A discharging
  projection that reaches empty is Empty with SoC 0; a charging one that
  reaches full is Full with SoC 100; both have null watts, time left, and
  rate per hour. A stopped estimate keeps what the projection had at 12 h,
  with null watts, time left, and rate per hour.
- `tierOf`: gray when stopped; otherwise full color under 60 min and muted
  from 60 min.
- In `PageModel.mc` and `GlanceModel.mc`, a stopped estimate shows its
  state word alone in gray with no `at <time>` and no `Projected empty at`
  or `No estimate after 12 h` line; WP17 rewrites both files.

**Tests, red first:** each step of S2 as its own test, with step 10's new
row; X1 to X6; 11 h 59 min since the last snapshot still muted and 12 h
gray; an Empty reached within 60 min in full color; `fromArray` accepting
state 4 and rejecting 5. The tests that asserted `RUN_OUT_EMPTY`,
`runOutAt`, or a run-out line go.

### WP15: Zones, Details formats, and dot colors

**Done** at `fda36d9`, with an orchestrator test for balancing bits 3 and
5 (see the WP15 erratum).

**Scope:** `source/Format.mc`, `source/Palette.mc`, and their tests, and
the zone colors that `source-mock/PageModelTest.mc` and
`source-mock/GlanceModelTest.mc` expect where the new boundaries change
them, with nothing else those tests check.

**After:** the WP15 building blocks, S1, and S6. `Palette.zone` uses the
30% and 10% boundaries, and `Palette.state` gives Empty the Discharging
colors. `Format.clock` and its tests go. `ACTION` and `LIVE_DOT` stay
until WP17 removes their last use.

**Tests, red first:** zone boundaries at SoC 9, 10, 30, and 31; every S1
cell, including Empty's; `temperatures` with one, three, and a negative
value; `capacity` at 100.4 / 140.0 and 0.0 / 140.0; `balancing` with no
bit, bits 3 and 5, and a bit above the cell count; `onOff`; `signal` at -58
and -100; `percent` at 0, 8, and 100.

### WP16: Chosen BMSes

**Done** in the lane `lane/wp16` and cherry-picked onto `v1` as `1ed6f3c`,
with fix `22c02af` (D37).

**Scope:** `source/Stored.mc`, `source/BmsStore.mc`, and
`source-mock/BmsStoreTest.mc`.

**After:** the WP16 building blocks, with D6, D29, and R39. `bmses` is kept
most recently used first; `setCurrent` writes `last` and moves the BMS to
the front; `choose` matches by `equals`, else takes a new counter key, and
at a ninth BMS drops the last one in the list with its `scan-` and
`cycle-` keys. `Stored.glanceSource` returns the current BMS only. `add`,
`forget`, `lastKey`, and `setLast` go, with their tests.

**Tests, red first:** choosing the same handle twice keeps one key and takes
the second name; a ninth choice drops the least recently used and its keys;
`setCurrent` reorders; `keyOf` finds an equal handle and returns null
otherwise; `currentKey` null for a key that isn't saved; `glanceSource` null
with nothing chosen.

### WP17: Page, Details, list, and glance models

**Done** at `e9e2a89`, with fix `35d654f`.

**Scope:** `source/Status.mc`, `source/PageModel.mc`,
`source/GlanceModel.mc`, `source/Palette.mc`'s `ACTION` and `LIVE_DOT`,
and their tests.

**After:** the WP17 building blocks, R14, R16, R24, R27, R31 to R38, D28,
and D36. `Pages.page`, `Pages.details`, `Pages.list`, and `Glances.glance` are
pure, and nothing the glance reaches refers to `Reading`, `Status`, or
`Pages`. While a reading exists, the SoC and watts come from it, the state
from D16, and the time left from the cycle with `live` appended (R4), in
LIVE, TRYING, LOST, and STUCK alike; the dot says which.

**Tests, red first:** one test per row of S3 (P1 to P16, E1 to E4, L1 to L3)
and S4 (G1 to G8), asserting every field the row names; a page from X6 at
20:00 with `Discharging` gray and alone (D36); and a page and a glance from
X2 at exactly 12 h with `Empty` gray and alone; P1's page and E-row
Details under LOST and STUCK (D39); P14's reading under STUCK with the
protection bit cleared, keeping `Discharge off` (D40); and E1 with no
temperatures (D41). The old rows' tests go.

### WP8: Session

**Done** at `bdfecfc`, with fixes `d129a96` and `bfda175`.

**Scope:** `source/BmsSession.mc`, `source-mock/FakeLink.mc` `(:test)`,
a fake clock in the tests, and `source-mock/BmsSessionTest.mc`.

**After:** the WP8 building blocks, running R1, R13, R16, R28 to R30, R32,
R33, R35, R36, D7, D8, and D31.

- `resume` scans. A result whose handle `keyOf` maps to the current key
  connects at once; otherwise, 2 s after the scan started, the most
  recently used chosen BMS heard so far connects (R36). Unchosen results
  are ignored outside the list. The scan stops only after `onConnected`.
- Once connected: enable notifications, then poll `REQUEST_BASIC` every
  5 s, one request at a time, paced as D42 says,
  feeding chunks through a `FrameBuffer`. A reply missing for 3 s is
  resent, until a reply comes or the link reports a disconnect. The mean
  current averages every reading's current.
- Status: LIVE while replies arrive; TRYING while searching or connecting,
  and from the second missed reply in a row; LOST 10 s after trying began
  (D8); STUCK when `onRegistered` or `onScanState` doesn't come within 5 s
  of the request, or comes with `ok` false. A reply returns to LIVE.
- A disconnect keeps the pairing: no release, no new scan; the watch's own
  reconnect calls `onConnected`, which re-enables notifications and resumes
  polling in the same session (D31).
- Going live calls `setCurrent`. Every 60 s while live the session saves the
  cycle with its snapshot appended (D7); `suspend`, `close`, `openList`,
  and choosing another BMS save it and release the link.
- The list: `openList` releases and scans, collecting every result
  `Links.keeps` accepted, merged by `equals`, with its latest RSSI (D35);
  `rescan` clears the rows and scans again; `choose` calls `store.choose`
  with the row's name and handle, closes the list, and connects to that
  handle with the scan still on; `closeList` resumes the search for the
  current BMS. `listWaited` is true 10 s into a scan with no row.

**Tests, red first:** with `FakeLink`, which records calls and lets the
test fire callbacks, and a fake clock: resume, hear the current BMS,
connect, notifications, live; hear only another chosen BMS and switch at
2 s; hear an unchosen one and stay TRYING, then LOST at 10 s; the scan
stopping only after `onConnected`; a reply after one resend; two misses
turning TRYING, then LOST, and a reply turning LIVE; a disconnect and the
watch's reconnect continuing one session; a missing `onScanState` turning
STUCK at 5 s; `suspend` saving and releasing; the 60 s save; `openList`
releasing, rows merged and sorted, `rescan` clearing, `choose` connecting
with the scan on; `listWaited` at 10 s; a protection bit passing through
`reading()`.

### WP9: Mock link and scenarios

**Done** in the lane `lane/wp9` and cherry-picked onto `v1` as `d4c7ed7`,
with fix `2fc48fd`.

**Scope:** `source-mock/MockLink.mc` `(:mock)`, `resources-mock/`
scenarios and `jsonData.xml`, the mock app's link factory, and the
Makefile's scenario list.

**After:** `MockLink` replays the scenario chosen by `mockScenario`: the
BMSes it finds with their RSSI, the frames it answers with as hex strings
(with WP13's Details fields), the delays, the chosen BMSes, and the
snapshots to seed into Storage first. Seeded times are offsets from
launch, such as "20 min ago", so a scenario looks the same on any day.
Scenarios 0 to 15 are S3's P1 to P16, 16 to 19 are E1 to E4, 20 to 22 are
L1 to L3, and 23 to 30 seed Storage for S4's G1 to G8, for the glance.

**Tests, red first:** each scenario file loads and parses; one scenario's
replay hands a listener the found BMS and the frames in order.

### WP10: App views, input, and lifecycle

**Done** at `c32aefb`, with fixes `e87b07b` and `3248ddf`; the owner's watch
test is pending.

**Scope:** `source/BatteryView.mc`, `source/BmsListView.mc`,
`source/BatteryDelegate.mc`, the list's delegate, and the app's timer,
session wiring, and lifecycle in `App.mc`.

**After:** the main and Details pages draw `ScreenModel` and `DetailsModel`
with S5's layout and S1's colors; the list draws `ListModel`. Input follows
R6, R14, and R33: START opens the list from either page; a swipe switches
between the main and Details pages; BACK on Details returns to the main
page, and on the main page closes the app; in the list, a tap on a row
chooses, START rescans, swipes scroll, and BACK returns. Taps on the pages
do nothing; behavior callbacks return false so `onTap` and `onKey` act
(probe question 3). With nothing chosen, the app opens on the list.
`onActive` calls `session.resume()`, or `session.openList()` when the list
is on screen, since `suspend` closes the list; `onInactive` calls
`session.suspend()`, and `onStop` `session.close()` (R28). The timer
follows D3, with `SystemClock` as the session's clock. Only the list
view's drawing calls `listEntries()`, and a tap's row index refers to the
order that draw showed (D43). The live build's `makeLink()`, returning a
`BleLink`, sits in `App.mc` beside WP9's mock one.

**Acceptance:** a screenshot of every S3 scenario, compared by the
orchestrator with the mockup; no text clipped by the round screen. Then the
owner's watch test of the release build, recorded as errata: connecting in
about 1 to 2 s; the list with live signal; `onInactive` firing when the
always-on watch face takes over (R28); the first pairing's system dialog,
with a BMS the watch hasn't paired, not releasing the BMS mid-pairing; a
drop and the watch's reconnect; the red dot with the phone app holding the
BMS.

**Tests:** layout arithmetic without drawing calls gets unit tests.

### WP11: Glance

**Done** at `f5883ab`, with fix `ccbd8dd` and an orchestrator test of a
non-zero dropped decimal.

**Scope:** `source/BatteryGlance.mc` and the glance wiring in `App.mc`;
from the WP11 questions, the deletion of `source/Placeholder.mc` and a new
`source-mock/BatteryGlanceTest.mc`.

**After:** the glance draws a `GlanceModel` from `Stored.glanceSource()`
with S5's layout, inset 17.5% on the right like token-pressure's glance.

**Acceptance:** screenshots of each S4 state, from scenarios 23 to 30; a
scenario seeds Storage only when the app calls `makeLink` (WP9), so each
glance shot runs the app once first. The
glance's peak memory from the simulator's **View Memory**, measured and
reported, below 60 kB.

### WP18: Complication and background service

**Done** at `973bc45`, with fix `41f5be6`.

**Scope:** `source/Complication.mc`, a `(:background)` service delegate,
`resources/` for the complication and its SVG icon, the manifest's
permissions and `minApiLevel`, `(:background)` annotations on the code the
service reaches, the app's publish calls, and their tests.

**After:** R40 and D33. The manifest adds the `Background` and
`ComplicationPublisher` permissions and sets `minApiLevel` 4.2.3. The
resource declares complication 0 per D33. The app publishes
`Complication.value` for the current BMS, with the live snapshot appended,
after every reading. The app registers a temporal event every 15 min; the
service computes the value from `Stored.glanceSource()` and publishes it,
with no Bluetooth (R7).

**Acceptance:** in the simulator, a triggered temporal event publishes the
value, observed through a watch face that subscribes or the simulator's
complication view; the background's peak memory measured and reported.
The SDK doesn't say whether a background service may publish; if it can't,
the report says how it fails, and the glance publishes instead when it
draws, as the owner ruled.

**Tests, red first:** `Complication.value` for S4's G1 (`35%`), G4
(`100%`), G5 (`0%`), and null for G6, G7, and G8.

### WP12: Release and README

**Done** at `846ad82`, with fixes `e970e36` and `1454edf`.

**Scope:** the `sideload` Makefile target, `README.md`, and
`docs/watch-test.md`.

**After:** `make sideload` builds a release `.prg` with `-r` and opens
OpenMTP, as token-pressure's does. The README covers building, installing,
adding the glance, choosing the first BMS, and showing the complication on
Glance Ultra or a Face It face. `docs/watch-test.md` is the owner's
acceptance checklist on the watch, one line per owner ruling that a watch
can show.

**Acceptance:** every gate passes, and `make sideload` produces the release
`.prg`.

### WP19: External audit fixes

**Done** at `835d179`, `fd3eda8`, `3f7d97e`, `a0ae012`, and `d861789`, with
fix `fbb1de5`.

**Scope:** `source/BmsSession.mc`, `source/BatteryView.mc`, the publish
path in `source/App.mc`, `source/Link.mc`, `source/BleLink.mc`,
`source-mock/MockLink.mc`, `source-mock/FakeLink.mc`, `source/Format.mc`,
`Pages.details` and `DetailsModel` in `source/PageModel.mc`, their tests,
and the long-balancing line in `docs/DEFERRED.md`. WP19 lands as five
commits, one per item below and in this order, each with every gate green.

**After:**

1. **Through a fallback, the pages keep the last live BMS (A1, R14).**
   `key()` is the BMS the pages show. `search` sets it to the current BMS,
   `choose` to the chosen one, and the first reading to the BMS that
   answered; a fallback's connect (R36) leaves it. The connection target
   is the session's own. `BatteryView` draws `key()`'s name and data, as
   now.
2. **One snapshot per session on the pages and the complication (A2, D7,
   D28).** `cycle()` returns `key()`'s cycle at session start: its stored
   cycle until this session's first reading, then the cycle `answer`
   loaded. `BatteryView` passes it to `Pages.page` and `Pages.details`,
   which keep appending `live`. `App.publish` appends `live` to it, with
   the name from `Stored.glanceSource()` as now. `save` keeps writing
   `Cycle.append(base, snapshot)`.
3. **A row's name is its latest advertisement's (A3, D35, D43).** Every
   merge in the list takes the advertisement's name, a missing one
   included. A saved BMS is renamed only for a reported name (D18), as
   now, and the row names apply D43's fallbacks.
4. **The link can send only R26's read (A4, D51).** `write(bytes)` becomes
   `requestBasic()` in `Link`, `BleLink`, `MockLink`, and `FakeLink`: each
   sends or records `Jbd.REQUEST_BASIC`, and the session calls it.
   `BleLink`'s write type, callback, and logging stay as they are.
5. **A long balancing list shows its count (R41).**
   `Format.balancingCount` returns `8 cells`, or `1 cell`. `Pages.details`
   sets `balancingCount` beside `balancing`, null when balancing is `Off`,
   and `BatteryView` draws the count when `balancing` is wider than its
   column. The `Cells 1, ...` line leaves `docs/DEFERRED.md`.

**Tests, red first,** each in its item's commit:

1. A is current with 80% stored, B is chosen with 20% stored; `resume`
   hears only B. At 2 s the session connects to B, and the real
   `BatteryView` still draws A's name and `80`; after B's first reading
   it draws B. A tap on B in the list draws B's page at once, before any
   reading: `Connecting...` with no snapshot.
2. On a 100 Ah battery, discharging: the previous session at 80.00 Ah,
   1,200 s before this one; this session at 79.00 Ah at 0 s, 78.00 Ah just
   before the 60 s save, and 79.10 Ah at 65 s. The page reads
   `1 d 7 h left` before and after `close()`. `App.publish` moves to
   `cycle()` too, for one source, with no red test: its value is the SoC
   at the reading's own time, which the earlier snapshots don't change.
3. An unsaved handle advertises `JBD-Old`, then no name: its row reads
   `BMS 1`, and `choose` saves `BMS 1`. A saved BMS that advertises no
   name keeps its saved name.
4. The session's first request and a resend each call `requestBasic` once,
   and `MockLink` answers `requestBasic` as it answered the basic read.
   A test that sends any other command no longer compiles: delete it and
   name it in the report.
5. `balancingCount` for one and eight bits; `Pages.details` for S3's E5;
   the view draws `8 cells` for E5 and `Cells 3, 5` for E2.

The external audit's probes show one way to drive items 1 to 3:
`auditPagesKeepLastLiveBmsUntilFallbackReads`,
`auditAutosaveDoesNotChangeLiveCycle`, and
`auditListUsesLatestNamelessAdvertisement` in
`source-mock/audit/SessionAudit.mc`, with `source-mock/audit/AuditSupport.mc`,
at commit `08e478c`. Read them with `git show 08e478c:<path>`. Port what
helps into this repository's test files and idiom; add no
`source-mock/audit/` folder, and don't port
`auditReadOnlyLinkRejectsWriteCommands`, which item 4 makes impossible to
compile.

**Acceptance:** gates 1 to 3 pass after each commit. For item 5, gate 5:
no scenario balances 8 cells, so edit `resources-mock/scenarios/e2.json`
(E2, scenario 17) to all 8 cells balancing with its checksum recomputed, take
`make shot SCENARIO=17 OUT=bin/shots/wp19-e5.png` after
`make restart-sim`, with a tap on the glance and a swipe up inside
`make hold-sim`, then restore the file byte for byte and leave it out of
the commit.

## Out of scope: ask before touching

- `docs/design.md`, `docs/plan.md`, and `docs/screens.html`.
- The token-pressure repository.
- Any BMS command other than R26's read, and any write to the BMS.
- A background service outside WP18, other devices in the manifest, or a
  permission other than `BluetoothLowEnergy`, and WP18's `Background` and
  `ComplicationPublisher`.
- The gate semantics: the warning check, the test summary checks, and the
  timeout.
- The Storage keys and formats, apart from WP14's new state and WP16's
  ordering of `bmses`.
- The signing key.

## Errata

### 21 October 2026, WP2 review

- **FrameBuffer reset rule, clarified.** "A chunk that starts with `DD`
  followed by a zero status byte" means byte 0 is `DD` and byte 2, the
  status, is 0; byte 1 is the command, `03`. The WP2 entry now says so.
- **Building blocks gain WP2's constructors.** `Reading` has
  `initialize(voltage, current, remaining, nominal, soc, protection,
  chargeOn, dischargeOn)`, in field order; `FrameBuffer` has a no-argument
  `initialize()`. `Jbd` also exposes `isFrame(frame)`, `uint16(bytes, at)`,
  and the constants `START`, `END`, `BASIC`, `OVERHEAD`, and
  `MIN_BASIC_PAYLOAD`, because Monkey C modules can't hold private
  functions. `FrameBuffer.MAX_FRAME` is 64.

### 21 October 2026, WP3 questions

- **Q1, build tags.** The probe build needs `(:live)` code for `BleLink`,
  and `getInitialView` exists in the live and mock builds, so neither tag
  can drop the app's factory there. Ruled: tag the app's `getInitialView`
  `(:app)` and the probe's `(:probe)`, with the jungle exclusions in D19.
  The alternative, an untagged `getInitialView` calling tagged factory
  functions, needs the same new tag plus an indirection. The agent showed
  that the four builds compile this way. Added as D19.
- **Q2, probe tests.** `make test` doesn't compile `source-probe/`.
  Ruled: R13's keep rule becomes `Links.keeps` in `source/Link.mc` with a
  test, and the probe adds no other pure helper. The alternative, adding
  `source-probe` to `mock.jungle`, would put probe code in the mock build.
  Added as D20 and to the building blocks and the WP3 entry.

### 22 October 2026, WP3 review

- **Callbacks from a released device.** Codex found that a late callback
  from a released device could reach the next connection. Nobody knows
  whether a callback's `Device` equals the one `pairDevice` returned, so a
  strict check could stop the app connecting at all. Ruled: the lenient
  policy in D21, the `owns` hook, and probe question 8. WP8 sets the
  strict policy from the answer.
- **Probe writes** wait for `onCharacteristicWrite`. A write with no
  callback after 5 s counts as finished and is logged once per
  connection, because the SDK doesn't say whether writes without response
  call back. Question 8 now asks that too.
- **Accepted after the fact:** `BleLink`'s protected hooks, unpairing
  before a new pair, scan results only while wanted, and `SilentListener`
  (D21). D20 now says that private methods of the probe's classes are
  fine.
- **Probe evidence.** A re-review found that after a timeout, a late
  write callback could complete the wrong write. From a connection's first
  timeout on, callbacks are logged as unattributed and never clear the
  pending write. Completion lines restart when polling resumes, and a
  comparison with nothing paired reads `same device: no pair`. WP3 ended
  at 9.50 from Codex, after `199ee58`, `3c39611`, and `d2c09e2`.
- **Screenshots.** The simulator window's owner name varies between
  launches, so `make screenshot` now accepts both names. This is a Known
  quirk.
- **Interruptions.** A machine restart at 21:08 on 21 October wiped the
  orchestrator's notes in `/tmp`; they now live in
  `~/.cache/power-pressure-orch/`. A shutdown on 22 October stopped the
  WP3 agent with its timeout change written but not committed; the
  orchestrator ran the gates and committed it as `3c39611`.

### 22 October 2026, WP4 questions

- **Q1, a zero or wrong-sign rate.** The append rule lets a discharging
  cycle rise within the tolerance (X3), so its slope can be 0 or
  positive, and time left would divide by it. Ruled: fall back to the
  last snapshot's mean current (D22). The alternative, projecting flat
  like Disconnected, hides a known discharge.
- **Q2, empty before the cap.** The entry checked the 12 h cap before the
  empty run-out, which contradicted R17's "whichever comes first". Ruled
  by R17: a projection that reached empty stays `RUN_OUT_EMPTY` with its
  time. The entry now says so.
- **Q3, tiers within 60 min.** Ruled: a run-out is always gray, and a
  charging projection that reaches full within 60 min stays full color
  until 60 min, then muted (D23). R21's "muted" describes the usual case,
  S2 step 9. This is an orchestrator reading for the owner to check.
- **Choices the agent proposed and the orchestrator accepted** are D24,
  along with constructors in field order for `Snapshot` and `Estimate`.

### 22 October 2026, WP4 review question

- **Division by zero.** The agent measured two crashes that `try` can't
  catch: a stored Discharging snapshot with current 0 gives a rate of 0,
  and a nominal of 0, which `decodeBasic` doesn't reject, divides by
  zero. Both would crash the glance. Ruled: `Cycle.estimate` guards both,
  and `fromArray` rejects a nominal of 0 or less (D25); validating only at
  `fromArray` would miss the live path. D22 also now falls back when the
  slope is smaller than the dead band, because a nearly flat slope gave a
  time left that saturated at 2147483587 s.

### 22 October 2026, WP4 review

- **Opposite-sign stored current.** Codex and the agent found that a
  stored Discharging snapshot with a positive current, or a Charging one
  with a negative current, ran out or filled at once. Ruled: such a flow
  projects flat, like a zero rate (D25). `fromArray` still accepts the
  snapshot, and its stored state is left as it is.
- **Coverage.** The tests gain D12's 599 s and 600 s boundary with a
  slope outside the dead band that differs from the mean current, and
  R25's display at SoC 98 and 99 while discharging.

### 22 October 2026, WP5 review

- **Duration rounding.** The agent rounded once to the minute and then
  dropped the minutes from 24 h, and a time under 30 s read `0 min left`.
  Codex accepted both. The orchestrator ruled otherwise (D26): from 24 h
  the time rounds to the hour, and nothing that's left reads 0 minutes.
- **Edge conventions** the agent settled without asking (D27): Codex
  asked for them to be recorded, along with tests that tell them apart.
- **Overflow.** `seconds + 30` and `utc + tzOffset` overflow near the
  32-bit limit, so both are computed with quotients and remainders.

### 22 October 2026, WP6 questions

- **Q1, center color.** `ScreenModel` has no color for `center`. Ruled:
  the view draws it, and the glance's `empty`, in LABEL, like the top line
  and the joiner (D28).
- **Q2, a saved BMS with no snapshot.** The rows don't cover it. Ruled:
  the center `No data yet`. `No BMS yet` would deny that a BMS is saved,
  and a blank center would look broken. `pages == 0` is the caller's way
  of saying nothing is saved (D28). `No data yet` is new text, for the
  owner to check.
- **Q3, a capped Full or Disconnected.** Ruled by R27: the word alone, in
  gray, with `No estimate after 12 h` (D28).
- **Q4, an output-off foot.** Ruled: every ALERT foot is bold (D28).
- **Q5, `live` outside STATUS_LIVE.** Ruled: append it whenever it isn't
  null (D28). Appending it again doesn't change the estimate, so this
  works however WP8 passes the cycle after a lost connection.
- **The agent's rules from the rows** are accepted: the status picks the
  foot and action, the data picks everything else; while live the tier
  is TIER_LIVE and watts come from the reading; a run-out screen has no
  triangle, ` at ` with the snapshot's clock time, and gray colors.
  Helpers that both models share live in the `(:glance)` `GlanceModel.mc`.

### 22 October 2026, first watch results (owner's partial probe run)

The owner ran the probe out of range and then in range, and sent five
photos. Answers so far:

- **Q3, tap and START: distinct.** START logs `input: select` and then
  `key 4 START`; a tap logs `input: select` and then `tap at x,y`. Both
  raise `onSelect` first, so WP10's delegate returns false from
  `onSelect` and acts in `onTap` and `onKey`.
- **Q1, saved handle: partly answered.** A `ScanResult` survives Storage
  across runs, and `getDeviceName` works on the restored copy. The owner
  reports that START then connected with live updates. The connection
  log lines haven't been photographed yet.
- **Q2, advertisement: name and FF00 yes, manufacturer data no.** 186
  advertisements in about 250 s, all `key none, mfr no, FF00 yes`. R12's
  address key can't be built from what the watch receives. Probe v2 logs
  the raw advertisement and any manufacturer data, and tests whether a
  fresh scan result matches the saved one, before R12 goes back to the
  owner.
- **Bluetooth setup on a later launch:** `profile FF00, status 0`; the
  watch didn't throw Too Many Profiles.
- **Q4, partly:** the probe stayed open 253 s with no input.
- **New: a one-time pairing dialog.** The first `pairDevice` to the BMS
  showed a system prompt ("more info" said the connection is unsecured,
  then "continue"). Later connections didn't show it. D8's 15 s connect
  timeout may expire while the owner reads it, so WP8 must allow for it.
- WP8 waits for the rest of the run, as the owner asked.

### 22 October 2026, WP7 questions

- **Q1 to Q3, counter keys, `BMS <n>`, and duplicate adds.** Ruled as the
  agent recommended (D29). Reusing a counter key after a forget is safe,
  because `forget` deletes that key's handle and cycle.
- **Open, waiting for probe v2's question 9.** With no manufacturer data,
  a rescan of a saved BMS is matched only by `ScanResult.equals`. If
  `equals` fails across scans, every rescan would save a duplicate. How
  BMSes are told apart (R12) goes back to the owner with that answer; the
  matching rule lives in `BmsStore.add`, not in the Storage format.

### 22 October 2026, probe v2 results

The owner ran probe v2 from 11:49 to 13:55. The probe's log file filled,
so these answers come from the log, pulled by USB, not from photos. The
watch keeps about 10 KB of log: past 5 KB it moves the file to `.BAK`,
overwriting the last one. Part of Run 5 was lost that way.

- **Q9, a fresh scan result matches the saved one: yes.** `equals yes,
  isSameDevice yes` in all seven launches that scanned with a saved BMS,
  including after a watch restart. `hasAddress` says yes for the known
  address in both cases, but the probe never asked about a wrong one.
- **Q2, advertisement: confirmed.** The watch receives 25 bytes: flags,
  service `FF00`, and the name `JBD-SP16S020-L8S`. No manufacturer data,
  no state of charge, no current. Every reading needs a connection. The
  BMS advertises about once a second and is found within half a second.
- **Q5, advertising while the phone app is connected: no.** No
  advertisement for 157 s while the phone app held the BMS. Advertising
  resumed within seconds of the phone app leaving the foreground.
- **Q10, connection paths.** Time from `pairDevice` to connected:
  - Scan kept on until connected (hold BACK): 1.1 s. The owner reports
    1 to 2 s on the attempts the log lost.
  - Scan stopped first (START): 4.2, 4.6, 9.2, and 14.8 s.
  - A saved result with no scan: 8.7 s and 28.9 s, and once a hang of
    239 s. After that hang was released, the watch answered no Bluetooth
    request (four scans got no `scan state` callback) until the owner
    restarted the watch. The launch before it, the first after a probe
    that a USB plug ended mid-scan, never got its registration callback.
  - Out of range, a connection never completes on its own. Released after
    30 s, the watch still answered the next request.
- **Q7, first request after idling: needed one resend.** After about
  35 minutes with no current and no connection, the write succeeded but
  the BMS answered only send #2. After activity, every first request was
  answered on send #1.
- **Q6, notification sizes: confirmed.** Every reply is 45 B in
  20+20+5 B, answered in 86 to 266 ms; near the edge of range, up to
  1,487 ms. One unrequested 1-byte notification arrived while polling was
  paused; `FrameBuffer` drops it at the next frame start.
- **Q8, same device: confirmed** on every connection, CCCD, and FF01
  callback. Writes without response call back in 46 to 72 ms, status 0.
- **Dropped connections.** Walking away, the watch reported the
  disconnect 11 to 16 s after the last reply, and reconnected on its own,
  with no input, when the owner came back about 80 s later. The BMS sits
  behind mirrored doors, so the connection drops whenever the owner steps
  aside.
- **Q4, background: the app keeps running.** With the always-on display,
  lowering the wrist brings up the watch face; behind it the probe kept
  polling every 5 s with no gap, and reopening resumed the same run. The
  SDK documents this for the Venu 3 (API 4.2.3): `AppBase.onInactive()`
  runs when the app is "hidden by system and not occupying screen",
  `onActive()` when it's back, and the system may stop an inactive app
  with `onStop(:suspend)`. Whether `onInactive` runs when the watch face
  takes over is documented, not measured.
- **Q3, input order:** the button's behavior runs first and `onKey`
  after it returns false: START logs `select` then `key 4 START`, and
  BACK logs `back` then `key 5 BACK`. Holding BACK reaches `onMenu`.
- **Open for the owner before WP8:** how BMSes are told apart without an
  address (R12), how the app connects (R13), what it does when a
  connection drops or the app leaves the screen, the timeouts (D8), and
  the messages for a BMS held by the phone and for a Bluetooth layer that
  stops answering.

### 22 October 2026, probe rulings, round 1

- **Q1, telling BMSes apart: by the saved scan result (R12).** The owner
  has one battery; a second one was only planning ahead. If a second JBD
  battery matches the first, the owner fixes it then.
- **Q2, connecting: always scan, with the scan on until connected (R13).**
- **Q3, leaving the screen: release the BMS (R28).**
- **Q4, a dropped connection: keep it and show that it's reconnecting
  (R29).**
- **Q5, the phone app holding the BMS: one short message (R31).** The
  owner noted that out of range and held by the phone look the same to the
  watch, so the message shouldn't list causes. The proposed `Move closer,
  or close the BMS app on your phone` is too long for the action line.
- **Q6, Bluetooth not answering: detect it after 5 s (R32).**
- **New, from the owner: closing the app is the only cutoff (R30).** No
  timeout stops the search or the connection; a timeout only shows a
  message, and the owner can close the app or keep waiting. This replaces
  D8's scan and connect timeouts and WP8's `STATUS_LOST` release.

### 22 October 2026, probe rulings, round 2, and a navigation redesign

- **Q8: 10 s** before the page says a BMS wasn't found.
- **Q10: a reply may take 3 s** before a resend; resends continue until a
  reply comes or the connection drops.
- **Q9: no message for a dropped connection.** The values freeze on the
  latest reading, and the `Live` dot changes color (green, then orange,
  then red) instead. The watch face soon takes over an untouched app, and
  R28 releases the BMS then, so a frozen value can't stay on screen long.
- **Q7 and Q11 are replaced by a redesign, from the owner:**
  - START opens a list of the BMSes advertising now, live, with each one's
    name and signal strength. Choosing one switches to it and connects at
    once, since the scan already found it. START in the list scans again;
    BACK returns.
  - The page and the glance show the last BMS that was live. Out of its
    range, if exactly one other BMS the owner has used is in range, the
    app switches to it; with several, to the most recently used.
  - The first launch opens the list, so the owner picks the first BMS.
  - A tap on the page does nothing.
  - Swiping up or down no longer switches BMSes (R14). It moves between
    detail pages, such as temperatures, built now from what the
    basic-information reply holds; cell voltages wait for a later version.
  - The owner asked whether the glance could start the scan, so the app
    opens already connecting. The SDK lists the glance as a context for
    `BluetoothLowEnergy`; whether a scan survives the switch to the app is
    unknown.
- The details, and the design doc, screens, and plan changes they cause,
  go back to the owner before WP8.

### 22 October 2026, redesign rulings

The owner accepted every recommendation:

- **Q12:** the glance stays out of Bluetooth (R5 stands). The glance and
  the app are separate runs, and a result handed over through Storage
  would connect the slow way.
- **Q13:** the top line's dot carries the connection: green while readings
  arrive, orange while trying (searching, connecting, or 2 replies
  missed, with the values frozen), red when the BMS isn't found within
  10 s. The app keeps searching. The bottom line shows voltage and current
  only from a live session. `Bluetooth not responding` / `Restart the
  watch` is the only text message.
- **Q14:** START opens a list of the BMSes advertising now, strongest
  first, each with its name and its signal in dBm, live, with the current
  BMS marked. Choosing one returns to the main page and connects. START in
  the list clears it and scans again. With nothing in 10 s it reads `No
  BMS found` and keeps scanning.
- **Q15:** the app switches only among BMSes the owner has chosen. It
  connects to the current one as soon as it's heard; if it isn't heard
  within 2 s and other chosen ones are, it switches to the most recently
  used of those.
- **Q16:** one `Details` page, a swipe up from the main page, shows what
  the basic-information reply holds beyond the main page: the
  temperatures, the cycle count, the capacity, the two switches, and the
  balancing cells. Cell voltages need a second request and wait for
  version 2. The page dots count these pages.
- **Q17:** no `Forget` in version 1 (R15 goes). The app keeps up to 8
  chosen BMSes and drops the least recently used for a ninth.
- Next: the design doc and the screens are revised for the owner's review;
  the plan's register, spec tables, and work packages follow once the
  screens are approved.

### 22 October 2026, owner's review of the revised screens

- **Pending screens are one screen.** The Details page before its first
  reading and the main page of a BMS with no data yet both show
  `Connecting...` and hide everything else.
- **A run-out at empty isn't a gray 12%.** The owner noted that a
  projection that ran out reached empty or full, so showing the last known
  12% with `Discharging at 20:00` and `Projected empty at 21:42` is
  useless: reaching empty already implies the direction and the time.
- **New state, `Empty`, mirroring `Full`.** With the mains off, the BMS
  cuts off at about 2.8 V a cell and reports 0%, with no current. The
  screen mirrors `Full`: `0%` and the word alone. A discharging projection
  that reaches empty shows `Empty`, as a charging one that reaches full
  shows `Full` (R21).
- Open, put to the owner with the revised screens: what the gray screen
  shows 12 h after the last snapshot, Empty's thresholds, and its color.

### 22 October 2026, Empty, the 12 h stop, zones, and a complication

- **Q18:** at 12 h the projection stops where it was and turns gray, with
  the state word alone.
- **Q19:** `Empty` is 0% while not charging; charging at 0% stays
  `Charging`.
- **Q20:** `Empty` is violet, the discharging color.
- **New zones, from the owner (replaces R10):** the ring is red below 10%,
  orange from 10% to 30%, and green above 30%.
- **New, from the owner: a complication that publishes the SoC,** so a
  watch face can show it. The SDK supports it on the Venu 3 (API 4.2.0):
  a device app may publish up to four complications, with the
  `ComplicationPublisher` permission and a `complications` resource. Only
  watch faces and Face It can show them. How the value stays current
  between app opens, and what it shows after 12 h, go back to the owner.

### 22 October 2026, complication rulings

- **Q21:** a background service woken every 15 min republishes the
  projected SoC from Storage, with no Bluetooth. R7 changes for this only:
  no background Bluetooth. The SDK doesn't say whether a background
  service may publish complications, so the first build checks it; if it
  can't, the complication updates only when the app or glance runs.
- **Q22:** from 12 h after the last snapshot, the complication publishes
  no value.
- **Q23:** the owner plans to use the store face Glance Ultra
  (MobileDriveway, `1bed8f69-2e34-46e4-9786-3166fa3c6ab2`), and Face It
  for testing. Its store page lists the Venu 3 and, since version 1.31,
  shows any third-party complication through a `Custom Complication`
  setting, with the value "shown as is". So the app publishes a short
  string, such as `80%`, rather than a number and a unit.

### 22 October 2026, the plan follows the redesign

The owner approved the revised design and screens. The orchestrator
rewrote the plan to match, in place:

- **Register:** R6, R7, R9 to R11, R14, R15, R17, R19, R24, R27, R31, and
  R32 now state the redesign; R33 to R40 are new. D1, D6, D8, D10, D17,
  D19 to D21, and D23 to D29 changed; D30 to D35 are new: the probe's
  retirement, a session spanning a restored drop, the 12 h boundary, the
  complication's details, the Details fields, and the list's rows.
- **Building blocks:** the Link listener, `Reading`, `State`, `Estimate`,
  `Format`, `Palette`, `Status`, the page, Details, list, and glance
  models, the store, the session, and the complication, each marked with
  the WP that brings it in.
- **Spec tables:** S1's zones and new colors; S2's step 10, X2, and X4
  recomputed by script under the new rules, with X5 and X6 added; S3
  rewritten with the main page, Details, and list rows; S4 recomputed;
  S5 and S6 extended.
- **Work packages:** WP1 to WP7 are marked done. WP13 to WP17 rework the
  built code before the session; WP8 to WP11 are rewritten; WP18 adds the
  complication. The order is WP13, WP14, WP15, WP16, WP17, WP8, WP9, WP10,
  WP11, WP18, WP12.

### 22 October 2026, WP13 questions

- **Q1, the 12-argument `Reading` breaks `PageModelTest.mc`.** Ruled: WP13
  extends `initialize` as the building block says, and adds the four new
  arguments (`0, 0, 0, [] as Array<Number>`) to the five calls in
  `source-mock/PageModelTest.mc`, changing nothing those tests check. That
  file is in WP13's scope for this edit only.
- **Q2, the strict `owns` check.** Ruled by D21: WP13 makes `owns` private
  and checks it in `onConnectedStateChanged`, `onDescriptorWrite` (through
  the descriptor's characteristic's service's device), and
  `onCharacteristicChanged`, keeping the `connected` check. Probe question 8
  answered that the device is the same object every time, which replaces
  the WP3 review's "WP8 sets the strict policy".

### 22 October 2026, WP13 landed

- **WP13 landed at `939a5bb`** with no fixes: the orchestrator's review and
  the Codex review found nothing to change. `make test` passes 137 tests.
- **Registration order.** `BleLink` starts a held scan and a held connect
  before it calls `onRegistered(true)`, and reports every scan-state change
  through `onScanState`, wanted or not. WP8 builds on this order, so the
  BleLink building block now states it. WP8 keeps registration and scan
  confirmation apart for R32.

### 22 October 2026, lanes, review overlap, and WP15's tests

- **Lanes (owner).** WP16 and WP9 run beside the main sequence, each in its
  own worktree and branch, because their files and APIs are apart from the
  main-sequence WPs they overlap. WP16 starts now; WP9 starts once WP14 and
  WP16 are on `v1`, because its Empty scenarios seed state 4 and its
  Storage seeds use WP16's format. The orchestrator cherry-picks a lane's
  commit onto `v1` only between main-sequence WPs, then reruns gates 1 to
  3 on `v1`, since neither agent built the combined tree. The Protocol's
  branch rule and Environment now name the lanes.
- **The shared simulator (owner: lanes must not collide on it).** Every
  make target that drives the simulator holds a lock in `/tmp`, so
  checkouts take turns. `make shot` replaces `make sim` plus
  `make screenshot`, which can't be chained because `monkeydo` doesn't
  return while the app runs (measured: still running after 20 s).
  `make restart-sim` replaces `pkill -x simulator`, and `make hold-sim`
  holds the lock across several steps. Agents never drive the simulator
  outside these targets.
- **Review overlap (owner).** The next main-sequence WP may start while
  Codex reviews the previous one. Codex reads the reviewed commit with
  `git show`, and fixups wait for the running agent's commit.
- **WP15's tests (owner).** WP15's new zones change ring and bar colors
  that `PageModelTest` and `GlanceModelTest` expect: SoC 37 and 35 from
  orange to green and SoC 12 from red to orange on the page, and SoC 35
  from orange to green on the glance. WP15 may update those expected
  colors, and only those, as WP13 was allowed to with `Reading`.
- **The order.** The main sequence is WP14, WP15, WP17, WP8, WP10, WP11,
  WP18, and WP12; WP8 waits for WP16 and WP10 for WP9.

### 22 October 2026, WP14's stopped word

- **WP14 deviation 4, a stopped word that isn't Full, Empty, or
  Disconnected.** WP14 read R17's "the state word alone" as R27's set, so
  a stopped `Discharging` page has `alone` false, with no watts and no line
  2. Ruled as D36: every stopped word stands alone, larger and centered.
  R19 and R34 use "the word alone" for R27's layout, and the gray `Full`
  screen the owner approved is drawn that way. WP17 implements and tests it
  with X6; WP14's code stands until WP17 rewrites the page model.

### 22 October 2026, WP16's choices

- **WP16 asked for rulings on four choices; both reviews accept them** (D37):
  a new BMS goes last and only `setCurrent` reorders, since D29 counts use
  as going live; `setCurrent` with an unsaved key changes nothing; the drop
  trims a list longer than 8; and re-choosing an equal handle keeps the
  saved one (R12, R13).
- **Fixup.** The drop deleted the dropped BMS's handle and cycle but left
  `last`, so a Storage state where `last` named the dropped BMS, or a key
  no longer saved, would make the new BMS current when it reused that key,
  without going live. The fix clears `last` in both cases. Tests: the drop
  and an orphaned `last`; a list longer than 8; and `glanceSource` with a
  current BMS that isn't first.

### 22 October 2026, WP15 landed

- **WP15 landed at `fda36d9`.** Codex found no correctness defect.
- **Capacity rounding (D38).** WP15 rounded capacity half up without
  asking, as S6 gives only one decimal. Accepted and recorded as D38.
- **Balancing bits 3 and 5.** WP15 read the entry's "bits 3 and 5" as S6's
  `Cells 3, 5`, which under D34 is bits 2 and 4. That's right for S6; the
  orchestrator adds the literal case, `0x28` reading `Cells 4, 6`, after
  WP17 commits.
- **The 32-cell cap.** Accepted: D34 numbers cells 1 to 32, and a shift of
  32 or more would wrap.

### 22 October 2026, WP17 questions

- **Q1, a page with no data under LOST or STUCK.** R38 says such a page
  shows only `Connecting...`, but R32 exists so that a stuck Bluetooth
  layer tells the owner to restart the watch, and the errata show it can
  stick right at launch. Ruled D39: TRYING adds nothing (P1); LOST and
  STUCK add the red dot on both pages, as the Details page's dot follows
  the main page's; STUCK adds its two lines on the main page only. The dot
  stands alone where the top line would be. Listed for the owner.
- **Q2, an output off with no protection bit, under STUCK.** R16 treats a
  protection bit and a switched-off output alike, so ruled D40: either
  outranks STUCK's lines.
- **Q3, no temperature sensors.** Ruled D41: `temperatures` is null and the
  view leaves the line out. A bare ` °C` would look broken.

### 22 October 2026, WP17 and WP9 reviews, WP8 questions

- **WP17** landed at `e9e2a89`. Codex found that a frozen reading's time
  left kept counting down to `now`, which the 10 to 20 s offsets in P7 and
  P8's tests hid. Fixed in a side lane by evaluating the estimate at the
  snapshot's time while a reading shows, then cherry-picked as `35d654f`.
- **WP9** landed from its lane as `d4c7ed7`. Its unasked range check on
  `SCENARIO` in the Makefile is accepted: it fails closed before Storage
  is deleted. Its replay tests don't check the scan confirmations, the
  order of `onRegistered` after a held scan and connect, or what `release`
  cancels, and one comment says registration can't arrive after `release`;
  both go back to WP9 as a fixup. The timed replay is first exercised by
  WP10's screenshots. A glance scenario seeds Storage only when the app
  runs, so WP11's shots run the app first.
- **WP8 Q1, poll pacing.** The entry said each request goes from the
  previous write's callback, but `LinkListener` has none. Ruled D42, the
  agent's answer A, in scope; the entry and the GATT quirk now say so.
- **WP8 Q2, a nameless, unsaved list row.** Ruled D43, answer A: the row
  shows `BMS <n>` by D29's rule, and `choose` saves what the row showed.
- **WP8 Q3, redraws.** Ruled D44, answer B: `tick` returns true on a change
  and at each UTC minute turnover.
- **WP8's own choices, accepted:** `key()` is the BMS the session is for,
  from the moment a connect starts; `setCurrent` runs on a session's
  first reading only (D37); STUCK holds until a reply; the scan-state
  deadline waits for the latest requested state, from when the request
  reaches the watch; one connect per search; `choose(row)` indexes the
  order the last `listEntries()` returned; the live `Clock` is WP10's.

### 22 October 2026, WP8 landed and its notes for WP10

- **WP8 landed at `bdfecfc`**; the Codex review is running. WP9's test
  fixup landed as `2fc48fd`; a scan-state confirmation already pending at
  `release()` still arrives, as with `BleLink`. `make test` passes 204
  tests.
- **Two of WP8's notes are WP10's rules**, now in its entry: `onActive`
  calls `openList` instead of `resume` when the list is on screen, because
  `suspend` closes the list; and only the list view's drawing calls
  `listEntries()`, so a tap indexes the order that was drawn. WP10 also
  constructs WP8's `SystemClock` and adds the live `makeLink()`.

### 22 October 2026, WP8 review

- **The scan-state deadline (R32), settled with Codex.** Each scan-state
  request starts its own 5 s wait. A confirmation, ok, of the latest
  requested state ends every wait; one of an earlier state ends the oldest
  wait, so the deadline moves to the next request. STUCK comes when the
  oldest wait still open reaches 5 s. Resetting at every request would let
  quick suspend and resume postpone STUCK forever; keeping the first
  request's time after it was answered would flag a watch that answers
  each request within 5 s. This replaces the WP8 erratum's "waits only for
  the latest requested state".
- **Fixup for WP8:** a failed confirmation ends its wait, so a later reply
  that clears STUCK isn't followed by a second STUCK; START re-requests a
  scan whose start failed; the list's `current` comes from
  `store.currentKey()`, not the BMS being connected to; a saved BMS whose
  advertisement reports a different, non-null name is renamed, keeping
  its place (D18); and tests cover 60 s saves across regular 5 s replies,
  distinct advertised and stored handles (R13), and timer values across
  the signed rollover.
- **`SystemClock` in WP8, accepted.** The live build can't compile the
  session's clock calls without a class that defines them; WP10
  constructs it.

### 22 October 2026, WP8 scan confirmations, second round

- **A confirmation counts only for a request of its own state.** Codex's
  review of WP8's fixup found that `release()` asks the watch to stop
  scanning even when the scan is already off, and the session doesn't
  record that request, so its confirmation could end the wait of the next
  start. The deadline rule is refined: an ok confirmation of a state ends
  the oldest open wait for that state and every older wait; with no open
  wait for that state it ends nothing. A confirmation of the latest
  requested state still ends every wait.
- **A failure ends every wait.** What `scanning` the watch reports on a
  failed change isn't measured, so the session doesn't depend on it: a
  failed confirmation sets STUCK, ends every open wait, and marks the scan
  to be requested again. A reply then clears STUCK for good.

### 22 October 2026, WP10 review

- **WP10 landed at `c32aefb`.** All 23 S3 screenshots match their rows and
  the approved mockup; the orchestrator compared them in the browser pane.
  WP8's fixups landed on top as `d129a96` and `bfda175`; `make test`
  passes 230 tests.
- **Fixup for WP10 (Codex and orchestrator agree):** a tap in the list
  hit-tests the rows as last drawn, not a scroll position not yet drawn
  (D43); a swipe up or down on either page switches to the other page, as
  R14 and the design's input table say; and the Details page's paired
  values (Cycles and Balancing, Charge and Discharge) are bounded by their
  column as well as the ring, so a long balancing list can't run into the
  cycle count.
- **Accepted as drawn:** medium weight below about 30 px (D45), and BACK
  handled in `onBack` (D46).

### 22 October 2026, WP11 questions

- **Q1, S5's glance layout doesn't fit the 17.5% inset.** In the
  simulator, S5 as written hides the SoC column under the round edge, and
  squeezing only its x positions makes the rate run into the line. Ruled
  D47: x positions, widths, and font sizes scale by 0.825 with the
  baselines kept; nothing overlaps or touches the edge. The owner checks
  the margins on the watch, which draws the glance mid-screen.
- **Q2, `empty`'s place.** Ruled D48: the line's place.
- **Q3, the title's color.** Ruled D49: LABEL.
- **Q4, `Placeholder.mc`.** Its view has had no caller since WP10, and its
  glance has none after WP11, while it costs glance memory: WP11 deletes
  it, and the WP10 DEFERRED line about it goes.
- **Q5, glance tests.** WP11 adds `source-mock/BatteryGlanceTest.mc` for
  the layout arithmetic and a draw of each S4 model off screen.

### 22 October 2026, WP11 review

- **WP11 landed at `f5883ab`.** The orchestrator compared G1 to G8 with
  S4 field by field; all match. Peak glance memory 18.1 of 59.8 kB with a
  2-snapshot cycle.
- **Fixup (Codex and orchestrator agree), in a side lane while WP18 holds
  the main checkout:** the rate fits its space by D50, with a test of a
  three-digit rate; and the glance tests check the layout values the
  glance draws with and what it draws after `onShow`, not literals and a
  separately built model.

### 22 October 2026, WP18 question

- **Q1, the complication's labels.** monkeyc rejects literal `longLabel`
  and `shortLabel` attributes and requires `@Strings` references. Ruled:
  `ComplicationLong` (`Battery SoC`) and `ComplicationShort` (`BATT`) go
  in `resources/strings/strings.xml` beside `AppName`, and D5 now names
  them. The system shows them in the complication picker and Face It;
  the app never draws them.
- **Format reaches the background.** `Complication.value` uses
  `Format.percent`, so `Format.mc` takes `(:background)` with Cycle and
  Stored, under the entry's "code the service reaches".
- **A background service can publish** (WP18's scratch run): a simulated
  temporal event published `35%` for G1, seen in the simulator's
  Complications view, so the glance fallback isn't needed.

### 22 October 2026, WP18 review

- **WP18 landed at `973bc45`.** In the simulator a background event
  published `35%` with no reading, the live app published `37%`, and a
  stopped estimate published null (`--`); the background peaked at 13,272
  of 61,248 bytes.
- **Fixup (Codex and orchestrator agree), in a side lane while WP12 holds
  the main checkout:** the app publishes only on its tick, so a reading
  that arrives just before `onInactive`, `onStop`, or `openList` ends the
  session is never published, and a face keeps the last BMS's value until
  the next background event (R40). The app publishes any unpublished
  reading before it ends a session.

### 22 October 2026, WP12 review and all WPs landed

- **WP12 landed at `846ad82`.** Codex found checklist lines that
  contradicted D39, D40, R14, R18, R34, D36, and D12, and a Glance Ultra
  setup missing the custom-complication step; WP12 fixed them in
  `e970e36`, and the orchestrator corrected the last two wordings in
  `1454edf`.
- **Every WP has landed.** `make test` passes 252 tests. Still open: the
  owner's watch test (a release built from `41f5be6` is in `bin/release/`
  and `bin/watch-test/`), the owner's answer on a count for a long
  balancing list, and stages 4 to 7 (comment cleanup, external audit,
  triage, finish).

### 22 October 2026, comment cleanup (stage 4)

- **The sweep landed as `56e0f23` and `471d06e`.** Comments that only
  restated a ruling were cut to its ID; narration, field examples,
  banners, and change-relative wording went. External constraints,
  deviation markers, cross-file invariants, and one-line docs stayed. 33
  tests were added to pin behavior that comments had described, each
  shown to fail under a targeted mutation; `make test` passes 285 tests.
  With `//` comments stripped, no file under `source/` changed.
- **A false test comment.** One said the first launch with a current BMS
  saved opens straight on the list. R33 opens the list only when nothing
  is chosen, and the code does that, so the comment was wrong and is gone.
- **A rationale the code no longer states:** the glance has no state word,
  so its line carries the word wherever the page's word stands alone
  (R27, D36). The glance tests for stopped and standalone states pin it.
- **The external audit's prompt** is `docs/audit-prompt.md`.

### 22 October 2026, external audit (stage 5)

- **The audit ran on `codex/v1-audit-1`** from `dabbde2` (Codex
  `gpt-6.1-sol`); its report and probes are commit `08e478c` there, in
  `audit/report.md` and `source-mock/audit/`. All 285 existing tests
  pass with its probes; 4 probes fail on purpose, one per finding:
  - **A1, major:** the pages switch to the BMS a fallback connects to
    (R36) before it is live, though R14 shows the last BMS that was live
    and D37 changes the current BMS only on a reading. `BatteryView`
    draws `session.key()`, the connection target.
  - **A2, major:** after the 60 s save (D7), the page reloads the saved
    cycle, which already holds the session's provisional snapshot, and
    `Pages.page` appends the session again, so two snapshots of one
    session (against R1) can trigger the bounce rule (D13) and drop the
    history; the estimate changes when the session closes.
  - **A3, minor:** a row whose latest advertisement has no name keeps an
    earlier advertised name, against D43.
  - **A4, minor:** `Link.write` accepts any bytes, so a write-mode command
    compiles and reaches FF02; R26 allows only the basic read.
- **Triage is stage 6**, after the owner compacts the conversation.

### 24 October 2026, audit triage (stage 6)

The owner accepted every finding and every proposal below. WP19 fixes
them, one commit each, with the balancing count.

- **A1 is a bug from an accepted choice.** WP8's accepted choice made
  `key()` the BMS the session is for "from the moment a connect starts",
  and WP10 drew the pages from it, so a fallback (R36) showed before it
  was live, against R14. That choice is amended. `key()` is now the BMS
  the pages show: the current BMS while searching and through a
  fallback's connect, the BMS a tap chose (R33), and the BMS that answered
  from its first reading. R14 says so. The audit's fix as written, to draw
  the stored current BMS until any target's first reading, would also
  have delayed a tap's page, against R33, so the session tracks the shown
  BMS instead.
- **A2 is a bug in what the plan left unsaid.** D7 saves the cycle at
  session start with the session appended, and D28 appends `live` on the
  pages; neither said which cycle the pages get. The view and
  `App.publish` both read the saved cycle, which holds the session after
  60 s, and appended it again. On the pages that can drop the history
  (D13); the complication's value, the SoC at the reading's own time,
  doesn't change, so its path moves only for one source. D7 and D28 now
  name the cycle at session start, `BmsSession.cycle()`.
  The audit proposed handing the models the full cycle and removing their
  append; that amends D28 and rewrites the models' tests for the same
  result, so the models keep their append.
- **A3 is a local bug,** fixed as the audit proposed. D35 now says the
  latest name counts, a missing one included. Probe v2 found the owner's
  BMS sends its name in every advertisement, so a row that alternates
  between its name and `BMS <n>` stays theoretical.
- **A4 is a design gap,** fixed as the audit proposed, and recorded as
  D51. It changes `BleLink`, so the release build needs a short watch
  check: open the app and see `Live`.
- **R41, the balancing count.** The owner answered the open question:
  a balancing list too wide for its column shows the count, such as
  `8 cells`. S3 gains E5 and S6 the count's format.
- **Watch test.** Until WP19 lands, A2 can show on the watch as time left
  jumping about a minute into a session; it isn't a new bug.

### 24 October 2026, WP19 landed

- **WP19 landed** as five commits, `835d179` to `d861789`, one per item;
  each failing test failed first, and `make test` passes 290 tests. The
  Codex review scored it 9.75 with one nit: the session's comment said
  the shown and target BMS differ only during a fallback, though they
  also differ while searching and after a session ends. The orchestrator
  corrected it in `fbb1de5`, with a test comment that claimed, unmeasured,
  that `Dc` can't be extended.
- **Tests that changed with the rulings:** the two fallback tests now
  expect `key()` to stay on the current BMS through the fallback's
  connect (R14). `mockReplayAnswersOnlyTheBasicRequest` is gone: with
  `requestBasic()` (D51), no test can send another command.
- **`App.publish` reads `cycle()`** with no failing test first, as the
  triage expected.
- **The release** in `bin/release/` is rebuilt from `fbb1de5` (47,580 B,
  no warnings). Because `BleLink` changed, the owner's watch check is to
  open the app and see `Live`. `docs/watch-test.md` gains R41 and the
  fallback's page rule (R14).
