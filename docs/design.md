# Power Pressure design

> **Revised on 22 October 2026 after the watch probe; the revision waits for
> the owner's review of the screens.** The first version was settled on
> 21 October; [Decisions](#decisions) lists both rounds. The screens are in
> [screens.html](screens.html).

Power Pressure shows your battery's state of charge, power, and time left on
a Garmin Venu 3. It's a Connect IQ watch app with a glance. The watch reads
the battery's JBD BMS over Bluetooth Low Energy (BLE) only while the app is
on screen. At all other times it shows an estimate built from earlier
readings.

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

Not in scope: cell voltages (version 2), BMS settings, and any command that
writes to the BMS, such as switching the charge or discharge output.

## App view

The app has three screens. The [mockup](screens.html) shows each state.

- **Main page:** the current BMS's charge, power, and time left.
- **Details page,** a swipe up from the main page: the rest of what the BMS
  reports.
- **BMS list,** opened with START: the BMSes advertising now.

The current BMS is the last one that was live. The main page has four zones:

| Zone | Shows |
|---|---|
| Ring | SoC as a 270° arc, open at the bottom, colored by SoC zone. |
| Top line | The BMS name when more than one has been chosen, then a dot for the connection and the data's age: `Live`, `Updated 20 min ago`, or `Last seen 8 h ago`. |
| Center | SoC, then the direction and power, then the time left. |
| Bottom, inside the ring's opening | Voltage and current from a live session, a protection alert, or `Bluetooth not responding`. Otherwise empty. |

Two page dots on the left show the main page and the Details page.

### Connection dot

The app keeps trying to reach the current BMS for as long as it's on
screen, so the page needs no messages about it. The dot before the top
line's text says how it's going:

| Dot | Means | Top line |
|---|---|---|
| Green | Readings arrive. | `Live` |
| Orange | Trying: searching or connecting, or 2 replies in a row missed. Missed replies freeze the values on the latest reading. | `Live` when the values come from this session, otherwise the age |
| Red | Still trying after 10 s: the BMS wasn't found, or a dropped connection hasn't come back. The app keeps trying. | `Live` over frozen values, otherwise the age |

A dropped connection shows no message: the values freeze, and the dot turns
orange, then red. The watch face soon takes over an untouched app, which then
lets go of the BMS, so frozen values can't stay on screen for long.

### Colors

**SoC zones.** The ring shows how much charge is left, not the
direction, because the center text already shows the direction.

| SoC | Ring |
|---|---|
| Above 30% | Green |
| 10% to 30% | Orange |
| Below 10% | Red |

**State.** Only the state word and its triangle carry a state color, chosen
so it doesn't clash with the zones: blue for `Charging` and `Full`, violet
for `Discharging` and `Empty`, and blue-gray for `Disconnected`. The watts
are white, like the other numbers. `Full`, `Empty`, and `Disconnected` have
no watts or time left, so the word stands alone, larger and centered.

**Freshness.** Age is measured from the last snapshot. An estimate
looks like a reading apart from its colors and the missing `Live` mark: no
`~`, and the power line doesn't say `avg`. While live, the watts change with
every reading, which also tells you the data is live.

| Age | Colors | Values |
|---|---|---|
| Live | Full | Readings |
| Under 60 min | Full | Projected |
| From 60 min to 12 h | Muted versions of the same colors | Projected |
| From 12 h | Gray | The projection where it stopped at 12 h, with the state word alone |

A charging projection that reaches full becomes `Full`, and a discharging
one that reaches empty becomes `Empty`; each holds until 12 h after the
last snapshot. `Disconnected` holds its SoC. At 12 h the projection stops:
the screen turns gray and keeps the SoC and state it had then, with no
watts and no time left. After 12 h without data, the time left is a guess,
and the mains have likely changed state.

The direction is drawn as a small triangle, because the watch fonts may lack
arrow characters.

### States

| State | Top line | Center | Bottom |
|---|---|---|---|
| No data yet: a BMS just chosen, or Details before the first reading | | `Connecting...` alone | |
| Live, discharging | green `● Live` | `37%`, `Discharging · 197 W`, `6 h 7 min left` | `26.08 V · 7.54 A` |
| Live, charging | green `● Live` | `60%`, `Charging · 548 W`, `Full in 2 h 30 min` | `27.40 V · 20.00 A` |
| Live, full | green `● Live` | `100%`, `Full` | `28.40 V · 0.14 A` |
| Live, disconnected | green `● Live` | `64%`, `Disconnected` | `26.40 V · 0.00 A` |
| Live, low | green `● Live` | `8%` on a red ring, `Discharging · 225 W`, `1 h 8 min left` | `25.60 V · 8.80 A` |
| Replies missed | orange `● Live` | The latest reading, frozen | The latest voltage and current, frozen |
| Opening, searching | orange `● Updated 2 h ago` | `25%`, `Discharging · 197 W`, `4 h 7 min left`, in muted colors | |
| Not found | red `● Updated 20 min ago` | `35%`, `Discharging · 197 W`, `5 h 47 min left`, in full colors | |
| Full, projected | red `● Updated 8 h ago` | `100%`, `Full`, in muted colors | |
| Empty, projected | red `● Updated 3 h ago` | `0%`, `Empty`, in muted colors | |
| No data for 12 h | red `● Last seen 12 h ago` | `100%`, `Full`, in gray | |
| Live, empty, protection active | green `● Live` | `0%`, `Empty` | `Cell undervoltage` in red over `Discharge off` |
| Bluetooth not responding | red `● Updated 20 min ago` | The estimate | `Bluetooth not responding` in red over `Restart the watch` |

`Empty` mirrors `Full`. With the mains off, the BMS cuts off at about
2.8 V a cell and reports 0% with no current: that reads `Empty` live, and a
discharging projection that reaches 0% reads `Empty` until 12 h.

`Bluetooth not responding` shows when the watch doesn't confirm the app's
Bluetooth setup (`registerProfile`) or a scan starting or stopping
(`setScanState`) within 5 s. A healthy watch confirms both within a second;
once, during the probe, it stopped confirming them until it restarted. A
connection attempt doesn't count: out of range, one never completes.

### Details page

A swipe up from the main page. It shows the current BMS's latest reading
from this session, with the same top line and dot as the main page. Before
the first reading, it shows `Connecting...` and nothing else, like a main
page with no data yet.

| Row | Example |
|---|---|
| Temperatures | `35.7 · 33.4 · 33.7 °C` |
| Capacity | `100.4 / 140.0 Ah` |
| Cycles | `16` |
| Charge and discharge switches | `On` and `On`, side by side |
| Balancing | `Cells 3 and 5`, or `Off` |

Cell voltages need a second request and wait for version 2, which may add
more detail pages.

### BMS list

START opens the list from the main page or the Details page. It scans for
as long as it's open and shows each BMS advertising now, strongest signal
first, with its name and its signal in dBm. The current BMS is marked. The
signal updates live, which also helps you find a spot where the watch
reaches the BMS.

- Tap a row to make that BMS current. The app goes back to the main page
  and connects at once, since the scan has just heard it.
- Opening the list releases the current BMS, because a connected BMS
  doesn't advertise. It appears in the list a few seconds later; in the
  probe, advertising resumed within seconds of a release.
- START clears the list and scans again.
- Until a BMS appears, the list says `Searching...`; after 10 s with none,
  `No BMS found` over `Still searching`.
- The first time the app opens, with no BMS chosen yet, it opens on the
  list.

### Input

| Input | Main page | Details page | BMS list |
|---|---|---|---|
| Tap the screen | Nothing | Nothing | Choose the tapped BMS. |
| START | Open the list. | Open the list. | Clear the list and scan again. |
| Swipe up or down | Go to Details. | Go back to the main page. | Scroll. |
| BACK | Close the app. | Go back to the main page. | Go back to the page it was opened from; on the first run, close the app. |

Closing the app, or the watch face taking over, saves the session's
snapshot and releases the BMS so the phone app can connect.

## Glance

The glance shows the current BMS, the last one that was live. It reads only
stored data, never opens a BLE connection, and projects the estimate to the
moment it appears, with the same colors as the app view.

The glance and the app are separate runs, so a scan started by the glance
couldn't hand the app a connection. Handing over a scan result through
Storage would make the app connect the slow way (see
[Connection](#connection)), while the app's own scan hears the BMS within a
second.

| Row | Left | Right |
|---|---|---|
| 1 | The BMS's name | |
| 2 | SoC bar in the zone color | SoC, such as `35%` |
| 3 | Direction triangle and time left, such as `5 h 47 min left` | Rate of change in gray, such as `-6.0%/h` |
| 4 | The data's age, such as `Updated 20 min ago` | |

The rate is the cycle's rate as a share of the nominal capacity per hour:
`-6.0%/h` at 7.54 A from 125.00 Ah, `+16.0%/h` at 20 A. It's hidden for
`Full`, `Empty`, and `Disconnected`, and from 12 h, when the projection has
stopped.

## Complication

The app publishes the SoC as a Connect IQ complication, so a watch face can
show it. The Venu 3 supports this (API 4.2.0): an app may publish up to four
complications, and watch faces subscribe to them.

| Field | Value |
|---|---|
| Value | The SoC the glance would show, as a short string such as `80%`: the live reading while live, the projection otherwise. No value from 12 h after the last snapshot. |
| Unit | None; the `%` is in the string |
| Long label | `Battery SoC` |
| Short label | `BATT` |
| Icon | The launcher icon's battery, as a 40 × 40 SVG |
| Access | Public, so Face It faces can use it |

It's also the glance's preview in a glance folder. A watch face that
supports it can launch the app when you hold the complication.

- **Staying current.** The app publishes with every reading while it's
  open. Between opens, a background service woken every 15 min republishes
  the projection from Storage. It never uses Bluetooth, so it doesn't block
  the phone app. The SDK doesn't say whether a background service may
  publish complications; the first build checks, and without it the value
  updates only when the app or the glance runs.
- **After 12 h** the page turns gray, but a watch face can't gray a number
  out, so the complication publishes no value.
- **A string, not a number.** The owner's watch face, Glance Ultra, shows a
  third-party complication's value as is, so the app publishes `80%` rather
  than `80` and a unit. Face It shows a string unchanged too, and is the
  test face.
- **Watch faces.** The SDK names Connect IQ watch faces and Face It as the
  faces that can show it; it doesn't say whether Garmin's built-in faces
  can.

## Finding the BMS

The app doesn't need the BMS's address, and can't get it: the watch
receives only the advertisement's flags, service `FF00`, and name.

- **Choosing.** The BMS list keeps each advertisement whose name starts
  with `JBD-` or that lists service `FF00`. Choosing one saves its scan
  result and name under a counter key, and makes it the current BMS. The
  app keeps up to 8 chosen BMSes and drops the least recently used for a
  ninth.
- **Recognizing.** A scan result that `equals` a saved one is the same BMS.
  In the probe, a fresh result matched the saved one in all seven launches,
  including after a watch restart. Only one battery was in range, so it's
  unproven that a second JBD battery wouldn't match the first.
- **Switching by itself.** When the app opens, it connects to the current
  BMS as soon as the scan hears it. If it doesn't hear it within 2 s but
  hears other BMSes you've chosen, it switches to the most recently used of
  those. It never switches to a BMS you haven't chosen.
- **Names.** The app shows the advertised name. Two BMSes of the same model
  both advertise `JBD-SP16S020-L8S`; rename one with the **Bluetooth name**
  field in the JBD app. The app updates the saved name when a scan reports
  a new one.

## Connection

```mermaid
sequenceDiagram
    participant App
    participant BLE as Watch BLE
    participant BMS
    App->>BLE: registerProfile(FF00: FF01 + CCCD, FF02)
    BLE-->>App: onProfileRegister
    App->>BLE: setScanState(SCANNING)
    BLE-->>App: onScanResults: the current BMS, or another chosen one after 2 s
    App->>BLE: pairDevice(that scan result), scan still on
    BLE-->>App: onConnectedStateChanged(CONNECTED)
    App->>BLE: setScanState(OFF)
    App->>BMS: write CCCD 01 00
    BMS-->>App: onDescriptorWrite
    loop every 5 s while the app is on screen
        App->>BMS: write DD A5 03 00 FF FD 77 to FF02
        BMS-->>App: 3 notifications on FF01, reassembled into 1 frame
    end
```

- **Scan first, and keep scanning until connected.** The probe timed each
  way of connecting:

  | Way | Time to connect |
  |---|---|
  | `pairDevice` on a fresh result, scan still on | 1.1 s; 1 to 2 s by the owner's count |
  | `pairDevice` on a fresh result after stopping the scan | 4.2 to 14.8 s |
  | `pairDevice` on a saved result with no scan | 8.7 s, 28.9 s, and once a hang |

  After the hang, the watch answered no app's Bluetooth request until it
  restarted. So the app never calls `pairDevice` on a stored result.
- **Closing the app is the only cutoff.** No timeout ends a search, a
  connection attempt, or a reconnect; timeouts only change the dot. You can
  wait, or close the app.
- **One request at a time.** Each request starts from the previous one's
  write callback. Writes without response call back in about 50 ms.
- **Replies and resends.** A reply normally takes 0.1 to 0.3 s, and up to
  1.5 s at the edge of range. A request with no reply after 3 s is resent,
  until a reply comes or the connection drops. After about 35 minutes idle,
  the BMS ignored the first request and answered the resend.
- **Dropped connections.** The watch reports a drop 11 to 16 s after the
  last reply, keeps the pairing, and reconnects on its own when the BMS is
  back in range: about 80 s later in the probe, with no input. The app keeps
  the pairing and lets it.
- **The phone app.** The BMS doesn't advertise while the phone app holds
  it, and starts again within seconds of the phone app leaving the screen.
  To the watch, that looks the same as a BMS out of range, so the red dot
  covers both.
- **Leaving the screen.** On the Venu 3 an app keeps running behind the
  watch face: the probe kept polling there. The app releases the BMS when
  `AppBase.onInactive` reports that it left the screen, and scans again in
  `onActive`. Closing the app does the same.
- **One live BMS at a time.** Choosing another BMS releases the current one
  first.

## Readings, snapshots, and cycles

- A **reading** is one decoded `0x03` reply: time, voltage, current,
  remaining capacity, nominal capacity, and SoC. Power is voltage times
  current.
- A **session** runs while the app stays on screen with the same BMS, from
  the first reading to the last. A drop that the watch restores doesn't end
  it.
- A **snapshot** sums up one session: the last reading's time, remaining
  capacity, nominal capacity, SoC, and voltage, plus the session's **mean**
  current. While the session runs, the app overwrites its snapshot in Storage
  every 60 s, so a crash loses at most a minute.
- A snapshot's **state** comes from its mean current and SoC:

  | Mean current | SoC 99% or more | SoC 1% to 98% | SoC 0% |
  |---|---|---|---|
  | Below -0.5 A | Discharging | Discharging | Empty |
  | -0.5 A to +0.5 A | Full | Disconnected | Empty |
  | Above +0.5 A | Full | Charging | Charging |

  `Empty` mirrors `Full`: charging at 0% stays `Charging`, as discharging
  at 100% stays `Discharging`.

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
  elapsed = min(now - last.time, 12 h)       # gray from 12 h, frozen there
  if state is Full, Empty, or Disconnected
    return last known values, projected flat
  capacity = last.capacity + rate * elapsed
  if discharging and capacity <= 0
    return Empty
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
| 0 | First open. Nothing chosen yet, so the app opens on the BMS list, and you choose the BMS. | empty | The list, then `37%` once live |
| 1 | Mon 09:00 to 09:02, live. Mean -7.54 A; last reading 46.12 Ah, 37%, 26.08 V. Snapshot A. | [A] | `37%`, `Discharging · 197 W`, `6 h 7 min left` (46.12 / 7.54; the cycle is too short, so the rate is A's mean current) |
| 2 | Mon 09:22, not found. 20 min since A. | [A] | Full colors. `35%` (46.12 - 7.54 × 0.33 = 43.61 Ah), `197 W`, `5 h 47 min left` |
| 3 | Mon 11:02, not found. 2 h since A. | [A] | Muted colors. `25%` (31.04 Ah), `197 W`, `4 h 7 min left` |
| 4 | Mon 13:00, live. Mean -2.10 A; 36.12 Ah, 29%, 25.95 V. Same direction, capacity fell, gap 3 h 58 min. Snapshot B. | [A, B] | Rate (36.12 - 46.12) / 3.97 h = -2.52 A. `29%`, `Discharging · 54 W`, `14 h 20 min left` |
| 5 | Mon 17:00, not found. 4 h since B. | [A, B] | Muted colors. `21%` (26.04 Ah), `65 W`, `10 h 20 min left` |
| 6 | Mon 18:00, live. Discharging, 62.50 Ah (50%). Capacity rose by more than 1.25 Ah: the mains came back in between. Snapshot C. | [C] | Rate is C's mean current |
| 7 | Tue 09:00, live. Discharging, 52.00 Ah (42%). Gap of 15 h. Snapshot D. | [D] | Rate is D's mean current |
| 8 | Tue 12:00, live. Charging, mean +20.00 A, 75.00 Ah (60%), 27.40 V. Direction changed. Snapshot E. | [E] | `60%`, `Charging · 548 W`, `Full in 2 h 30 min` |
| 9 | Tue 20:00, not found. 8 h since E; the projection reached full at 14:30. | [E] | Muted. `100%`, `Full`, `Updated 8 h ago` |
| 10 | Wed 00:00, not found. 12 h since E. | [E] | Gray. `100%`, `Full`, `Last seen 12 h ago` |

## BMS protocol

From JBD's "Software board general protocol V4" and the SP16S020 spec sheet,
both on the [JBD download page](https://jiabaida-bms.com/pages/download-files).

- **GATT:** service `0000ff00-0000-1000-8000-00805f9b34fb`; write to `ff02`;
  notifications on `ff01`. The Bluetooth module is a bridge to the board's
  UART, so the frames are the same as over a cable.
- **Request:** `DD A5 03 00 FF FD 77` reads basic information. The app sends
  no other command. Cell voltages would need `DD A5 04 00 FF FC 77`, left
  for version 2.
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
  | 12 | Balancing bits, cells 1 to 16: bit 0 is cell 1 | |
  | 14 | Balancing bits, cells 17 to 32 | |
  | 16 | Protection status bits | |
  | 18 | Software version: `0x25` is 2.5 | |
  | 19 | SoC | % |
  | 20 | Bit 0: charge switch on; bit 1: discharge switch on | |
  | 21 | Cell count | |
  | 22 | Temperature sensor count, N | |
  | 23 | N temperatures | 0.1 K, offset 2731 |

  Newer firmware adds bytes after the temperatures: this BMS sends a 38-byte
  payload, 9 bytes more than its 3 temperatures need. The decoder reads the
  length byte and ignores what it doesn't know.
- **Test vector** from the protocol document, checked by hand: the reply
  `DD 03 00 1B 17 00 00 00 02 D0 03 E8 00 00 20 78 00 00 00 00 00 00 10 48 03 0F 02 0B 76 0B 82 FB FF 77`
  decodes to 58.88 V, 0.00 A, 7.20 of 10.00 Ah, SoC 72%, both switches on, 15
  cells, and 2 sensors at 20.3 °C and 21.5 °C, with checksum `0xFBFF`.

A reply arrives in notifications of up to 20 bytes: this BMS's 45-byte reply
comes as 20, 20, and 5. The app appends them to a buffer that a `DD` byte
followed by a zero status resets, and completes the frame at
`4 + length + 3` bytes ending in `77`. The BMS once sent an unrequested
1-byte notification; the next frame's start drops it.

## Storage

| Key | Value |
|---|---|
| `bmses` | The chosen BMSes, at most 8: each a counter key and its name. |
| `scan-<key>` | One BMS's `ScanResult`, to recognize it in a scan with `equals`. The app never connects to it directly. App only: the glance never reads it. |
| `cycle-<key>` | Up to 32 snapshots for one BMS, each an array of numbers: time, remaining capacity, nominal capacity, SoC, mean current, voltage, state. When the cycle is full, the app drops the second-oldest snapshot, because the rate uses the first and the last. |
| `last` | The key of the current BMS, the last one that was live. |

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
├── BmsSession.mc       # scanning, matching, polling, the dot, snapshots
├── BatteryView.mc      # the main and Details pages
├── BatteryDelegate.mc  # START, swipe, BACK
├── BmsListView.mc      # the BMS list and its input
└── BatteryGlance.mc    # glance                                    (:glance)
source-probe/           # the probe build for the watch facts
source-mock/
├── MockLink.mc         # replays scenario frames on a Timer        (:mock)
├── FakeLink.mc         # records calls for unit tests              (:test)
└── *Test.mc
resources-mock/scenarios/   # one per state, plus the list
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
- **Watch:** a probe build answered the questions in
  [To check on the watch](#to-check-on-the-watch) before the session code
  was written.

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
- Opening the list releases the current BMS and saves the session's
  snapshot. A connected BMS doesn't advertise, so it couldn't appear in the
  list otherwise.
- A session lasts while the app stays on screen with the same BMS: a drop
  that the watch restores continues it. Leaving the screen, choosing
  another BMS, or closing the app ends it.
- The glance shows `No BMS yet` until a BMS has been chosen.
- A name too long for its line is cut short with `...`.

## To check on the watch

The probe answered these on 22 October 2026; [plan.md](plan.md) has the
details in its errata.

- `pairDevice` on a saved scan result connects, but slowly, and once hung
  the watch's Bluetooth. The app scans first instead.
- The watch receives the name and service `FF00`, but no manufacturer data,
  so the address can't be read.
- A tap and START reach the app as different events. The button's own
  handler runs first, then `onKey`.
- The Venu 3 doesn't close an app when the watch face takes over; it keeps
  running in the background. The app releases the BMS in `onInactive`.
- The BMS doesn't advertise while the phone app holds it.
- Replies arrive as 20-byte notifications. The first request after a long
  idle needs a resend.

Still to check, in WP8's test on the watch:

- That `onInactive` runs when the always-on watch face takes over.
- With a second battery, that a scan result doesn't `equals` the other
  battery's.
- The one-time system pairing dialog on the first `pairDevice` to a BMS:
  whether it makes the app inactive. If it does, releasing the BMS in
  `onInactive` would cancel the pairing the dialog is for. The test needs a
  BMS the watch has never paired, or one removed in the watch's Bluetooth
  settings.

## Alternatives considered

| Alternative | Why it lost |
|---|---|
| A data field shown during activities | The owner wants an app with the practical numbers at any time, not only during an activity. |
| The BMS address set in `properties.xml` | Phone settings can't edit a sideloaded app, so each new BMS would need a rebuild. |
| A snapshot every minute while live | Noisy instantaneous current would split cycles (decision 1). |
| Time left from the instantaneous current, as the JBD app does | It jumps whenever a load switches on (decision 4). |
| A glance that connects | Every glance view would cost a scan (decision 5). |
| A glance that starts the scan for the app | The glance and the app are separate runs; a result handed over would connect the slow way (decision 22). |
| `pairDevice` on the saved result, with no scan | Slower, and once it hung the watch's Bluetooth until a restart (decision 23). |
| The address as the key | The watch doesn't receive the manufacturer data that carries it (decision 12). |
| A message for each cause, such as the phone app holding the BMS | The watch can't tell the causes apart, and the messages don't fit (decision 25). |
| One page per BMS, swiping to switch | The list and switching by itself make the swipe free for detail pages (decision 27). |
| Background Bluetooth refresh every 5 minutes or more | Costs watch battery and briefly blocks the phone app each time (decision 7). |
| `~` on estimates | Color already marks old data, and the extra glyph adds noise. |
| A ring colored by direction | The ring shows how much is left; the center text already shows the direction. |
| Gray after a fixed 6 h | What matters is how long the battery lasts, not how long a blackout lasts (decision 34). |
| A gray screen with the last known values and when the projection ran out | Reaching empty or full already says the direction and the end; the extra lines were noise (decisions 33 and 34). |
| A dead band of ±2 A | It would hide a blackout with only the inverter and a router running, about 1.5 A (decision 19). |
| Readings with no current staying in a cycle | After a full battery, a discharge rate would spread over the hours spent full (decision 20). |
| Gray when a charging projection reaches full | Full is the steady state while the mains are on (decision 21). |

## Deferred

| Item | Reason |
|---|---|
| Background Bluetooth refresh | Kept out to save watch battery; revisit if estimates prove too coarse. |
| Cell voltages and more detail pages | Need a second request; version 2. |
| Commands that write to the BMS | The app is read-only on purpose. |
| Several BMSes live at once | One connection keeps BLE use short; the connection limit is unmeasured. |
| Detecting short mains returns during a blackout | Nothing in the readings shows them. |
| A charge taper in the time to full | A straight line is good enough for now. |
| Other watches and a store release | The owner uses a sideloaded build on a Venu 3. |

## Decisions

Decisions 1 to 21 were made on 21 October 2026, and 22 to 32 on 22 October
2026, after the probe. A replaced decision names the one that replaced it.

| # | Decision |
|---|---|
| 1 | One snapshot per connection session, with the session's mean current. |
| 2 | The battery is charged from the mains; see [Use](#use). |
| 3 | A mean current within ±0.5 A means no current: `Full` or `Disconnected`, by decisions 18 and 19. Decision 20 makes it break a cycle. |
| 4 | While live, the time left comes from the cycle's rate, not the instantaneous current. |
| 5 | The glance reads stored data only and never connects. |
| 6 | Replaced by 27 and 28. |
| 7 | No background Bluetooth. Decision 37 adds a background service that only republishes the projection. |
| 8 | Voltage and current show only while live. |
| - | No `~` on estimates. Color marks old data: muted from 60 min after the last snapshot, gray when it's too old to project. |
| - | The ring colors SoC zones; the center text alone shows the direction. |
| 12 | The app shows the name, which you can change in the JBD app. The address isn't available: the watch doesn't receive the manufacturer data that carries it. |
| - | The power line never says `avg`. Estimates and readings look alike apart from their colors and the `Live` mark. |
| - | Only the direction word and triangle carry a direction color; the watts are white, muted, or gray with the other numbers. |
| - | The glance shows the current BMS, titled with its name, not `Battery`. |
| - | The glance shows the rate in percent per hour under the SoC, smaller and gray. |
| 9 | Full colors under 60 min, then muted. A gap of more than 12 h starts a new cycle. Decision 17 replaced the fixed 6 h limit. |
| 10 | Replaced by 36. |
| 11 | State word colors: blue for `Charging` and `Full`, violet for `Discharging`, blue-gray for `Disconnected`. |
| 13 | Replaced by 23 and 24. |
| 14 | Replaced by 27. The name stays on top when more than one BMS has been chosen. |
| 15 | Replaced by 29. |
| 16 | While live, an active protection state or a switched-off output replaces voltage and current on the bottom line, in red. Estimates don't show it. |
| 17 | Replaced by 34. |
| 18 | From 99% SoC and not discharging, the screen shows `100%` and `Full`, with no watts or time left. While discharging, it shows `Discharging`, even at 100%. |
| 19 | Below 99% with no current, the screen shows `Disconnected`, with no watts or time left. The dead band stays at ±0.5 A, below the inverter's 1.2 A. |
| 20 | Any change of state among `Charging`, `Discharging`, `Full`, and `Disconnected` starts a new cycle. |
| 21 | A charging projection that reaches full shows `Full`, muted, until 12 h after the snapshot. |
| 22 | The glance never uses Bluetooth, not even to start a scan for the app. |
| 23 | Connecting always scans first and keeps the scan on until connected. The app never calls `pairDevice` on a stored result. |
| 24 | A BMS is recognized by its saved scan result, with `equals`, under a counter key. If a second battery ever matches the first, the owner fixes it then. |
| 25 | Messages are short and don't list causes. The only text message is `Bluetooth not responding` over `Restart the watch`, after the watch fails for 5 s to confirm the app's Bluetooth setup or a scan change. |
| 26 | Closing the app is the only cutoff. Timeouts only change the dot: orange after 2 missed replies, red after 10 s of trying, and a resend after 3 s without a reply. |
| 27 | START opens a live list of the BMSes in range, with their signal in dBm; choosing one makes it current. The pages follow the current BMS, the last one that was live, and switch by themselves among BMSes you've chosen: the current one if it's heard within 2 s, otherwise the most recently used one heard. The first launch opens on the list. |
| 28 | A tap does nothing on the pages. Swiping moves between the main page and the Details page. |
| 29 | No `Forget` in this version. The app keeps up to 8 chosen BMSes and drops the least recently used. |
| 30 | The app releases the BMS when it leaves the screen. A dropped connection keeps its pairing, so the watch can reconnect, and the values freeze. |
| 31 | A dot before the top line shows the connection: green, orange, or red. |
| 32 | A Details page shows the rest of the basic-information reply: temperatures, capacity, cycles, switches, and balancing. Cell voltages wait for version 2. |
| 33 | `Empty` mirrors `Full`: 0% while not charging reads `0%` and `Empty`, the word alone, live or projected. A discharging projection that reaches empty shows `Empty` until 12 h after the snapshot. |
| 34 | At 12 h after the last snapshot, the projection stops and turns gray, keeping the SoC and state it had then, with the word alone. No `Projected empty at` or `No estimate after 12 h` lines. |
| 35 | A page with no data yet, the main page of a BMS just chosen or Details before the first reading, shows `Connecting...` and nothing else. |
| 36 | Ring zones: green above 30%, orange from 10% to 30%, red below 10%. |
| 37 | The app publishes the SoC as a public complication, as a string such as `80%`, for watch faces: Glance Ultra in use, Face It for testing. A background service republishes the projection every 15 min with no Bluetooth, and nothing from 12 h. |

