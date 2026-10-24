# Probe checklist

Retired: WP13 removed the probe and `make probe` (D30). The answers are in the
plan's errata, and git keeps the probe's code.

The probe is a build of Power Pressure that measures what the simulator can't: how the Venu 3
scans for, connects to, and reads the BMS, and how the watch handles input and closes apps. It's
never shipped. You run it on the watch in five short runs, write down the log lines this page
names, and hand the notes back. The answers are recorded in the plan before WP8 starts.

The probe reads the BMS the same way the app will: the only command it sends is
`DD A5 03 00 FF FD 77`, the read of basic information.

## Before you start

You need:

- The Venu 3 and its USB cable.
- The Mac with this repository and OpenMTP (`/Applications/OpenMTP.app`).
- The BMS, `JBD-SP16S020-L8S`.
- A stopwatch.
- A phone camera. A photo of the screen is the fastest way to record the log.

The BMS accepts one connection at a time, so keep its phone app closed unless a step says
otherwise. The BMS sleeps after a minute with no current, no communication, and no balancing.

The first connection can show a system pairing dialog. Its **more info** says that the connection
is unsecured. Choose **continue** to accept it, and note how many seconds you spent on the dialog,
because the `connected ... ms after connect` line includes that time.

## Build and install

1. In the repository, run `make probe`. It writes `bin/power-pressure-probe.prg`.
1. Connect the watch to the Mac by USB.
1. Open OpenMTP and copy `bin/power-pressure-probe.prg` into the watch's `GARMIN/Apps` folder.
1. **Log file:** with OpenMTP, also copy the empty file
   `bin/probe-for-watch/POWER-PRESSURE-PROBE.TXT` into `GARMIN/Apps/LOGS`. If the `LOGS` folder
   is missing, create it. The orchestrator provides the file.
1. Disconnect the watch. The watch installs the probe and empties the folder.

The probe appends every log line to that file, and starts each run with a
`Power Pressure probe v2, UTC ..., clock ...` line. When the runs are done, connect the watch by
USB and tell the orchestrator, who reads the file. The exact file name the watch expects isn't
verified yet: if the file stays empty, list the files in `GARMIN/Apps` and send the list, so the
right name can be found. Photos are only a fallback for an empty file, so keep doing the photo
steps until a run has shown that the file fills.

The probe shares the app's ID, so it's listed as **Power Pressure**, and the real app later
installs over it. The probe keeps its own data under Storage keys that start with `probe-`, so
the app's data never meets it.

## Read the screen

- **Top line:** the seconds since the probe started, and since your last input, for example
  `12 s, input 4 s ago`.
- **Second line:** the link status. While scanning, it reads `scan: 3 adv, last 1 s ago`: the
  number of BMS advertisements since the scan started, and the age of the newest one. Otherwise
  it reads `connecting 4 s`, `connected`, `live, polling`, `live, paused`, or `idle`. While a
  request waits for the watch to report its write, `, write pending 3 s` follows.
- **Log:** the lines below, newest at the bottom. Each one starts with the seconds since the
  probe started. The log keeps the last 60 lines. Each swipe down moves one line back, and each
  swipe up moves one line toward the newest.

| Input | When not connected | When connecting or connected |
|---|---|---|
| START, the top button | Connects to the saved or found BMS | Ends the connection |
| Tap the screen | Turns the scan on or off | While live: pauses or resumes polling |
| Swipe up or down | Scrolls the log | Scrolls the log |
| BACK, the bottom button | Ends the probe | Ends the probe |
| Hold BACK | Connects to the BMS found this run, with the scan kept on ([Run 5](#run-5-connection-time)) | Nothing |

Each input is logged. Swipes count as input but add no log line, so swipe up to keep the probe
open without changing anything else. While live, the probe sends a request every 5 s. Before it
sends again, it waits up to 5 s for the watch to report the previous write.

## Launch states

The probe opens in one of two states, depending on whether an earlier run saved a BMS:

| Launch state | The log shows | The second line | What to do |
|---|---|---|---|
| No BMS saved: the first launch, or no earlier run found one | `scan on` | `scan: 0 adv` | It's already scanning. Don't tap: a tap stops the scan. |
| A BMS saved by an earlier run | `saved ...: START connects with no scan, tap scans` | `idle` | It isn't scanning. Tap once to start a scan, or press START to connect with no scan. |

Whenever a scan starts, check that the log shows `scan state 1, status 0` within 5 seconds, before
you start watching for advertisements. If it shows another status, or nothing, write down what it
shows.

## Run 1: discovery, replies, and a sleeping BMS

This run answers questions 2, 3, 6, 7, and 8, and question 9 when it starts with a saved BMS.
Steps 1, 9, 10, and 11 are its sleep part.

1. **Sleep part:** for 2 minutes before you start, keep the BMS idle: no current, and no app
   connected to it. It sleeps after 1 minute of that. If you can't stop all current through the
   BMS for 2 minutes, for example because the inverter draws at least 30 W or the BMS charges at a
   trickle on mains, skip the sleep part and write down that you skipped it.
1. Open **Power Pressure** on the watch. The log shows `probe start`.
   - On the first launch, the second line reads `scan: 0 adv`. Don't tap. If it reads `idle`,
     an earlier launch saved a BMS: tap once to start a scan.
   - Check for `scan state 1, status 0`, as in [Launch states](#launch-states).
   - Write down the `profile FF00, status ...` line. Status `0` means success.
   - Write down every line that starts with `error`.
1. Wait 15 seconds. Write down every line that starts with `adv`, for example
   `adv JBD-SP16S020-L8S, key A4:C1:37:AA:BB:CC, mfr yes, FF00 yes`. Each different line appears
   once per scan. Also write down any line that ends in `R13 drops it`.
   - Under each new `adv` line, the probe logs `raw N B:` and the advertisement's bytes in hex, up
     to 16 bytes a line. Photograph them, or write down every byte.
   - Write down every line that starts with `mfr`, for example
     `mfr BBCC AA 37 C1 A4, name none, key A4:C1:37:AA:BB:CC, hasAddress yes`. It shows
     manufacturer data in any result, even one that R13 drops.
   - Write down both `hasAddress A4:C1:37:AA:BB:CC ...` and `hasAddress a4:c1:37:aa:bb:cc ...`
     lines. They show whether the watch confirms the BMS's known address without manufacturer
     data.
   - If the launch showed a saved BMS, write down the `matches saved: equals ..., isSameDevice ...`
     line (question 9).
   - If no `adv` line appears within 30 seconds, wake the BMS by switching a load on for a moment,
     and write down that you had to.
1. Write down the `saved ... as probe-scan: START connects` line.
1. Press START. Write down these lines as they appear:
   - `connect to ..., found ... s ago, scan off`.
   - If the system pairing dialog appears, accept it, and note how long it took, as in
     [Before you start](#before-you-start).
   - `connection state 1, same device yes` or `no`, or `same device: no pair`, then
     `connected ... ms after connect`. If they don't appear within 15 seconds, write that down,
     press START to end the connection, and press START again once.
   - `CCCD callback, same device yes` or `no`, then `notifications on` or a
     `CCCD write, status ...` line.
   - `send #1, nothing heard yet`.
   - `FF02 write done in ... ms, status ...`, or `write still pending ... ms` and then
     `no FF02 write callback within 5 s`.
   - `FF01 callback, same device yes` or `no`.
   - Every `reply ... after send #n` and `no reply in ... ms, send #n` line, up to the first reply
     or `no reply after 4 sends`.
   - The readings line, for example `26.08 V, -7.54 A, 37%`.
1. Photograph the whole log since the connection. Tap once to pause polling, so the log stops
   growing. Swipe down one line at a time back to `connect to ...`, photographing each screen.
   Then swipe up to the newest line, and tap once to resume polling.
1. If the log shows `no FF02 write callback within 5 s`, write it down; WP8 needs it. It means only
   that no callback came within 5 seconds for that write. The probe logs the line once per
   connection, counts the write as finished, and keeps polling. Then write down whether any
   callback arrives later: `FF02 write done ...` or `FF02 callback, unattributed, status ...`. After
   a timeout, the probe can't tell which write a callback belongs to, so it logs each one as
   unattributed until the next connection.
1. Let it poll for 30 seconds. Write down the size list in each `reply` line, for example the
   `20+14` in `reply 34 B in 20+14 B, 180 ms after send #1`, and every `partial` line.
1. **Sleep part:** tap the screen once. The log shows `polling paused: tap resumes`.
1. **Sleep part:** wait 2 minutes without tapping and without current through the BMS. Swipe up
   about every 20 seconds to keep the probe open.
1. **Sleep part:** tap the screen once. The log shows `polling on`, then `send #1, BMS quiet ... s`.
   Write down every `send`, `FF02 write done`, `write still pending`, and `reply` line up to the
   first reply.
1. Tap the screen once more, and write down the input lines it produced: `input: select` and
   `input: tap at ...`. The tap also pauses or resumes polling.
1. Press START once. Write down the lines it produced, starting with `input: select` and
   `input: key 4 START`, then `released`.
1. Press BACK to end the probe.

## Run 2: advertising while the phone app is connected

This run answers question 5, and question 9 with a launch that has a saved BMS and then scans.

1. Open the BMS app on the phone and connect it to the BMS.
1. Open **Power Pressure** on the watch.
   - Run 1 saved the BMS, so the second line reads `idle`: tap once to start a scan. The log shows
     `scan on`.
   - If the second line already reads `scan: ...`, the probe is scanning. Don't tap, because a
     tap would stop the scan.
   - Check for `scan state 1, status 0`.
1. Wait 30 seconds. Write down the second line, `scan: ... adv, last ... s ago`, and any `adv`
   lines.
1. With the run's first `adv` line, the probe logs `matches saved: equals ..., isSameDevice ...`.
   Write it down (question 9). If the BMS doesn't advertise while the phone app is connected, the
   line appears only after the next step.
1. Close the phone app completely. Write down how many seconds pass before the advertisement count
   starts to grow, or that it was already growing.
1. Press BACK to end the probe.

## Run 3: connecting to the saved BMS with no scan

This run answers questions 1 and 8.

1. Make sure the phone app is closed.
1. Open **Power Pressure**. The log shows `saved ...: START connects with no scan, tap scans` and
   no `scan on`, and the second line reads `idle`. Don't tap the screen.
1. Write down the `profile FF00, status ...` line and every line that starts with `error`. A
   later launch can fail to register: the simulator's fifth launch logged
   `error registerProfile: ProfileRegistrationException: Too Many Profiles`.
1. Press START. Write down `connect to ..., saved earlier, no scan`, then the
   `connection state 1, same device ...`, `connected ... ms after connect`,
   `CCCD callback, same device ...`, `FF01 callback, same device ...`, and first `reply` lines. If
   no `connected` line appears within 30 seconds, write that down. If the system pairing dialog
   appears, accept it, and note how long it took.
1. Photograph the whole log since the connection: tap once to pause polling, swipe down one line
   at a time back to `connect to ...`, photographing each screen, then swipe up to the newest line
   and tap once to resume polling.
1. Leave the probe connected for run 4.

## Run 4: the watch closing the app on its own

This run answers question 4.

1. With the probe live from run 3, start the stopwatch and don't touch the watch. Lower your
   wrist.
1. Every few minutes, raise your wrist and look without touching. When the watch shows the watch
   face instead of the probe, write down the stopwatch time.
1. If the probe is still open after 30 minutes, write that down, and press BACK.
1. Open **Power Pressure** again. Run 3's BMS is still saved, so the second line reads `idle`.
   Don't tap before you've read the `last run` line. Write down the
   `last run: ... s, not closed by BACK, last input ... s before its end` line. The last number is
   how long the watch waited after your last input, give or take 5 seconds. If no `last run` line
   appears, the watch didn't save it: use the stopwatch time.
1. Press BACK to end the probe.

## Run 5: connection time

This run answers question 10: which way of connecting is fastest. It connects three ways, twice
each, and once more with the screen off:

- **(a) Saved:** START with no scan, to the BMS an earlier run saved. The log shows
  `connect to ..., saved earlier, no scan`.
- **(b) Fresh:** START after a scan in this run found the BMS. The scan stops first, and the log
  shows `connect to ..., found ... s ago, scan off`.
- **(c) Fresh, scan on:** hold BACK after a scan in this run found the BMS. The scan runs until
  the watch connects, and the log shows `connect to ..., found ... s ago, scan on`.

Keep the BMS the only JBD battery in range. Paths (b) and (c) connect to the newest battery the
scan found, and the log can't tell two `JBD-SP16S020-L8S` batteries apart.

Keep the screen awake through each connect: swipe up every few seconds, and take no photos until
`connected ... ms after connect` appears. For each attempt, write down the `connect to ...` line,
the `connected ... ms after connect` line, and whether a pairing dialog appeared. After
`notifications on`, press START to release; the log shows `released`.

Give each attempt at most 60 seconds to show `connected`, and 10 seconds more to show
`notifications on`. If a line doesn't appear in time, write down `none` for that attempt, press
START to release, and go on to the next attempt.

Do the (a) attempts first: once a scan in this run finds the BMS, START uses the fresh result.

1. Make sure the phone app is closed.
1. Open **Power Pressure**. A BMS is saved, so the second line reads `idle`. Don't tap.
1. **(a), twice:** press START, keep the screen awake until `connected` appears, write down the
   lines, and press START to release. Do it once more.
1. **(a) with the screen off:** press START, then lower your wrist at once so the screen turns
   off. After 60 seconds, raise your wrist and write down the `connected ... ms after connect`
   line, or that it hasn't appeared. Press START to release.
1. **(b), twice:** tap once to start a scan, and check for `scan state 1, status 0`. When the
   advertisement count on the second line grows, press START. Write down the lines, and press
   START to release. Do it once more: tap to scan, wait for the count to grow, press START, and
   release.
1. **(c), twice:** tap once to start a scan. When the count grows, hold BACK for 2 seconds. The
   log shows `input: menu`, then `connect to ..., found ... s ago, scan on`. Write down the lines,
   and press START to release. Do it once more.
   - If holding BACK logs no `input: menu`, the watch keeps that button for itself. Write that
     down, and skip (c).
1. Press BACK to end the probe.

## Which line answers which question

| Question | Run | Line that answers it |
|---|---|---|
| 1. Does `pairDevice` on a `ScanResult` saved by an earlier run connect? | 3 | `connected ... ms after connect` after `connect to ..., saved earlier, no scan` |
| 2. Does the watch receive the advertised name and the manufacturer data? | 1 | `adv <name>, key <key>, mfr yes/no, FF00 yes/no`: the name and `mfr yes` mean yes; a key means the address can be rebuilt. Also `raw N B:` and its hex lines, the bytes the watch received; `mfr <company ID> <data>, name ..., key ..., hasAddress yes/no`, manufacturer data in any result, even one R13 drops; and `hasAddress A4:C1:37:AA:BB:CC yes/no` and `hasAddress a4:c1:37:aa:bb:cc yes/no`, whether the watch confirms the known address without manufacturer data |
| 3. Do a tap and START reach the app as different events? | 1 | `input: tap at ...` for the tap and `input: key 4 START` for START: different lines mean yes |
| 4. Does the Venu 3 send an open app back to the watch face, and after how long? | 4 | `last run: ... s, not closed by BACK, last input ... s before its end` |
| 5. Does the BMS advertise while the phone app is connected to it? | 2 | `scan: ... adv, last ... s ago` and `adv` lines while the phone app is connected |
| 6. Do replies arrive as notifications of 20 bytes or fewer? | 1 | `reply ... B in 20+14 B, ...` and `partial ... B in ...`: yes when every number in the lists is 20 or less |
| 7. Does the first request after the BMS sleeps get an answer, or does it need a resend? | 1 | After `send #1, nothing heard yet` and after `send #1, BMS quiet ... s`, one of three outcomes: **the write failed**, shown by `FF02 write done in ... ms, status` with a status other than `0`, or an `error FF02 requestWrite` or `error write` line; **the write succeeded but the BMS never replied**, shown by `FF02 write done ..., status 0` and then `no reply after 4 sends`; or **the BMS replied after send #n**, shown by `reply ... after send #n`, where `#1` means no resend |
| 8. Is the Device in the callbacks the same object as the one `pairDevice` returned? | 1, 3 | `connection state ..., same device yes/no`, `CCCD callback, same device yes/no`, and `FF01 callback, same device yes/no`; `same device: no pair` means nothing was paired, so it doesn't answer the question |
| 9. Does a fresh scan result match the saved one (`equals` or `isSameDevice`)? | 1, 2 | `matches saved: equals yes/no, isSameDevice yes/no`, logged with the first `adv` line of a launch that starts with a saved BMS and then scans |
| 10. Which connect path is fastest: saved, fresh, or fresh with the scan on? | 5 | `connected ... ms after connect` after each `connect to ..., saved earlier, no scan`, `connect to ..., found ... s ago, scan off`, and `connect to ..., found ... s ago, scan on`: compare the three paths' times, and the screen-off (a) attempt against the other (a) attempts |

For question 7, `no FF02 write callback within 5 s` means only that no callback came within 5
seconds for that write, not that writes without response never call back. Write it down, and
write down whether any callback, attributed or not, arrives later; WP8 needs both. After that
line, a `no reply after 4 sends` shows that the BMS never replied, but not whether the writes
reached it.

## Other lines to copy

Write these down whenever they appear:

- `error <call>: <message>`: a Bluetooth call failed.
- `hasAddress ... error ...` and `error matches saved: ...`: a check on a scan result failed.
- `scan state ..., status ...`: the scan started or stopped. Status `0` means success.
- `CCCD write, status ...`: turning on notifications failed.
- `write still pending ... ms`: the watch hadn't reported a write 2 seconds after it was sent.
- `no FF02 write callback within 5 s`: no callback came within 5 seconds for a write, so the
  probe counted it as finished.
- `FF02 callback, unattributed, status ...`: a write callback after a timeout in this connection,
  which may belong to an earlier write.
- `FF02 write done in ... ms, status ...`: status `0` means the write succeeded; any other status
  means it failed. Successful writes are logged for the first five after connecting or resuming;
  after that, only failed ones are.
- `FF02 write callback with no write pending, status ...`: the watch reported a write the probe
  wasn't waiting for.
- `disconnected after ... s`, and any `connected` line that follows it without START: the watch
  reconnected by itself.
- `partial ... B in ...`: notifications that never formed a whole reply.
- `not a basic-information reply`: a whole frame arrived, but it wasn't the reply to the read.
- `no reply after 4 sends`.
