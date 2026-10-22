# Power Pressure v1 implementation plan

This plan turns [design.md](design.md) into twelve work packages (WPs). Each
WP is one agent, one commit, and one review round. The orchestrator owns
this file, the design doc, and the screens; agents don't edit them.

An agent's prompt holds this plan's Protocol, Conventions register,
Environment, Building blocks, the Spec tables its entry cites, and its WP
entry, pasted exactly. Everything an agent needs is in that slice; agents
don't read `docs/`.

## Protocol

- **One WP per agent.** A fresh agent gets one WP. Where its entry and the
  register disagree, it stops and asks.
- **Branch `v1` only.** The agent works in the repository on the branch
  named in [Environment](#environment). Its first actions are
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
- **Commit:** every gate green, exactly one commit, local only, history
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
and R28 to R32 from the probe results on 22 October 2026.

| # | Ruling |
|---|---|
| R1 | One snapshot per BLE session: the last reading's time, remaining capacity, nominal capacity, SoC, and voltage, plus the session's mean current. |
| R3 | The dead band is ±0.5 A on the session's mean current. |
| R4 | While live, SoC and watts come from the latest reading; the time left comes from the cycle's rate with the session's snapshot so far included, never from the instantaneous current. |
| R5 | The glance never uses BLE. |
| R6 | Tapping the screen reconnects to this page's BMS when it isn't live. START scans for 10 s. |
| R7 | No background service. |
| R8 | The bottom line shows voltage and current only while live. |
| R9 | Colors are full under 60 min since the last snapshot, muted from then until the projection runs out, and gray after. A gap of more than 12 h between snapshots starts a new cycle. |
| R10 | Ring zones by displayed SoC: green above 40%, orange from 15% to 40%, red below 15%. |
| R11 | Only the state word and its triangle carry a state color: blue for `Charging` and `Full`, violet for `Discharging`, blue-gray for `Disconnected`. Watts and other numbers are white, muted, or gray by freshness. |
| R12 | The watch never receives a BMS's address, so a saved BMS is keyed by a counter (D29) and matched by its saved `ScanResult`: a scan result that `equals` the saved one is the same BMS. Screens show the name. With only one battery in range, it's unproven that a second JBD battery wouldn't match; the owner fixes that if it happens. |
| R13 | Discovery keeps advertisements that list service `FF00` or whose name starts with `JBD-`, and saves each one's `ScanResult`. Connecting always scans first: the app takes the scan result that matches the page's BMS (R12) and calls `pairDevice` on it with the scan still running, then stops the scan once connected. It never calls `pairDevice` on a stored result. |
| R14 | One page per saved BMS; swipe up or down to switch; the name on top only when more than one is saved; only the visible page's BMS connects. |
| R15 | Holding BACK opens a menu with `Forget this BMS`, which deletes its saved device and its cycle. |
| R16 | While live, an active protection bit or a switched-off output replaces voltage and current on the bottom line, in red. Estimates never show it. |
| R17 | A projection runs out when it reaches empty while discharging, or 12 h after the last snapshot, whichever comes first. The gray screen keeps the last known values and adds `Projected empty at <time>` or `No estimate after 12 h`. |
| R18 | SoC of 99% or more without discharging is Full: `100%` and the word `Full`, no watts, no time left. Discharging stays Discharging even at 100%. |
| R19 | SoC below 99% with a mean current within the dead band is Disconnected: the word alone, no watts, no time left. |
| R20 | Any change of state among Charging, Discharging, Full, and Disconnected starts a new cycle. |
| R21 | A charging projection that reaches full shows Full, muted, until 12 h after the snapshot. |
| R22 | Estimates carry no `~`, and the power line never says `avg`. Estimates look like readings apart from their colors and the `Live` mark. |
| R23 | The ring shows the SoC zone, not the direction. |
| R24 | The glance shows the BMS last viewed in the app, titled with its name. Under the SoC it shows the rate in percent per hour, smaller and gray, such as `-6.0%/h`; the rate is hidden for Full, Disconnected, and a run-out projection. |
| R25 | A displayed SoC of 99% or more reads `100%`. |
| R26 | The app is read-only. The only command it sends is `DD A5 03 00 FF FD 77`. |
| R27 | `Full` and `Disconnected` stand alone on their line, larger and centered. |
| R28 | When the app leaves the screen (`AppBase.onInactive`) or closes, it releases the BMS. Coming back (`onActive`) scans and reconnects. |
| R29 | A dropped connection keeps its pairing: the page keeps the last reading and shows that it's reconnecting, and the watch reconnects on its own when the BMS is back in range. |
| R30 | Closing the app is the only cutoff. No timeout ends a search, a connection attempt, or a reconnect; timeouts only decide when a message appears, and the app keeps trying underneath. |
| R31 | Messages are short and don't list causes: one `not found` message covers a BMS out of range and one held by the phone app. |
| R32 | If the watch doesn't answer a Bluetooth request within 5 s, the page says that Bluetooth isn't responding and to restart the watch. |

### Orchestrator defaults

Chosen by the orchestrator, not the owner, and listed for the owner at each
review.

| # | Default |
|---|---|
| D1 | The name Power Pressure; a battery-outline icon with a green fill on black; time left as in [S6](#s6-text-formats); a snapshot from one complete reading; `No BMS found` over `Press START to scan` when a scan finds nothing; START while live ends the session, saves it, scans, and reconnects; at most 8 BMSes, in the order found; the glance falls back to the first saved BMS; names too long for their line end in `...`. |
| D2 | Readings and snapshots hold the BMS's integer units: voltage in 10 mV, current in 10 mA (positive while charging), capacity in 10 mAh, time in UTC seconds. Conversion to V, A, W, and % happens only for display. |
| D3 | Pure functions take the time as a parameter. The session reads time from an injected `Clock`. One app `Timer` at 1 s calls `session.tick()` and requests redraws. |
| D4 | The BLE link is an interface typedef with three implementations: `BleLink` `(:live)`, `MockLink` `(:mock)`, and `FakeLink` `(:test)`. |
| D5 | Screen text is English, in code. Only the app name lives in `strings.xml`. |
| D6 | Storage keys: `bmses` holds `[key, name]` pairs; `scan-<key>` holds one BMS's handle; `cycle-<key>` holds its snapshots; `last` holds the key last viewed. Every load validates its value; a snapshot with an unknown state or a non-number field is dropped. |
| D7 | Every 60 s while live, the session saves `Cycle.append(cycle at session start, session snapshot)` as the cycle, so a crash loses at most a minute and the glance always sees the session. |
| D8 | Poll every 5 s, one request at a time. Under R30, the delays before each message are open until the probe rulings' second round. |
| D9 | Fonts are vector Roboto through `Graphics.getVectorFont`, as in token-pressure's `source/Draw.mc`. |
| D10 | A probe build, `make probe`, measures the watch facts in WP3. It's never shipped. |
| D11 | Ages read `just now` under 1 min, then `5 min ago`, `3 h ago`, and `2 d ago`, rounded down. |
| D12 | A cycle's rate is the change in remaining capacity over time when the cycle spans 10 min or more, otherwise the last snapshot's mean current. |
| D13 | The bounce tolerance is 1% of the nominal capacity. |
| D14 | A cycle holds at most 32 snapshots; when full, the second-oldest is dropped. |
| D15 | The app ID is `283F848D5725470394E656F2661D2BE5`. |
| D16 | While live, the state shown is the session snapshot's state: `Cycle.stateOf` of the session's mean current and the latest SoC. |
| D17 | The session and the link are created only in `getInitialView`. Code that the glance reaches never constructs them and never reads `scan-<key>`. |
| D18 | A BMS whose advertisement has no name is saved as `BMS <n>`, numbered in the order found, until a scan reports a name. |
| D19 | Build tags: the app's `getInitialView` is tagged `(:app)` and the probe's `(:probe)`, both also `(:typecheck(disableGlanceCheck))`. `monkey.jungle` excludes `mock;probe`, `mock.jungle` excludes `live;probe`, and `probe.jungle` adds `source-probe` and excludes `mock;app`. Every later rewrite of `getInitialView` keeps `(:app)`. |
| D20 | R13's keep rule is the pure function `Links.keeps` in `source/Link.mc`, with a unit test. The probe adds no other free-standing pure helper (private methods of its classes are fine), and its own classes in `source-probe/` have no unit tests, since `make test` doesn't compile that folder. |
| D22 | When a cycle's slope is smaller than the dead band (50, which includes 0), or its sign disagrees with the last snapshot's state (a discharging cycle that rose within the tolerance, say), `Cycle.rate` falls back to the last snapshot's mean current, which `stateOf` keeps below -50 for Discharging and above +50 for Charging. |
| D23 | Tier precedence: a run-out is gray from the moment it happens, even within 60 min of the snapshot. Otherwise the tier is full color under 60 min and muted after, so a charging projection that reaches full within 60 min shows Full in full color until 60 min, then muted (R21). |
| D24 | A run-out estimate keeps the last snapshot's SoC and state; its watts, time left, and rate per hour are null. `runOutAt` is set only for `RUN_OUT_EMPTY`. The projected SoC is the last snapshot's SoC plus the rate times the elapsed time over the nominal capacity, rounded and clamped to 0 to 100; time left and the empty and full times come from the remaining and nominal capacities. `Cycle.append` returns a new array and never changes its input. |
| D25 | `Cycle.estimate` never divides by zero: a nominal capacity of 0 or less gives a null estimate, and a rate that is still 0 after D22, or one whose sign disagrees with the state (both only from a stored snapshot whose state disagrees with its current), projects flat with null watts, time left, and rate per hour, running out only with the cap. `Snapshot.fromArray` also rejects a nominal of 0 or less. |
| D26 | Durations: under 24 h they're rounded to the nearest minute, with a floor of `1 min`, so a time under 30 s reads `1 min left`. From 24 h they're rounded to the nearest hour: 2 d 3 h 50 min reads `2 d 4 h left`. A rounding that reaches the next unit moves to it: 23 h 59 min 30 s reads `1 d left`. |
| D27 | Format edge rules: the 24-hour clock pads the hour (`09:42`) and the 12-hour clock doesn't (`9:42 AM`). A rate rounds half away from zero to one decimal and keeps its sign, and a rate that rounds to zero reads `0.0%/h`. `ellipsize` returns `...` alone when nothing else fits, even if the dots are wider than the space; callers give a line at least that wide. Arithmetic on durations and clock times never overflows a 32-bit Number. |
| D28 | Page and glance edges: `center` and the glance's `empty` are always drawn in LABEL. `pages == 0` means nothing is saved, which gives `No BMS yet` (or `No BMS found` after a scan finds nothing). A saved BMS with no snapshot yet shows the track-only ring, a null top line, and the center `No data yet`, with the status's foot and action; its glance shows the title and `No data yet` as `empty`. A run-out of a Full or Disconnected estimate shows the word alone in gray, with `No estimate after 12 h`. Every ALERT foot is bold. `live` is appended to the cycle whenever it isn't null, whatever the status. The top line reads `Last seen <age>` exactly when the estimate has run out, and `Updated <age>` otherwise. |
| D29 | Saved-BMS details. A counter key is the smallest positive whole number not already used as a saved key, as a decimal string such as `"1"`; it can't collide with an address, which has colons. `BMS <n>` takes the smallest `n` that no saved BMS is named, whatever its key. Adding a BMS that's already saved replaces its name with any reported name, keeps the name when none is reported, and rewrites `scan-<key>` only when the new handle isn't `equals` to the saved one. An add matches its saved entry before checking the 8-BMS limit. `list()` drops anything but pairs of two strings; `cycle(key)` drops snapshots that `fromArray` rejects; `lastKey()` is null unless `last` names a saved BMS; `forget` deletes `last` only when it names that BMS. The `scan-` prefix lives only in `BmsStore.mc`. |
| D21 | `BleLink` keeps the `Device` that `pairDevice` returned, unpairs an earlier device before pairing another, reports scan results only while a scan is wanted, and ignores GATT callbacks unless a device is paired and connected. Until probe question 8 is answered, every connection callback while a device is paired counts as that device's. Its protected hooks `report`, `keyOf`, `listsFf00`, `owns`, and `failed` exist for the probe's subclass. It starts with a no-op `SilentListener`, since monkeyc needs some class to define the listener methods. |

## Environment

| Item | Value |
|---|---|
| Repository | `/Users/geruch/repos/garmin/power-pressure` |
| Branch | `v1`, created from `main` after this plan is committed. Agents work in the repository itself, with no worktree, and never switch branches. |
| SDK | The path in `~/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg` (SDK 9.3.0); its `bin/` has `monkeyc`, `monkeydo`, and `connectiq` |
| Device | `venu3` |
| Signing key | `~/.config/token-pressure/developer_key.der` |
| Reference app | `/Users/geruch/repos/garmin/token-pressure`: read it for patterns; never edit it |
| Baseline failures | None. The repository has no code yet. |

### Commands

These exist from WP1 on, except `make probe` from WP3 and `make sideload`
from WP12.

| Command | Does |
|---|---|
| `make build` | Builds the live app; fails on any compiler warning. |
| `make build-mock` | Builds the mock app. |
| `make test` | Builds the unit tests, starts the simulator if needed, and runs them with a 60 s limit. Fails on a timeout, a missing summary, zero tests, or any failure or error. |
| `make sim SCENARIO=<n>` | Runs mock scenario `n` on fresh settings and Storage. |
| `make screenshot OUT=<file>` | Captures the simulator window. |
| `make probe` | Builds the probe app (WP3). |
| `make sideload` | Builds the release app and opens OpenMTP (WP12). |

### Gate ladder

Before every commit, in order:

1. `make build`: exit 0, no `WARNING` in its log.
2. `make build-mock`: exit 0.
3. `make test`: the summary shows `failed=0, errors=0` and `passed` above 0.
   Report the summary line exactly.
4. From WP3 on: `make probe`: exit 0.
5. WPs that draw: `make sim SCENARIO=<n>` and `make screenshot` for each
   scenario the WP touches, saved under `bin/shots/`. Report the paths.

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
  simulator is stuck: run `pkill -x simulator` and run the command again.
- The simulator window's owner name varies between launches, `Connect IQ
  Device Simulator` or `ConnectIQ`; `make screenshot` accepts both.
- The simulator keeps settings and Storage under the first `.prg` name it
  ran for the app ID, so all builds share them. `make sim SCENARIO=<n>`
  deletes them. Never delete `MEDIA/*.PRG` while the simulator runs.
- The SDK docs don't describe BLE in the simulator. Nothing may depend on
  it; real BLE is tested on the watch.
- Unit tests run synchronously: they can't wait for a `Timer` or a BLE
  callback. Tests call the functions those would call.
- Tests use the simulator's real `Application.Storage`. A test saves every
  key it touches, clears it, and restores it in a `finally` block, like
  token-pressure's `Sandbox` class in `source-mock/UsageServiceTest.mc`.
- The SDK docs don't say whether GATT requests can overlap, so the code
  starts each request from the previous one's callback.

## Building blocks

Signatures are the contract between WPs. An agent may adjust syntax to
compile under strict type checking (`-l 3`) and says so in its report; it
asks before changing a name, a type's meaning, or a unit.

```monkeyc
// WP2, source/Jbd.mc
module Jbd {
    const REQUEST_BASIC = [0xDD, 0xA5, 0x03, 0x00, 0xFF, 0xFD, 0x77]b;
    // (0x10000 - sum of bytes[from, to)) & 0xFFFF
    function checksum(bytes as ByteArray, from as Number, to as Number) as Number;
    // A complete 0x03 frame: DD 03 status length payload checksumHi checksumLo 77.
    function decodeBasic(frame as ByteArray) as Reading or Null;
    // "A4:C1:37:AA:BB:CC" from company ID 0xBBCC and data [0xAA, 0x37, 0xC1, 0xA4]b.
    function addressFrom(companyId as Number, data as ByteArray) as String or Null;
    // Also public, as Monkey C modules can't hold private functions:
    function isFrame(frame as ByteArray) as Boolean;  // DD, whole payload, 77, checksum
    function uint16(bytes as ByteArray, at as Number) as Number;  // big-endian
    // constants START 0xDD, END 0x77, BASIC 0x03, OVERHEAD 7, MIN_BASIC_PAYLOAD 23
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
    function initialize(voltage as Number, current as Number, remaining as Number,
            nominal as Number, soc as Number, protection as Number, chargeOn as Boolean,
            dischargeOn as Boolean);
}

// WP3, source/Link.mc
typedef Handle as BluetoothLowEnergy.ScanResult or String;  // String in mock and test builds
typedef Link as interface {
    function setListener(listener as LinkListener) as Void;
    function scan(on as Boolean) as Void;
    function connect(handle as Handle) as Void;
    function enableNotifications() as Void;      // writes the CCCD on FF01
    function write(bytes as ByteArray) as Void;  // to FF02, without response
    function release() as Void;                  // stop scanning, unpairDevice
};
module Links {
    // R13: a name that starts with "JBD-", or service FF00 among the advertised ones.
    function keeps(name as String or Null, listsFf00 as Boolean) as Boolean;
}
typedef LinkListener as interface {
    // key is the rebuilt, confirmed address, or null.
    function onFound(key as String or Null, name as String or Null, handle as Handle) as Void;
    function onConnected() as Void;
    function onReady() as Void;                  // the CCCD write finished
    function onChunk(bytes as ByteArray) as Void;
    function onDisconnected() as Void;
};

// WP3, source/BleLink.mc (:live): implements Link and extends BleDelegate; see D21.
class BleLink {
    function initialize();  // registers the FF00 profile
    protected function owns(device as BluetoothLowEnergy.Device) as Boolean;
    // also protected: report, keyOf, listsFf00, failed(call, message)
}

// WP4, source/Cycle.mc, all (:glance)
enum State { STATE_DISCHARGING, STATE_CHARGING, STATE_FULL, STATE_DISCONNECTED }
enum Tier { TIER_LIVE, TIER_FULL_COLOR, TIER_MUTED, TIER_GRAY }
enum RunOut { RUN_OUT_NONE, RUN_OUT_EMPTY, RUN_OUT_CAP }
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
class Estimate {
    var soc as Number;                 // displayed: 99 or more reads 100
    var state as State;
    var watts as Number or Null;       // null for Full, Disconnected, and run-out
    var timeLeft as Number or Null;    // s to empty or full; null for Full, Disconnected, run-out
    var ratePerHour as Float or Null;  // % of nominal per hour, signed; null when hidden (R24)
    var runOut as RunOut;
    var runOutAt as Number or Null;    // UTC s of the projected empty time; RUN_OUT_EMPTY only
    var last as Snapshot;
}
module Cycle {
    function stateOf(meanCurrent as Number, soc as Number) as State;
    function append(cycle as Array<Snapshot>, snapshot as Snapshot) as Array<Snapshot>;
    function rate(cycle as Array<Snapshot>) as Float;  // 10 mA, negative while discharging
    function estimate(cycle as Array<Snapshot>, now as Number) as Estimate or Null;
    function tierOf(estimate as Estimate, now as Number) as Tier;  // never TIER_LIVE
}

// WP5, source/Format.mc and source/Palette.mc, all (:glance)
module Format {
    function timeLeft(seconds as Number) as String;  // S6
    function fullIn(seconds as Number) as String;    // S6
    function age(seconds as Number) as String;       // D11
    function clock(utc as Number, tzOffset as Number, is24h as Boolean) as String;  // "21:42", "9:42 PM"
    function watts(watts as Number) as String;       // "197 W"
    function voltsAmps(voltage as Number, current as Number) as String;  // "26.08 V · 7.54 A"
    function rate(percentPerHour as Float) as String;  // "-6.0%/h", "+16.0%/h"
    function ellipsize(text as String, width as Number,
            measure as Method(text as String) as Number) as String;
}
module Palette {  // colors as 0xRRGGBB; S1
    function zone(soc as Number, tier as Tier) as Number;
    function state(state as State, tier as Tier) as Number;
    function number(tier as Tier) as Number;
    // constants LABEL, ACTION, ALERT, TRACK, LIVE_DOT
}

// WP6, source/Status.mc: the session's link status, which the page shows. App only.
enum Status { STATUS_SCANNING, STATUS_NONE_FOUND, STATUS_CONNECTING,
              STATUS_LIVE, STATUS_NOT_FOUND, STATUS_LOST }

// WP6, source/PageModel.mc: app only, so the glance never reaches Reading or Status.
class ScreenModel {
    var ringFill as Number;            // 0 to 100; 0 draws the track only
    var ringColor as Number;
    var name as String or Null;        // only with 2 or more saved BMSes
    var top as String or Null;         // "Live", "Updated 20 min ago", "Last seen 3 h ago"
    var liveDot as Boolean;
    var soc as String or Null;         // "37"; the view draws the "%"
    var socColor as Number;
    var center as String or Null;      // "No BMS yet", "No BMS found"; replaces soc and lines
    var word as String or Null;        // "Discharging", "Charging", "Full", "Disconnected"
    var wordColor as Number;
    var rest as String or Null;        // "197 W", or "20:00" on a run-out screen
    var join as String;                // " · ", or " at " on a run-out screen
    var restColor as Number;
    var triangle as Triangle;
    var alone as Boolean;              // R27
    var line2 as String or Null;       // "6 h 7 min left", "Projected empty at 21:42"
    var line2Color as Number;
    var foot as String or Null;        // "26.08 V · 7.54 A", "BMS not found", "Cell undervoltage"
    var footColor as Number;
    var footBold as Boolean;
    var action as String or Null;      // "Tap to reconnect", "Press START to scan", "Discharge off"
    var actionColor as Number;
    var pages as Number;               // dots drawn only when 2 or more
    var page as Number;
}
// WP6, source/GlanceModel.mc, all (:glance)
enum Triangle { TRIANGLE_NONE, TRIANGLE_DOWN, TRIANGLE_UP }
class GlanceModel {
    var title as String or Null;       // the BMS name
    var empty as String or Null;       // "No BMS yet"; replaces everything below
    var barFill as Number;
    var barColor as Number;
    var soc as String or Null;         // "35%"
    var socColor as Number;
    var rate as String or Null;        // "-6.0%/h"
    var triangle as Triangle;
    var triangleColor as Number;
    var line as String or Null;        // "5 h 47 min left", "Full", "Projected empty at 21:42"
    var lineColor as Number;
    var age as String or Null;         // "Updated 20 min ago", "Last seen 3 h ago"
}
module Pages {  // PageModel.mc
    function page(status as Status, reading as Reading or Null, live as Snapshot or Null,
            cycle as Array<Snapshot>, now as Number, tzOffset as Number, is24h as Boolean,
            name as String or Null, pages as Number, page as Number) as ScreenModel;
}
module Glances {  // GlanceModel.mc, (:glance)
    function glance(name as String or Null, cycle as Array<Snapshot>, now as Number,
            tzOffset as Number, is24h as Boolean) as GlanceModel;
}

// WP7, source/Stored.mc, all (:glance): key names and the reads the glance needs,
// with no Bluetooth types.
class SavedBms { var key as String; var name as String; }
module Stored {
    function list() as Array<SavedBms>;                 // from bmses
    function cycle(key as String) as Array<Snapshot>;   // from cycle-<key>, validated
    function lastKey() as String or Null;
    // The last viewed BMS's name and cycle, or the first saved one's; null when none.
    function glanceSource() as [String, Array<Snapshot>] or Null;
}

// WP7, source/BmsStore.mc: app only; uses Stored for the shared reads.
class BmsStore {
    function list() as Array<SavedBms>;
    function handle(key as String) as Handle or Null;
    // Returns the BMS's key; null when 8 are saved. A null key matches saved handles
    // with ScanResult.equals, or gets a new counter key.
    function add(key as String or Null, name as String or Null, handle as Handle) as String or Null;
    function rename(key as String, name as String) as Void;
    function forget(key as String) as Void;
    function cycle(key as String) as Array<Snapshot>;
    function saveCycle(key as String, cycle as Array<Snapshot>) as Void;
    function lastKey() as String or Null;
    function setLast(key as String) as Void;
}

// WP8, source/BmsSession.mc; Status comes from WP6
typedef Clock as interface {
    function nowMs() as Number;   // System.getTimer()
    function nowUtc() as Number;  // Time.now().value()
};
class BmsSession {  // implements LinkListener
    function initialize(link as Link, store as BmsStore, clock as Clock);
    function open(key as String or Null) as Void;  // a saved key connects; null scans
    function retry() as Void;                      // a tap
    function scan() as Void;                       // START, D1
    function close() as Void;                      // saves the snapshot, releases the link
    function tick() as Boolean;                    // true when the page should redraw
    function status() as Status;
    function key() as String or Null;
    function reading() as Reading or Null;         // the latest, while live
    function liveSnapshot() as Snapshot or Null;   // the session's snapshot so far
}
```

## Spec tables

WP entries cite these. Values come from the design doc and the mockup and
are exact.

### S1: Palette

Colors are 0xRRGGBB. "Full" is the full-color and live tier; "muted" is
from 60 min until the run-out; "gray" is after it.

| Use | Full | Muted | Gray |
|---|---|---|---|
| Ring, SoC above 40% | `0x34C759` | `0x2C6A45` | `0x4A4A50` |
| Ring, SoC 15% to 40% | `0xFF9F0A` | `0x8A5A1C` | `0x4A4A50` |
| Ring, SoC below 15% | `0xFF453A` | `0x8C302B` | `0x4A4A50` |
| Word and triangle, Charging and Full | `0x40C8FF` | `0x3B7D99` | `0x6E6E74` |
| Word and triangle, Discharging | `0xBF9BFF` | `0x7D6CA3` | `0x6E6E74` |
| Word, Disconnected | `0x9AA7B4` | `0x66707A` | `0x6E6E74` |
| SoC, watts, and line 2 | `0xFFFFFF` | `0xA4A4AA` | `0x6E6E74` |

Constants: `LABEL` `0x9A9AA0` for the top line, the name, the joiner, the
bottom line, and the glance age and rate; `ACTION` `0xD8D8DC`, bold, for
`Tap to reconnect` and `Press START to scan`; `ALERT` `0xFF453A`, bold, for
a protection label; `TRACK` `0x242428` for the ring and bar tracks;
`LIVE_DOT` `0x34C759`.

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
| 10 | Wed 00:01 | none; 12 h 1 min since E | [E] | 60, run-out cap | none | none | gray |

The rate at step 4 is (3612 - 4612) / 3 h 58 min = -252.1, which is
-2.02%/h. More cases:

- **X1, decision 20:** F at Mon 08:00 is Full (remaining 12500, SoC 100,
  mean +10, voltage 2840). D′ at Mon 15:00 is Discharging (remaining
  11750, SoC 94, mean -754, voltage 2600). The cycle after D′ is [D′]; its
  rate is -754, -6.03%/h, and its time left is 15 h 35 min. Keeping F would
  have given -0.86%/h.
- **X2, run-out:** L at Mon 20:00 is Discharging (remaining 1500, SoC 12,
  mean -880, voltage 2560). At 21:00: SoC 5, `42 min left`, muted. It runs
  out at 20:00 + 6136 s, 21:42. At 23:00: `RUN_OUT_EMPTY`, gray, with
  `runOutAt` 21:42.
- **X3, tolerance:** a discharging cycle at remaining 5000 takes a
  discharging snapshot at 5100: 100 is within the tolerance of 125, so the
  cycle grows.
- **X4, Disconnected:** mean +20 at SoC 64 is Disconnected. It projects flat
  at 64 until 12 h, then runs out with the cap.

### S3: Page states

Each row is the `ScreenModel` that `Pages.page` returns. Colors name S1
entries. Every page with one saved BMS has `name` null and `pages` 1.

| # | Input | top | soc | ring | word, rest, triangle | line2 | foot / action |
|---|---|---|---|---|---|---|---|
| P1 | Scanning, nothing saved | null | null; center `No BMS yet` (LABEL) | fill 0 | none | none | `Scanning...` (LABEL) |
| P2 | Scan ended, nothing found | null | null; center `No BMS found` | fill 0 | none | none | none / `Press START to scan` (ACTION) |
| P3 | Live, step 1's reading: 2608, -754, SoC 37 | `Live`, dot | `37` white | 37, orange | `Discharging` violet, ` · `, `197 W` white, down | `6 h 7 min left` white | `26.08 V · 7.54 A` |
| P4 | Live, step 8's reading: 2740, +2000, SoC 60 | `Live`, dot | `60` | 60, green | `Charging` blue, `548 W`, up | `Full in 2 h 30 min` | `27.40 V · 20.00 A` |
| P5 | Live: 2840, +14, SoC 100 | `Live`, dot | `100` | 100, green | `Full` blue, alone | none | `28.40 V · 0.14 A` |
| P6 | Live: 2640, 0, SoC 64 | `Live`, dot | `64` | 64, green | `Disconnected` blue-gray, alone | none | `26.40 V · 0.00 A` |
| P7 | Live: X2's reading: 2560, -880, SoC 12 | `Live`, dot | `12` | 12, red | `Discharging`, `225 W`, down | `1 h 42 min left` | `25.60 V · 8.80 A` |
| P8 | Not found, step 2 | `Updated 20 min ago` | `35` white | 35, orange full | `Discharging` violet, `197 W` white, down | `5 h 47 min left` white | `BMS not found` / `Tap to reconnect` |
| P9 | Connecting, step 3 | `Updated 2 h ago` | `25` muted | 25, orange muted | violet muted, `197 W` muted, down | `4 h 7 min left` muted | `Connecting...` |
| P10 | Lost, just after step 1's session | `Updated just now` | `37` white | 37, orange | `Discharging`, `197 W`, down | `6 h 7 min left` | `Connection lost` / `Tap to reconnect` |
| P11 | Not found, step 9 | `Updated 8 h ago` | `100` muted | 100, green muted | `Full` blue muted, alone | none | `BMS not found` / `Tap to reconnect` |
| P12 | Not found, X2 at 23:00 | `Last seen 3 h ago` | `12` gray | 12, gray | `Discharging` gray, ` at `, `20:00` gray, none | `Projected empty at 21:42` gray | `BMS not found` / `Tap to reconnect` |
| P13 | Not found, step 10 | `Last seen 12 h ago` | `60` gray | 60, gray | `Charging` gray, ` at `, `12:00`, none | `No estimate after 12 h` gray | `BMS not found` / `Tap to reconnect` |
| P14 | Live: 2510, 0, SoC 2, protection bit 1, discharge output off | `Live`, dot | `2` | 2, red | `Disconnected`, alone | none | `Cell undervoltage` (ALERT, bold) / `Discharge off` (LABEL) |
| P15 | P3 with two saved BMSes, page 0 | `Live`, dot | as P3 | as P3 | as P3 | as P3 | as P3; name `JBD-SP16S020-L8S` (LABEL), pages 2 |

Protection labels, by the lowest set bit: 0 `Cell overvoltage`, 1 `Cell
undervoltage`, 2 `Pack overvoltage`, 3 `Pack undervoltage`, 4 `Charge
overheat`, 5 `Charge too cold`, 6 `Discharge overheat`, 7 `Discharge too
cold`, 8 `Charge overcurrent`, 9 `Discharge overcurrent`, 10 `Short
circuit`, 11 `BMS chip error`, 12 `Outputs locked`. The action names the
switched-off output: `Discharge off`, `Charge off`, or `Outputs off`. With
an output off and no protection bit, the foot is the output in ALERT and
the action is null.

### S4: Glance states

Each row is the `GlanceModel` that `Glances.glance` returns, for the BMS named
`JBD-SP16S020-L8S`.

| # | Input | bar | soc | rate | triangle, line | age |
|---|---|---|---|---|---|---|
| G1 | Step 2 | 35, orange full | `35%` white | `-6.0%/h` | down violet, `5 h 47 min left` white | `Updated 20 min ago` |
| G2 | Step 5 | 21, orange muted | `21%` muted | `-2.0%/h` | down violet muted, `10 h 20 min left` muted | `Updated 4 h ago` |
| G3 | 20 min after step 8 | 65, green full | `65%` white | `+16.0%/h` | up blue, `Full in 2 h 10 min` white | `Updated 20 min ago` |
| G4 | Step 9 | 100, green muted | `100%` muted | null | none, `Full` blue muted | `Updated 8 h ago` |
| G5 | X2 at 23:00 | 12, gray | `12%` gray | null | none, `Projected empty at 21:42` gray | `Last seen 3 h ago` |
| G6 | Nothing saved | none | none | none | none | none; title null, empty `No BMS yet` |

### S5: Layout

Positions from the mockup, in mockup pixels on the 454 × 454 screen and the
303 × 164 glance. Font sizes are CSS sizes; token-pressure found that
Roboto line heights are 1.17 times them (`source/UsageGlance.mc`).

| Element | Position and size |
|---|---|
| Ring | center (227, 227), radius 205, stroke 16, round caps, 270° from 135° clockwise, open at the bottom |
| Name | center x, baseline 76, 21 px, semibold |
| Top line | center x, baseline 97, or 110 under a name; 24 px; `Live` 26 px with a 7 px dot 31 px left of center |
| SoC | center x, baseline 240, 124 px semibold; `%` 58 px after it |
| Word line | baseline 294, 28 px medium, centered as a whole with the triangle 22 px to its left; triangle 14 px |
| Word alone | center x, baseline 318, 44 px medium |
| Line 2 | center x, baseline 342, 30 px |
| Foot | center x, baseline 392, 23 px |
| Action | center x, baseline 420, 21 px |
| Page dots | x 46, 22 px apart, centered on y 227; current 6 px radius white, others 4 px `0x55555B` |
| Glance title | x 8, baseline 34, 22 px semibold |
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
- Ages per D11. Clock times follow the watch's 12-hour or 24-hour setting.
- Volts and amps with two decimals, amps without a sign: `26.08 V · 7.54 A`.
- Rates with one decimal and a sign: `-6.0%/h`, `+16.0%/h`.

## Work packages

### WP1: Scaffold and gates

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

**Scope:** `source/Format.mc`, `source/Palette.mc`, and their tests.

**After:** the WP5 building blocks, with the formats in S6 and the colors in
S1.

**Tests, red first:** each format at its boundaries (59 min, 1 h, 13 h 0
min, 23 h 59 min, 24 h); `age` at 0 s, 59 s, 60 s, 60 min, and 24 h; both
clock forms at 00:00, 09:42, and 12:00; `rate` signs and rounding; every S1
cell; zone boundaries at SoC 14, 15, 40, and 41.

### WP6: Page and glance models

**Scope:** `source/Status.mc`, `source/PageModel.mc`,
`source/GlanceModel.mc`, and their tests.

**After:** the WP6 building blocks. `Pages.page` and `Glances.glance` are
pure, and nothing the glance reaches refers to `Reading`, `Status`, or
`Pages`. While live, the SoC and watts come from the reading, the state from
D16, and the time left from the cycle with `live` appended (R4).

**Tests, red first:** one test per row of S3 and S4, asserting every field
the row names.

### WP7: Saved BMSes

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

### WP8: Session

**Pending:** this section is rewritten after the second round of probe
rulings. R12, R13, and R28 to R32 replace its connection steps, its
timeouts, and the tests that check them.

**Scope:** `source/BmsSession.mc`, `source-mock/FakeLink.mc` `(:test)`,
a fake clock in the tests, and `source-mock/BmsSessionTest.mc`.

**After:** the WP8 building blocks, running R1, R6, R13, R14, R16, D7, D8,
and the design's connection steps: connect (saved handle) or scan, then
enable notifications, then poll `REQUEST_BASIC` every 5 s, one request at a
time, feeding chunks through a `FrameBuffer`. The mean current averages
every reading's current. A reply missing for 2 s is resent up to 3 times,
then the session releases the link and reports `STATUS_LOST`. A connect
that doesn't complete in 15 s releases the link and reports
`STATUS_NOT_FOUND`. A scan reports `STATUS_SCANNING` and ends after 10 s: `STATUS_NONE_FOUND` when
nothing is saved, otherwise it connects to the page's BMS if found or
reports `STATUS_NOT_FOUND`.

**Tests, red first:** with `FakeLink`, which records calls and lets the test
fire callbacks, and a fake clock: first run through scanning, found,
connecting, and live; reconnecting a saved BMS with no scan; each timeout;
three resends, then `STATUS_LOST` and a release; the 60 s save; `close`
appending the snapshot; a page switch releasing one BMS before connecting
the next; START while live; a protection bit passing through `reading()`.

### WP9: Mock link and scenarios

**Scope:** `source-mock/MockLink.mc` `(:mock)`, `resources-mock/`
scenarios and `jsonData.xml`, the mock app's link factory, and the
Makefile's scenario list.

**After:** `MockLink` replays the scenario chosen by `mockScenario`: the
BMSes it finds, the frames it answers with as hex strings, the delays, and
the snapshots to seed into Storage first, so stale and run-out pages show
without waiting. Seeded times are offsets from launch, such as "20 min
ago", so a scenario looks the same on any day. Scenarios 0 to 14 are the
rows of S3 in order; 15 to 20 seed Storage for the rows of S4 in order, for
the glance.

**Tests, red first:** each scenario file loads and parses; one scenario's
replay hands a listener the frames in order.

### WP10: App view and input

**Scope:** `source/BatteryView.mc`, `source/BatteryDelegate.mc`, the
forget menu, and the app's timer, session wiring, and page switching in
`App.mc`.

**After:** the view draws a `ScreenModel` with S5's layout and S1's colors.
The delegate maps a tap to `retry`, START to `scan`, a swipe to a page
change, holding BACK to the forget menu, and BACK to closing (R6, R14,
R15). The timer follows D3. `App.onStop` calls `session.close()`, so the
BMS is released however the app ends.

**Acceptance:** a screenshot of every S3 scenario, compared by the
orchestrator with the mockup; no text clipped by the round screen.

**Tests:** layout arithmetic without drawing calls gets unit tests.

### WP11: Glance

**Scope:** `source/BatteryGlance.mc` and the glance wiring in `App.mc`.

**After:** the glance draws a `GlanceModel` from `Stored.glanceSource()`
with S5's layout, inset 17.5% on the right like token-pressure's glance.

**Acceptance:** screenshots of each S4 state, from scenarios 15 to 20; the glance's peak memory from
the simulator's **View Memory**, measured and reported, below 60 kB.

### WP12: Release and README

**Scope:** the `sideload` Makefile target, `README.md`, and
`docs/watch-test.md`.

**After:** `make sideload` builds a release `.prg` with `-r` and opens
OpenMTP, as token-pressure's does. The README covers building, installing,
adding the glance, and the first scan. `docs/watch-test.md` is the owner's
acceptance checklist on the watch, one line per owner ruling that a watch
can show.

**Acceptance:** every gate passes, and `make sideload` produces the release
`.prg`.

## Out of scope: ask before touching

- `docs/design.md`, `docs/plan.md`, and `docs/screens.html`.
- The token-pressure repository.
- Any BMS command other than R26's read, and any write to the BMS.
- A background service, other devices in the manifest, or a permission
  other than `BluetoothLowEnergy`.
- The gate semantics: the warning check, the test summary checks, and the
  timeout.
- The Storage keys and formats, once WP7 lands.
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
