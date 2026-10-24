# Power Pressure

Power Pressure shows the state of a JBD battery BMS on a Garmin Venu 3. It's a Connect IQ watch app
with a glance and a watch-face complication. While the app is on screen, it reads the BMS over
Bluetooth LE. Between visits, the glance and the complication project the state of charge (SoC)
from what the app saved, without Bluetooth. To build and install the app, choose the first BMS, and
add the glance or the complication, see the [README](../README.md).

## Main page

![The main page, live and discharging at 37%](main-page.png)

From top to bottom, the main page shows the following:

- **The ring** around the screen, filled clockwise from the lower left to the SoC.
- **The BMS's name**, only when you've chosen two or more BMSes. A long name ends in `...`.
- **The top line**: a dot for the connection, and `Live`, `Updated 20 min ago`, or
  `Last seen 12 h ago`.
- **The SoC** in large digits. A SoC of 99% or more reads `100`.
- **The state line**: a triangle, the state word, and the power, such as `Discharging · 197 W`.
  The triangle points down while discharging and up while charging. `Full`, `Empty`, and
  `Disconnected` stand alone on the line, larger and centered, with no triangle, power, or time
  line.
- **The time line**: `6 h 7 min left` while discharging, or `Full in 2 h 30 min` while charging.
- **The bottom line**: the voltage and the current, such as `26.08 V · 7.54 A`, or an alert. See
  [Alerts and messages](#alerts-and-messages).
- **Two page dots** at the left edge. The current page's dot is larger and white.

A time left rounds to the nearest minute, or from 1 day on to the nearest hour, and reads at least
`1 min`. An age rounds down: `just now` under a minute, then `5 min ago`, `3 h ago`, or `2 d ago`.

A session starts each time the app searches for the BMS or you choose one in the list, and ends
when the app leaves the screen, closes, or opens the list. The page depends on what the session has:

| Situation | Top line | SoC, state, power, and time | Bottom line | Dot |
|---|---|---|---|---|
| No reading this session and no saved data | None | `Connecting...` alone, with no ring or name | None | None; red from 10 s of trying |
| Readings arrive | `Live` | The latest reading | Voltage and current | Green |
| Two missed replies in a row, or a dropped connection, after a reading | `Live` | Frozen at the latest reading | Voltage and current | Orange, then red 10 s after the first missed reply or the drop |
| No reading yet this session, with saved data | `Updated` and the age | The [estimate](#estimate) | None | Orange while trying, red from 10 s |
| 12 hours or more after the last saved data | `Last seen` and the age | The estimate at 12 hours, in gray, with the state word alone | None | Orange while trying, red from 10 s |

On any of these pages, the dot is red and the bottom lines read `Bluetooth not responding` over
`Restart the watch` when the watch's Bluetooth stops answering. See [Connection](#connection).

### State

The state comes from the session's mean current and the SoC. A mean current from −0.50 A to
+0.50 A counts as no current.

| Mean current | SoC 0% | SoC 1% to 98% | SoC 99% or more |
|---|---|---|---|
| Above +0.50 A | `Charging` | `Charging` | `Full` |
| −0.50 A to +0.50 A | `Empty` | `Disconnected` | `Full` |
| Below −0.50 A | `Empty` | `Discharging` | `Discharging` |

While live, each value has its own source:

- The SoC, the voltage, and the current are the latest reading's.
- The state comes from the mean current of all the session's readings.
- The power is the latest reading's current times its voltage.
- The time left is the estimate of the BMS's cycle with this session's snapshot, at the time of the
  latest reading. It shows only when that estimate has the same state.

### Colors

| Element | Live, or an estimate under 60 min old | An estimate from 60 min old | From 12 hours |
|---|---|---|---|
| Ring, and the glance's bar | Green above 30%, orange from 10% to 30%, red below 10% | The same, muted | Gray |
| SoC, power, and time | White | Muted white | Gray |
| State word and triangle | Blue for `Charging` and `Full`, violet for `Discharging` and `Empty`, blue-gray for `Disconnected` | The same, muted | Gray |

The name, the top line, and the voltage and current are gray. The glance uses the same colors.

## Details page

![The Details page of a live reading, with three temperatures, 16 cycles, and both outputs on](details.png)

Swipe up or down on the main page to open the Details page. It shows the ring, the dot, and `Live`
as the main page does, with the values of this session's latest reading:

| Label | Value |
|---|---|
| `Temperatures` | Each sensor in °C, such as `35.7 · 33.4 · 33.7 °C`. With no sensors, the item doesn't show. |
| `Capacity` | The remaining and the nominal capacity, such as `100.4 / 140.0 Ah`. |
| `Cycles` | The BMS's cycle count, such as `16`. |
| `Balancing` | `Off`, or the cells that balance, such as `Cells 3, 5`. When the list is too wide for its column, the count, such as `8 cells`. |
| `Charge` | `On` or `Off`: the charge output. |
| `Discharge` | `On` or `Off`: the discharge output. |

- The values have the SoC's color. A value too wide for its place ends in `...`.
- Balancing counts only the cells below the BMS's cell count, up to cell 32.
- Before this session's first reading, the Details page shows only `Connecting...`, even while the
  main page shows an estimate. The red dot shows alone from 10 s of trying, or when Bluetooth isn't
  responding.
- The Details page never shows the alert lines.

## Controls

| Where | Input | What happens |
|---|---|---|
| Main or Details page | Swipe up or down | Switches to the other page. |
| Main or Details page | START | Opens the BMS list. |
| Main or Details page | Tap | Nothing. |
| Details page | BACK | Returns to the main page. |
| Main page | BACK | Closes the app. |
| BMS list | Tap a row | Chooses that BMS and returns to the main page. |
| BMS list | Swipe up or down | Scrolls one row. |
| BMS list | START | Clears the rows and searches again. |
| BMS list | BACK | Returns to the page that you came from. On the first launch, closes the app. |

## BMS list

The app opens on the list, titled `Choose a BMS`, when no BMS is saved; otherwise, START opens it.
Opening the list ends the session: the app saves the snapshot and releases the BMS, since a
connected BMS doesn't advertise. Then it scans.

- **Rows.** The list shows each device advertising now whose name starts with `JBD-` or that lists
  service `FF00`. A row shows the name and the signal, such as `-58 dBm`, strongest first; equal
  signals keep the order found. Rows update as advertisements arrive, and three show at a time. A
  long name ends in `...`.
- **The current BMS** is the last one that the app got a reading from. Its row is outlined in
  green, and its signal reads `-58 dBm · current`.
- **Names.** A row takes the name from the latest advertisement. A row with no name shows the saved
  name of that BMS, or else `BMS 1`, `BMS 2`, and so on: the smallest number that no saved BMS or
  earlier row uses. When a scan hears a saved BMS advertise another name, the app renames it; an
  advertisement with no name renames nothing.
- **An empty list** reads `Searching...`, then `No BMS found` over `Still searching` after 10 s
  with no row. The scan keeps running.
- **START** clears the rows and starts the 10 s again. The scan keeps running, or starts again if
  the watch reported that it failed.
- **A tap on a row** saves that BMS under the row's name, returns to the main page, and connects.
  The page shows the chosen BMS at once: its estimate if the app has saved data for it, or
  `Connecting...`. The BMS becomes current with its first reading. Until then, the `· current`
  mark, the glance, the complication, and the next search stay with the previous current BMS.
- **BACK** returns to the page and searches for the current BMS again.
- **Leaving the screen** with the list open stops the scan. When the app returns, the list starts
  over with no rows, and a tap on a row drawn before doesn't count.

The app keeps up to eight BMSes, most recently used first, where a BMS counts as used when a session
gets its first reading. Choosing a ninth forgets the least recently used BMS, with its saved data.
A BMS that you choose for the first time counts as the least recently used until its first
reading. The app recognizes
a saved BMS by its saved scan result, so choosing it again keeps its saved data.

## Connection

- **Search.** At a launch with a BMS saved, when the app returns to the screen, and when you leave
  the list with BACK, the app scans for the current BMS and connects as soon as it hears it. If it
  doesn't hear the current BMS within 2 s but hears another BMS that you've chosen, it connects to
  the most recently used of those, at 2 s or as soon as it hears one after that. The pages keep
  showing the current BMS, with its name and estimate, until the other BMS sends its first reading
  and becomes current. Once the app connects to another BMS, it ignores the current one until the
  next search. Outside the list, it never connects to a BMS that you haven't chosen.
- **Connecting.** The app pairs with the BMS and keeps scanning until the connection is up. Then it
  stops the scan and turns on notifications from characteristic `FF01` of service `FF00`.
- **Reading.** Once notifications are on, the app writes the read of basic information,
  `DD A5 03 00 FF FD 77`, to characteristic `FF02`. It's the only command that the app sends. After
  a reply, the next request goes out 5 s after the previous one. When a request has no reply after
  3 s, the app sends it again and counts a missed reply. At the second missed reply in a row, the
  page stops being live; any reply makes it live again.
- **Replies.** The app joins the notifications into one frame of at most 64 bytes. It accepts a
  frame that starts with `DD`, ends with `77`, has a matching checksum, answers command `03` with
  status `00`, and holds at least 23 payload bytes plus 2 for each temperature sensor. Any other
  frame counts as no reply.
- **A dropped connection** doesn't end the session. The values stay on the latest reading, and the
  app doesn't scan: it waits for the watch to reconnect the paired BMS, then turns notifications on
  again and goes on with the same session.
- **Trying** means searching, connecting, a dropped connection, or two or more missed replies in a
  row. While the page has data, the dot is orange. It turns red 10 s after whichever came first:
  the search, the tap on a row, the first missed reply, or the drop. A reply turns the dot green
  and starts the count over. The app keeps trying until it leaves the screen.
- **Leaving the screen.** When the app leaves the screen or closes, it publishes the latest reading
  to the complication if it hasn't yet, saves the session's snapshot, stops scanning, and unpairs
  the BMS, so that another device, such as the JBD app on your phone, can connect. When the app
  returns, a new session starts. Until its first reading, the main page shows the estimate.
- **Bluetooth not responding.** The watch must confirm the app's Bluetooth profile registration
  within 5 s of launch, and each start or stop of a scan within 5 s. If it doesn't, or it reports a
  failure, the dot turns red and the main page shows `Bluetooth not responding` over
  `Restart the watch`. This lasts until the next reading, also after the app leaves the screen and
  returns. A connection that doesn't come up never causes it.
- **Failed calls.** When a Bluetooth call fails, the app writes a line such as
  `BleLink setScanState: <message>` to its log, and goes on; the timeouts above recover from it.

## Estimate

The estimate projects the current BMS's state from its saved snapshots. The main page shows it
until the session's first reading, and the glance and the complication always show it.

- **Snapshot.** For each session, the app saves one snapshot: the time, the remaining and nominal
  capacity, the SoC, and the voltage of the latest reading; the mean current of all the session's
  readings; and the state from that mean current and the SoC. The app writes it 60 s after the
  session's first reading, every 60 s after that while readings arrive, and when the session ends.
  Each write replaces the session's snapshot.
- **Cycle.** A BMS's snapshots form its cycle, oldest first. A snapshot starts a new cycle in any of
  these cases:

  - More than 12 hours passed since the previous snapshot.
  - The state differs from the previous snapshot's.
  - While discharging, the remaining capacity rose by more than 1% of the nominal capacity.
  - While charging, the remaining capacity fell by more than 1% of the nominal capacity.

  A cycle keeps up to 32 snapshots. Past that, the app drops the second oldest, so that the cycle
  keeps its start.
- **Rate.** When the cycle spans 10 minutes or more, the rate is the change in remaining capacity
  per hour from its first snapshot to its last. The app takes the last snapshot's mean current
  instead when the cycle is shorter, when that change is under 0.5 A, or when it runs against the
  state: rising while discharging, or falling while charging.
- **Projection.** For `Discharging` at a falling rate, or `Charging` at a rising one, the app
  projects from the last snapshot:

  - The SoC is the last SoC plus the rate's share of the nominal capacity over the time since. It
    reads `100` from 99%, and `0` below 0%.
  - The time left is how long the rate takes the remaining capacity to 0, or to the nominal
    capacity while charging, less the time since.
  - The power is the rate times the last voltage.
  - The rate per hour, which the glance shows, is the rate as a percent of the nominal capacity,
    such as `-6.0%/h`.
  - Once the time left runs out, the estimate reads `0%` and `Empty`, or `100%` and `Full`.

  Any other state stays at the last SoC, with no power, time left, or rate.
- **Colors.** The estimate is in full color under 60 minutes after the last snapshot, muted from 60
  minutes, and gray from 12 hours.
- **The 12-hour stop.** From 12 hours after the last snapshot, the estimate stays at what it was at
  12 hours. It shows `Last seen` and the age, in gray, with the state word alone and no triangle,
  power, time left, or rate, also for `Charging` and `Discharging`. The complication then has no
  value.

For example, a snapshot of a 125.00 Ah battery at 37%, with 46.12 Ah left, a mean current of
−7.54 A, and 26.08 V, projects `197 W` and `6 h 7 min left` at a rate of `-6.0%/h`. 20 minutes
later, it projects `35%` and `5 h 47 min left`. From an hour after the snapshot, its colors are
muted.

## Glance

![The glance with a discharge projected from a snapshot 20 minutes old](glance.png)

The glance shows the current BMS's estimate:

- **The title**: the BMS's name. A long name ends in `...`.
- **A bar** filled to the SoC, in the ring's colors, and **the SoC**, such as `35%`.
- **The rate per hour** under the SoC, such as `-6.0%/h` or `+16.0%/h`. A rate that rounds to 0
  reads `0.0%/h`. A rate too wide for its place drops its decimal, such as `+100%/h`, and then
  ends in `...`. The rate doesn't show for `Full`, `Empty`, `Disconnected`, or from 12 hours.
- **A triangle and the time left**, such as `5 h 47 min left` or `Full in 2 h 10 min`. For `Full`,
  `Empty`, and `Disconnected`, and for any state from 12 hours, the state word replaces them, in
  the state's color.
- **The age**: `Updated` and the age, or `Last seen` and the age from 12 hours.

With no current BMS, the glance reads `No BMS yet`. With a current BMS that has no saved snapshot,
it shows the name over `No data yet`.

The glance reads the saved data each time it appears, and projects it to the time it draws. It
never uses Bluetooth.

## Complication

The app publishes one complication, **Battery SoC** (short label **BATT**), as text such as `80%`.

- While the app runs, it publishes once for each new reading. It also publishes when the app leaves
  the screen, closes, or opens the list with a reading not yet published. The value is the estimate
  at the reading's time, which is normally the reading's SoC.
- While the app is closed, a background service publishes the glance's SoC every 15 minutes from
  the saved data, without Bluetooth. The app registers the service at launch if it isn't
  registered yet.
- The complication has no value with no current BMS, with no saved snapshot, or from 12 hours
  after the last snapshot.

## Storage

The app keeps its data in `Application.Storage`. Only the app writes it; the glance and the
background service read `bmses`, `last`, and `cycle-<key>`.

| Key | Value |
|---|---|
| `bmses` | The saved BMSes, most recently used first, as an array of `[key, name]` string pairs. A new BMS's key is the smallest number that no saved BMS uses, as a string, such as `"1"`. |
| `last` | The key of the current BMS. |
| `scan-<key>` | The BMS's Bluetooth scan result, which the app compares with each scan's results to recognize the BMS. |
| `cycle-<key>` | The BMS's cycle: up to 32 snapshots, oldest first, each an array of seven numbers. |

A snapshot's numbers are, in order:

| Index | Field | Unit |
|---|---|---|
| 0 | Time | UTC seconds |
| 1 | Remaining capacity | 10 mAh |
| 2 | Nominal capacity | 10 mAh |
| 3 | SoC | Percent, as the BMS reports it |
| 4 | Mean current of the session | 10 mA, negative while discharging |
| 5 | Voltage | 10 mV |
| 6 | State | `0` Discharging, `1` Charging, `2` Full, `3` Disconnected, `4` Empty |

- The app skips a pair that isn't two strings, and a snapshot that isn't seven numbers with a
  positive nominal capacity and a state from 0 to 4. A `bmses` that isn't an array reads as no
  BMS, and a `last` that names no saved BMS means that no BMS is current.
- Forgetting a BMS deletes its `scan-<key>` and `cycle-<key>`, and `last` if it names that BMS. A
  new BMS that reuses a key first deletes any `cycle-<key>` or `last` left under it.
- The live build has no settings. The mock build has one, `mockScenario`, the number of the
  scenario to replay.

## Alerts and messages

| What you see | Where | Why |
|---|---|---|
| `Connecting...` alone | Main page | No reading this session, and no saved snapshot or no current BMS. |
| `Connecting...` alone | Details page | No reading this session. |
| A red dot | Main and Details pages | 10 s or more of trying, or Bluetooth not responding. |
| A protection in bold red, such as `Cell undervoltage` | Main page, while it shows a reading | A protection bit from 0 to 12 is set in the reading; the lowest set bit names it. A switched-off output, if any, shows under it in gray. |
| `Discharge off`, `Charge off`, or `Outputs off` in bold red | Main page, while it shows a reading | An output is off, with no protection set. |
| `Bluetooth not responding` over `Restart the watch` | Main page | The watch didn't confirm the profile registration or a scan change within 5 s, or reported a failure. A protection or output alert takes the bottom lines first. |
| `No BMS found` over `Still searching` | BMS list | 10 s with no row. |
| `No BMS yet` | Glance | No current BMS. |
| `No data yet` | Glance | The current BMS has no saved snapshot. |
| `Last seen` and the age, in gray | Main page and glance | 12 hours or more since the last snapshot. |
| No value | Complication | No current BMS, no saved snapshot, or 12 hours or more since the last snapshot. |

The protection bits, from 0 to 12, read `Cell overvoltage`, `Cell undervoltage`,
`Pack overvoltage`, `Pack undervoltage`, `Charge overheat`, `Charge too cold`,
`Discharge overheat`, `Discharge too cold`, `Charge overcurrent`, `Discharge overcurrent`,
`Short circuit`, `BMS chip error`, and `Outputs locked`.

## Limitations

- The app connects to one BMS at a time, runs on the Venu 3 only, and is in English only.
- The app reads only the BMS's basic information, so it shows no cell voltages.
- A BMS that you choose becomes current only with its first reading. Until then, the glance and the
  complication show the previous BMS, or `No BMS yet` and no value for your first choice.
- After the app connects to another chosen BMS, it doesn't return to the current one until the next
  search, even when the current one appears.
- The estimate assumes that the rate stays as it was. It projects the SoC from the BMS's own SoC,
  but the time left from the remaining capacity, so when the two disagree, the SoC can read `0%`
  while time is still left.
- A BMS that reports a nominal capacity of 0 shows live readings with no time left, and has no
  estimate: the complication has no value, even while the app is live, and between visits, the
  glance reads `No data yet`.
- While the app is closed, the complication can lag the glance by up to 15 minutes.
- Only the watch can confirm the Bluetooth behavior: in the simulator, nothing runs the live
  Bluetooth link past its profile registration. This covers connecting, reading, a dropped
  connection, and the watch's reconnect.
- The Connect IQ SDK allows three Bluetooth profiles and doesn't say whether a registration
  outlives an app run. If the watch refuses the app's registration, the main page shows
  `Bluetooth not responding`.

For a checklist to run on the watch, see the [watch acceptance test](watch-test.md).

## Simulator notes

The mock build replaces Bluetooth with a replay of a scenario in `resources-mock/scenarios/`,
picked by its `mockScenario` setting, which `make sim` and `make shot` set from `SCENARIO`. See the
README's [Build and test](../README.md#build-and-test). A scenario seeds Storage when the app starts
with no BMS saved. Its keys are the following:

- `bmses`: each BMS's name, a `handle` string that stands in for its scan result, whether it's
  `chosen`, its signal as `rssi`, absent for a BMS out of range, and a chosen BMS's `cycle` as
  `[seconds before launch, remaining, nominal, SoC, current, voltage]` arrays. The first chosen BMS
  is current.
- `frames`: the replies, as hex, answered in order.
- `then`: what follows the last frame: `repeat` it, stay `silent`, or `drop` the connection.
- `delays`: the replay's delays in ms. A negative delay never comes.

| `SCENARIO` | File | What it shows |
|---|---|---|
| 0 | `p1` | `Connecting...`, with the red dot from 10 s |
| 1 | `p2` | Live, discharging at 37% |
| 2 | `p3` | Live, charging at 60% |
| 3 | `p4` | Live, `Full` |
| 4 | `p5` | Live, `Disconnected` |
| 5 | `p6` | Live, discharging at 8%, with a red ring |
| 6 | `p7` | One reading, then no replies |
| 7 | `p8` | One reading, then a dropped connection |
| 8 | `p9` | A muted estimate 2 hours on |
| 9 | `p10` | An estimate 20 minutes on |
| 10 | `p11` | A projected `Full`, 8 hours on |
| 11 | `p12` | A projected `Empty`, 3 hours on |
| 12 | `p13` | `Full` in gray, 12 hours on |
| 13 | `p14` | Live, `Cell undervoltage` over `Discharge off` |
| 14 | `p15` | `Bluetooth not responding` under an estimate |
| 15 | `p16` | Live, with two chosen BMSes, so the name shows |
| 16 | `e1` | Details of a live reading |
| 17 | `e2` | Details with cells 3 and 5 balancing |
| 18 | `e3` | Details before the first reading |
| 19 | `e4` | Details with a temperature below zero and the charge off |
| 20 | `l1` | The list, `Searching...` |
| 21 | `l2` | The list with two BMSes, the current one marked |
| 22 | `l3` | The list, `No BMS found` |
| 23 | `g1` | The glance, a discharge 20 minutes on |
| 24 | `g2` | The glance, a muted discharge 4 hours on |
| 25 | `g3` | The glance, a charge 20 minutes on |
| 26 | `g4` | The glance, a projected `Full` |
| 27 | `g5` | The glance, a projected `Empty` |
| 28 | `g6` | The glance, `Full` in gray |
| 29 | `g7` | The glance, `No BMS yet` |
| 30 | `g8` | The glance, `No data yet` |

- With **Settings > Glance Launch Mode > Launch in Glance Mode** on, as on the shared simulator,
  `make shot` captures the glance. To capture a page, click the glance to open the app. For the
  Details page, also swipe up; for the list in scenario 21, also press START. In the simulator
  window, the glance is at (330, 317) and BACK at (563, 601), in points from the window's top-left
  corner. A swipe up is a press at (318, 560), several drag events, and a release at (318, 260).
  Bring the simulator to the front first: a synthetic click on a simulator in the
  background can do nothing. Switching the menu to normal mode by script works only some of the
  time.
- Run `make restart-sim` before each scenario. A running simulator keeps the app's settings in
  memory, so a new `mockScenario` doesn't take, and the run replays the previous scenario.
- A scenario seeds Storage only when the app runs, so a glance scenario, 23 to 30, shows its data
  only after the app has run once. Run the scenario, click the glance to open the app, and click
  BACK, which leaves the simulator on its launch screen rather than the glance. Then run
  `make shot` with no `SCENARIO`, which keeps Storage. The scenario's times count from the click
  that opened the app.
- Scenarios 6, 7, 9 to 12, 14, and 22 reach their state only after 5 s or more, so pass a `WAIT`
  above the default 5. Scenarios 20, 22, and 29 are the same empty scenario, told apart by when you
  capture them.
- The simulator doesn't confirm the live build's profile registration, so nothing in the simulator
  runs the live Bluetooth link past `registerProfile`. In one simulator session, repeated launches
  of a build that registers a profile can make `registerProfile` throw
  `ProfileRegistrationException: Too Many Profiles`; `make restart-sim` clears it.
- When every test fails, `make test` prints `error: no tests ran`. The summary line above it is
  right, and the command still fails.

Code comments cite the plan's rulings and tables, such as `R14`, `D7`, or `S3`, and the probe's
questions. They refer to `docs/plan.md` and `docs/probe.md` as of commit `06bbc1b`, in git history.
