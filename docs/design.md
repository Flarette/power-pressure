# Power Pressure design

> **Settled on 21 October 2026.** All 21 questions are answered; see
> [Decisions](#decisions). No open questions remain. The screens are in
> [screens.html](screens.html).

Power Pressure shows your battery's state of charge, power, and time left on
a Garmin Venu 3. It's a Connect IQ watch app with a glance. The watch reads
the battery's JBD BMS over Bluetooth Low Energy (BLE) only while the app is
open. At all other times it shows an estimate built from earlier readings.

## Use

The battery backs up the mains. While the mains are on, it charges and then
stays full, topped up by the charger. During a blackout it discharges; the
inverter alone draws about 30 W, so a connected battery is never at rest. Blackouts usually last 4
to 6 hours, sometimes longer, and follow no pattern. The mains sometimes come
back for about 15 minutes and drop again.

## Why

The phone app shows the BMS's numbers, but only on the phone, only within
Bluetooth range, and only as a live reading. During a blackout the question
is how long the battery will last, and the answer should be on the wrist,
even away from the battery.

## Goals

- Show the practical numbers: state of charge (SoC) in percent, charging or
  discharging power in watts, and the time until empty or full.
- Keep BLE use short. A BLE connection costs watch battery, needs the watch
  near the battery, and blocks the phone app, because the BMS accepts one
  connection at a time.
- When the BMS is out of reach, show a useful estimate, and show by color how
  old the data behind it is.

Not in scope: cell voltages, BMS settings, and any command that writes to the
BMS, such as switching the charge or discharge output.

## App view

The screen has four zones. The [mockup](screens.html) shows each state.

| Zone | Shows |
|---|---|
| Ring | SoC as a 270° arc, open at the bottom, colored by SoC zone. |
| Top line | The BMS name when more than one is saved, then the data's age: `Live`, `Updated 20 min ago`, or `Last seen 8 h ago`. |
| Center | SoC, then the direction and power, then the time left. |
| Bottom, inside the ring's opening | What the BLE link is doing: voltage and current while live, `Connecting...`, `Scanning...`, `BMS not found`, or `Connection lost`, with `Tap to reconnect`. |

### Colors

**SoC zones.** The ring shows how much charge is left, not the
direction, because the center text already shows the direction.

| SoC | Ring |
|---|---|
| Above 40% | Green |
| 15% to 40% | Orange |
| Below 15% | Red |

**State.** Only the state word and its triangle carry a state color, chosen
so it doesn't clash with the zones: blue for `Charging` and `Full`, violet
for `Discharging`, and blue-gray for `Disconnected`. The watts
are white, like the other numbers. `Full` and `Disconnected` have no watts
or time left, so the word stands alone, larger and centered.

**Freshness.** Age is measured from the last snapshot. An estimate
looks like a reading apart from its colors and the missing `Live` mark: no
`~`, and the power line doesn't say `avg`. While live, the watts change with
every reading, which also tells you the data is live.

| Age | Colors | Values |
|---|---|---|
| Live | Full | Readings |
| Under 60 min | Full | Projected |
| From 60 min until the projection runs out | Muted versions of the same colors | Projected |
| After the projection runs out | Gray | The last known values, and when the projection ran out |

A projection runs out when it reaches empty while discharging, or 12 h after
the last snapshot, whichever comes first. A charging projection that reaches
full becomes `Full`. `Full` and `Disconnected` hold their SoC and run
out at 12 h.

The direction is drawn as a small triangle, because the watch fonts may lack
arrow characters.

### States

| State | Top line | Center | Bottom |
|---|---|---|---|
| First run | | `No BMS yet` | `Scanning...` |
| Live, discharging | `● Live` | `37%`, `Discharging · 197 W`, `6 h 7 min left` | `26.08 V · 7.54 A` |
| Live, charging | `● Live` | `60%`, `Charging · 548 W`, `Full in 2 h 30 min` | `27.40 V · 20.00 A` |
| Live, full | `● Live` | `100%`, `Full` | `28.40 V · 0.14 A` |
| Live, disconnected | `● Live` | `64%`, `Disconnected` | `26.40 V · 0.00 A` |
| Live, low | `● Live` | `12%` on a red ring, `Discharging · 225 W`, `1 h 42 min left` | `25.60 V · 8.80 A` |
| Recent, BMS not found | `Updated 20 min ago` | `35%`, `Discharging · 197 W`, `5 h 47 min left`, in full colors | `BMS not found` / `Tap to reconnect` |
| Stale, connecting | `Updated 2 h ago` | `25%`, `Discharging · 197 W`, `4 h 7 min left`, in muted colors | `Connecting...` |
| Connection lost | `Updated just now` | The estimate from the session that just ended | `Connection lost` / `Tap to reconnect` |
| Live, protection active | `● Live` | `2%`, `Disconnected` | `Cell undervoltage` in red over `Discharge off` |
| Full, projected | `Updated 8 h ago` | `100%`, `Full`, in muted colors | `BMS not found` / `Tap to reconnect` |
| Projection ran out | `Last seen 3 h ago` | `12%`, `Discharging at 20:00`, `Projected empty at 21:42`, in gray | `BMS not found` / `Tap to reconnect` |

The gray screen keeps the last known values and says why it stopped:
`Projected empty at 21:42`, or `No estimate after 12 h`.

### Input

| Input | Action |
|---|---|
| Tap the screen | Reconnect to this page's BMS, when it isn't live. |
| START | Scan for BMSes for 10 s, save any new ones, and connect to this page's BMS if the scan sees it. |
| Swipe up or down | Switch between saved BMSes. |
| Hold BACK | Open a menu with `Forget this BMS`. |
| BACK | Close the app. It saves each session's snapshot and releases the BMS so the phone app can connect. |

## Glance

The glance shows the BMS you last viewed in the app. It reads only stored
data, never opens a BLE connection, and projects the estimate to the moment
it appears, with the same colors as the app view.

| Row | Left | Right |
|---|---|---|
| 1 | The BMS's name | |
| 2 | SoC bar in the zone color | SoC, such as `35%` |
| 3 | Direction triangle and time left, such as `5 h 47 min left` | Rate of change in gray, such as `-6.0%/h` |
| 4 | The data's age, such as `Updated 20 min ago` | |

The rate is the cycle's rate as a share of the nominal capacity per hour:
`-6.0%/h` at 7.54 A from 125.00 Ah, `+16.0%/h` at 20 A. It's hidden for
`Full` and `Disconnected`, and when the projection has run out.

## Finding the BMS

The app doesn't need the BMS's address in advance.

- **Discovery.** The first time the app opens, and whenever you press
  START, it scans for 10 s. It keeps each advertisement whose name starts
  with `JBD-` or that lists service `FF00`, and saves its scan result
  together with its name. Connect IQ can store a `ScanResult` since API
  level 3.2.0.
- **Reconnect.** When the app opens later, it calls `pairDevice` on the
  saved scan result, with no scan of its own. The watch's BLE system then
  connects as soon as it hears the BMS advertise. This is as direct as BLE
  gets: the watch still has to hear the BMS, but the app doesn't scan and
  sort through results. If no connection comes within 15 s, the app calls
  `unpairDevice`, which stops the search.
- **Address.** Connect IQ can test a scan result's address with
  `hasAddress` but has no call that returns it. This BMS's advertisement
  carries the address anyway: its manufacturer data is the address with the
  bytes reversed. nRF Connect shows company ID `0xBBCC` and data
  `0xAA37C1A4`, which is `CC BB AA 37 C1 A4`, the reverse of
  `A4:C1:37:AA:BB:CC`. The app rebuilds the address from
  `getManufacturerSpecificDataIterator`, confirms it with `hasAddress`, and
  keys the BMS's storage by it, so renaming the BMS keeps its history. If
  the watch doesn't receive the manufacturer data, the app falls back to
  `ScanResult.equals` to recognize a saved BMS.
- **Names.** The app shows the advertised name, not the address. Two BMSes
  of the same model both advertise `JBD-SP16S020-L8S`; rename one with the
  **Bluetooth name** field in the JBD app. The app updates the saved name
  when a scan or connection reports a new one.

## Connection

```mermaid
sequenceDiagram
    participant App
    participant BLE as Watch BLE
    participant BMS
    App->>BLE: registerProfile(FF00: FF01 + CCCD, FF02)
    BLE-->>App: onProfileRegister
    alt saved BMS
        App->>BLE: pairDevice(saved scan result), 15 s timer
    else discovery (first run or START)
        App->>BLE: setScanState(SCANNING), 10 s timer
        BLE-->>App: onScanResults: save JBD BMSes
        App->>BLE: setScanState(OFF), pairDevice(this page's BMS)
    end
    BLE-->>App: onConnectedStateChanged(CONNECTED)
    App->>BMS: write CCCD 01 00
    BMS-->>App: onDescriptorWrite
    loop every 5 s while the page is open
        App->>BMS: write DD A5 03 00 FF FD 77 to FF02
        BMS-->>App: 2 notifications on FF01, reassembled into 1 frame
    end
```

- **One request at a time.** The SDK docs don't say whether GATT requests can
  overlap, so each request starts from the previous one's callback.
- **Not found.** A BLE peripheral usually stops advertising while another
  device is connected to it, so `BMS not found` also covers the phone app
  holding the connection.
- **Reply timeout, 2 s.** The BMS sleeps after 1 minute without current,
  communication, or balancing, and a request wakes it. The app resends a
  request up to 3 times, then shows `Connection lost` and releases the BMS.
- **On close, page switch, or disconnect**, the app saves the session's
  snapshot and calls `unpairDevice`.
- **One live BMS at a time.** Only the BMS on the visible page
  connects; a swipe releases it and connects the next one.

## Readings, snapshots, and cycles

- A **reading** is one decoded `0x03` reply: time, voltage, current,
  remaining capacity, nominal capacity, and SoC. Power is voltage times
  current.
- A **session** is one live connection, from the first reading to the last.
- A **snapshot** sums up one session: the last reading's time, remaining
  capacity, nominal capacity, SoC, and voltage, plus the session's **mean**
  current. While the session runs, the app overwrites its snapshot in Storage
  every 60 s, so a crash loses at most a minute.
- A snapshot's **state** comes from its mean current and SoC:

  | Mean current | SoC 99% or more | SoC below 99% |
  |---|---|---|
  | Below -0.5 A | Discharging | Discharging |
  | -0.5 A to +0.5 A | Full | Disconnected |
  | Above +0.5 A | Full | Charging |

  The inverter's 30 W is about 1.2 A at 26 V, so a blackout always reads as
  discharging, even with nothing else on. SoC from 99% shows as `100%`, so
  the charger's top-up and the battery's self-discharge at full make no
  noise.
- A **cycle** is the run of snapshots that the estimate uses. Each BMS has
  its own.

Instantaneous current is noisy: a fridge compressor or a kettle flips it
within seconds. One snapshot per session, with a mean current and a dead
band, keeps that noise from splitting cycles.

### Cycle rules

When a session ends, the app compares its snapshot with the cycle's last one.
Remaining capacity, not SoC, decides a bounce, because SoC is a whole number
and capacity has a resolution of 10 mAh. The tolerance is 1% of the nominal
capacity, so a BMS recalibration doesn't count as a bounce.

```text
append(snapshot)
  last = cycle.last
  if cycle is empty
    start a new cycle with snapshot
  else if snapshot.time - last.time > 12 h
    start a new cycle with snapshot      # a charge may hide in the gap
  else if snapshot.state differs from last.state
    start a new cycle with snapshot      # the state changed
  else if the state is discharging
          and snapshot.capacity > last.capacity + tolerance
    start a new cycle with snapshot      # a charge happened in between
  else if the state is charging
          and snapshot.capacity < last.capacity - tolerance
    start a new cycle with snapshot      # a discharge happened in between
  else
    add snapshot to the cycle
```

A `Full` or `Disconnected` snapshot starts its own cycle, because the app
can't know when the next discharge began. Take a `Full` snapshot at
08:00 and a blackout from 14:00. If that snapshot stayed in the cycle, a
discharging snapshot at 15:00 would spread one hour's 6% over seven hours, a
rate of 0.9%/h in place of 6%/h.

A short return of the mains between two discharging snapshots can add less
charge than the battery loses before the next snapshot. The capacity then
still falls, the app can't see the charge, and the average discharge comes
out lower than it was.

### Estimate

```text
rate(cycle)                          # amperes; negative while discharging
  if cycle spans at least 10 min
    return (last.capacity - first.capacity) / (last.time - first.time)
  return last.meanCurrent             # one session only: less certain

estimate(cycle, now)
  elapsed = now - last.time
  if elapsed > 12 h
    return last known values, "No estimate after 12 h"
  if state is Full or Disconnected
    return last known values, projected flat
  capacity = last.capacity + rate * elapsed
  if discharging and capacity <= 0
    return last known values, "Projected empty at <time>"
  if charging and capacity >= nominal
    return Full
  soc      = capacity / nominal * 100        # 99% or more shows as 100%
  power    = rate * last.voltage
  timeLeft = capacity / -rate              while discharging
           = (nominal - capacity) / rate   while charging
```

While live, the SoC and power come from the latest reading. The time left
comes from the cycle's rate, which includes the live session so far, and not
from the instantaneous current. The time to full is a straight line, so it
ignores the slower end of a charge.

### Worked example

The numbers are illustrative. The nominal capacity of 125.00 Ah is inferred
from the phone app's screenshot: 37% and 6 h 7 min left at 7.54 A.

| Step | Event | Cycle after the step | Screen |
|---|---|---|---|
| 0 | First open. Nothing saved. The scan finds the BMS. | empty | `No BMS yet`, `Scanning...` |
| 1 | Mon 09:00 to 09:02, live. Mean -7.54 A; last reading 46.12 Ah, 37%, 26.08 V. Snapshot A. | [A] | `37%`, `Discharging · 197 W`, `6 h 7 min left` (46.12 / 7.54; the cycle is too short, so the rate is A's mean current) |
| 2 | Mon 09:22, not found. 20 min since A. | [A] | Full colors. `35%` (46.12 - 7.54 × 0.33 = 43.61 Ah), `197 W`, `5 h 47 min left` |
| 3 | Mon 11:02, not found. 2 h since A. | [A] | Muted colors. `25%` (31.04 Ah), `197 W`, `4 h 7 min left` |
| 4 | Mon 13:00, live. Mean -2.10 A; 36.12 Ah, 29%, 25.95 V. Same direction, capacity fell, gap 3 h 58 min. Snapshot B. | [A, B] | Rate (36.12 - 46.12) / 3.97 h = -2.52 A. `29%`, `Discharging · 54 W`, `14 h 20 min left` |
| 5 | Mon 17:00, not found. 4 h since B. | [A, B] | Muted colors. `21%` (26.04 Ah), `65 W`, `10 h 20 min left` |
| 6 | Mon 18:00, live. Discharging, 62.50 Ah (50%). Capacity rose by more than 1.25 Ah: the mains came back in between. Snapshot C. | [C] | Rate is C's mean current |
| 7 | Tue 09:00, live. Discharging, 52.00 Ah (42%). Gap of 15 h. Snapshot D. | [D] | Rate is D's mean current |
| 8 | Tue 12:00, live. Charging, mean +20.00 A, 75.00 Ah (60%), 27.40 V. Direction changed. Snapshot E. | [E] | `60%`, `Charging · 548 W`, `Full in 2 h 30 min` |
| 9 | Tue 20:00, not found. 8 h since E; the projection reached full at 14:30. | [E] | Muted. `100%`, `Full`, `Updated 8 h ago` |
| 10 | Wed 00:00, not found. 12 h since E. | [E] | Gray. `60%`, `Charging at 12:00`, `No estimate after 12 h` |

## BMS protocol

From JBD's "Software board general protocol V4" and the SP16S020 spec sheet,
both on the [JBD download page](https://jiabaida-bms.com/pages/download-files).

- **GATT:** service `0000ff00-0000-1000-8000-00805f9b34fb`; write to `ff02`;
  notifications on `ff01`. The Bluetooth module is a bridge to the board's
  UART, so the frames are the same as over a cable.
- **Request:** `DD A5 03 00 FF FD 77` reads basic information. The app sends
  no other command.
- **Reply:** `DD 03 <status> <length> <payload> <checksum high> <checksum low>
  77`. Status `0x00` means success and `0x80` an error. The checksum is
  `(0x10000 - sum(status, length, payload)) & 0xFFFF`.
- **Payload fields, big-endian:**

  | Offset | Field | Unit |
  |---|---|---|
  | 0 | Total voltage | 10 mV |
  | 2 | Current, signed: positive while charging | 10 mA |
  | 4 | Remaining capacity | 10 mAh |
  | 6 | Nominal capacity | 10 mAh |
  | 8 | Cycle count | |
  | 10 | Production date: `(year - 2000) << 9 \| month << 5 \| day` | |
  | 16 | Protection status bits | |
  | 18 | Software version: `0x25` is 2.5 | |
  | 19 | SoC | % |
  | 20 | Bit 0: charge switch on; bit 1: discharge switch on | |
  | 21 | Cell count | |
  | 22 | Temperature sensor count, N | |
  | 23 | N temperatures | 0.1 K, offset 2731 |

  Newer firmware may add bytes after the temperatures, so the decoder reads
  the length byte and ignores what it doesn't know.
- **Test vector** from the protocol document, checked by hand: the reply
  `DD 03 00 1B 17 00 00 00 02 D0 03 E8 00 00 20 78 00 00 00 00 00 00 10 48 03 0F 02 0B 76 0B 82 FB FF 77`
  decodes to 58.88 V, 0.00 A, 7.20 of 10.00 Ah, SoC 72%, both switches on, 15
  cells, and 2 sensors at 20.3 °C and 21.5 °C, with checksum `0xFBFF`.

A reply arrives in notifications of up to 20 bytes. The app appends them to a
buffer that a `DD` byte followed by a zero status resets, and completes the
frame at `4 + length + 3` bytes ending in `77`.

## Storage

| Key | Value |
|---|---|
| `bmses` | The saved BMSes, in page order: each a key and its name. The key is the address, or a counter when the address can't be read. |
| `scan-<key>` | One BMS's `ScanResult`, for reconnecting. App only: the glance never reads it. |
| `cycle-<key>` | Up to 32 snapshots for one BMS, each an array of numbers: time, remaining capacity, nominal capacity, SoC, mean current, voltage, state. When the cycle is full, the app drops the second-oldest snapshot, because the rate uses the first and the last. |
| `last` | The key and name of the BMS you last viewed. |

The glance reads `last`, `bmses`, and one BMS's cycle, so the estimate code
carries `(:glance)` and must stay well under the glance's memory limit of
about 60 kB. Keeping the scan results under their own keys keeps them, and
the Bluetooth types, out of the glance.

## Code layout

Modeled on token-pressure: a link object is injected, so unit tests and the
mock build need no BLE.

```text
source/
├── App.mc              # entry point: app view, glance, timer
├── Jbd.mc              # request bytes, checksum, reassembly, 0x03 decode
├── Link.mc             # the link and listener interfaces
├── BleLink.mc          # scan, pair, subscribe, write              (:live)
├── Cycle.mc            # snapshots, cycle rules, estimate          (:glance)
├── Format.mc           # durations, watts, ages                    (:glance)
├── Palette.mc          # zone, state, and freshness colors         (:glance)
├── Status.mc           # the link status a page shows
├── PageModel.mc        # what each page draws
├── GlanceModel.mc      # what the glance draws                     (:glance)
├── Stored.mc           # Storage keys and the glance's reads       (:glance)
├── BmsStore.mc         # saved BMSes, their scan results and cycles
├── BmsSession.mc       # discovery, polling, timeouts, snapshots
├── BatteryView.mc      # one page per BMS
├── BatteryDelegate.mc  # tap, START, swipe, menu, BACK
└── BatteryGlance.mc    # glance                                    (:glance)
source-probe/           # the probe build for the watch facts
source-mock/
├── MockLink.mc         # replays scenario frames on a Timer        (:mock)
├── FakeLink.mc         # records calls for unit tests              (:test)
└── *Test.mc
resources-mock/scenarios/   # one per state, plus two BMSes
```

[plan.md](plan.md) splits this into twelve work packages.

## Testing

- **Unit tests:** checksum and request bytes; reassembly from 20-byte chunks;
  decoding the test vector; each cycle rule; the estimate, using the worked
  example as cases; the color for each zone and age; formatting of durations
  and ages. Functions take `now` as a parameter.
- **Simulator:** the mock build replays scenarios for screenshots of each
  state. The SDK docs don't explain BLE in the simulator, so real BLE gets
  tested on the watch.
- **Watch:** a probe build answers the questions in
  [To check on the watch](#to-check-on-the-watch) before the session code
  is written.

## Defaults

These aren't open questions. Say so if one is wrong.

- The app is named Power Pressure. Its launcher icon is a battery outline
  with a green fill, on black.
- The app runs on the Venu 3 only, with `minApiLevel` 3.2.0, which storing a
  `ScanResult` needs.
- Times such as `at 12:00` follow the watch's 12-hour or 24-hour setting.
- Time left reads `42 min left` under an hour, `6 h 7 min left` under a day,
  and `2 d 3 h left` beyond. Power is in whole watts.
- A session with at least one complete reading makes a snapshot.
- If the first scan finds nothing, the screen says `No BMS found` over
  `Press START to scan`.
- START while live ends the session, saves its snapshot, scans, and then
  reconnects to the page's BMS.
- The app saves up to 8 BMSes, in the order it found them.
- The glance falls back to the first saved BMS when you haven't viewed one
  yet or forgot the last one, and shows `No BMS yet` when none is saved.
- A name too long for its line is cut short with `...`.

## To check on the watch

- Whether `pairDevice` on a scan result saved by an earlier run connects.
  If it doesn't, the app scans and matches the saved result with
  `ScanResult.equals`.
- Whether the watch receives the name and the manufacturer data. The
  advertisement adds up to 33 bytes, more than the 31 of a legacy
  advertising packet, so part of it comes in a scan response, which Connect
  IQ may not request. The fallbacks are `Device.getName()` after connecting
  and `ScanResult.equals`.
- Whether a tap and START reach the app as different events.
- Whether the Venu 3 sends an open watch app back to the watch face on its
  own. If it doesn't, polling every 5 s needs a stop condition.
- Whether the BMS advertises while the phone app is connected to it.
- Whether replies arrive as 20-byte notifications, and whether the first
  request after the BMS sleeps gets an answer.

## Alternatives considered

| Alternative | Why it lost |
|---|---|
| A data field shown during activities | The owner wants an app with the practical numbers at any time, not only during an activity. |
| The BMS address set in `properties.xml` | Phone settings can't edit a sideloaded app, so each new BMS would need a rebuild. The advertisement carries the address anyway. |
| A snapshot every minute while live | Noisy instantaneous current would split cycles (decision 1). |
| Time left from the instantaneous current, as the JBD app does | It jumps whenever a load switches on (decision 4). |
| A glance that connects | Every glance view would cost a scan (decision 5). |
| Background refresh every 5 minutes or more | Costs watch battery and briefly blocks the phone app each time (decision 7). |
| `~` on estimates | Color already marks old data, and the extra glyph adds noise. |
| A ring colored by direction | The ring shows how much is left; the center text already shows the direction. |
| Gray after a fixed 6 h | What matters is how long the battery lasts, not how long a blackout lasts (decision 17). |
| A dead band of ±2 A | It would hide a blackout with only the inverter and a router running, about 1.5 A (decision 19). |
| Readings with no current staying in a cycle | After a full battery, a discharge rate would spread over the hours spent full (decision 20). |
| Gray when a charging projection reaches full | Full is the steady state while the mains are on (decision 21). |

## Deferred

| Item | Reason |
|---|---|
| Background refresh | Kept out to save watch battery; revisit if estimates prove too coarse. |
| Cell voltages and temperatures | Not needed for the practical numbers. |
| Commands that write to the BMS | The app is read-only on purpose. |
| Several BMSes live at once | One connection keeps BLE use short; the connection limit is unmeasured. |
| Detecting short mains returns during a blackout | Nothing in the readings shows them. |
| A charge taper in the time to full | A straight line is good enough for now. |
| Other watches and a store release | The owner uses a sideloaded build on a Venu 3. |

## Decisions

All decided on 21 October 2026.

| # | Decision |
|---|---|
| 1 | One snapshot per connection session, with the session's mean current. |
| 2 | The battery is charged from the mains; see [Use](#use). |
| 3 | A mean current within ±0.5 A means no current: `Full` or `Disconnected`, by decisions 18 and 19. Decision 20 makes it break a cycle. |
| 4 | While live, the time left comes from the cycle's rate, not the instantaneous current. |
| 5 | The glance reads stored data only and never connects. |
| 6 | A tap reconnects. START scans for BMSes. |
| 7 | No background refresh in this version. |
| 8 | Voltage and current show only while live. |
| - | No `~` on estimates. Color marks old data: muted from 60 min after the last snapshot, gray when it's too old to project. |
| - | The ring colors SoC zones; the center text alone shows the direction. |
| 12 | The advertisement's manufacturer data holds the address, bytes reversed. The app shows the name, which you can change in the JBD app. |
| - | The power line never says `avg`. Estimates and readings look alike apart from their colors and the `Live` mark. |
| - | Only the direction word and triangle carry a direction color; the watts are white, muted, or gray with the other numbers. |
| - | The glance shows the BMS you last viewed in the app, titled with its name, not `Battery`. |
| - | The glance shows the rate in percent per hour under the SoC, smaller and gray. |
| 9 | Full colors under 60 min, then muted. A gap of more than 12 h starts a new cycle. Decision 17 replaced the fixed 6 h limit. |
| 10 | Ring zones: green above 40%, orange from 15% to 40%, red below 15%. |
| 11 | State word colors: blue for `Charging` and `Full`, violet for `Discharging`, blue-gray for `Disconnected`. |
| 13 | Discovery scans for `FF00`, recognizes each BMS by the address in its advertisement, and saves its scan result; later launches reconnect with `pairDevice` and no app scan. |
| 14 | One page per saved BMS, swipe to switch, the name on top when more than one is saved, and only the visible page's BMS connects. |
| 15 | Hold BACK for a menu with `Forget this BMS`, which deletes its scan result and its cycle. |
| 16 | While live, an active protection state or a switched-off output replaces voltage and current on the bottom line, in red. Estimates don't show it. |
| 17 | Estimates turn gray when the projection reaches empty, or 12 h after the last snapshot, whichever comes first. The gray screen keeps the last known values and says when the projection ran out. |
| 18 | From 99% SoC and not discharging, the screen shows `100%` and `Full`, with no watts or time left. While discharging, it shows `Discharging`, even at 100%. |
| 19 | Below 99% with no current, the screen shows `Disconnected`, with no watts or time left. The dead band stays at ±0.5 A, below the inverter's 1.2 A. |
| 20 | Any change of state among `Charging`, `Discharging`, `Full`, and `Disconnected` starts a new cycle. |
| 21 | A charging projection that reaches full shows `Full`, muted, until 12 h after the snapshot. |

