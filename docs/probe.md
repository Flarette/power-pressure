# Probe checklist

The probe is a build of Power Pressure that measures what the simulator can't: how the Venu 3
scans for, connects to, and reads the BMS, and how the watch handles input and closes apps. It's
never shipped. You run it on the watch in four short runs, write down the log lines this page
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

## Build and install

1. In the repository, run `make probe`. It writes `bin/power-pressure-probe.prg`.
1. Connect the watch to the Mac by USB.
1. Open OpenMTP and copy `bin/power-pressure-probe.prg` into the watch's `GARMIN/Apps` folder.
1. Disconnect the watch. The watch installs the probe and empties the folder.

The probe shares the app's ID, so it's listed as **Power Pressure**, and the real app later
installs over it. The probe keeps its own data under Storage keys that start with `probe-`, so
the app's data never meets it.

## Read the screen

- **Top line:** the seconds since the probe started, and since your last input, for example
  `12 s, input 4 s ago`.
- **Second line:** the link status. While scanning, it reads `scan: 3 adv, last 1 s ago`: the
  number of BMS advertisements since the scan started, and the age of the newest one. Otherwise
  it reads `connecting 4 s`, `connected`, `live, polling`, `live, paused`, or `idle`.
- **Log:** the lines below, newest at the bottom. Each one starts with the seconds since the
  probe started. The log keeps the last 60 lines. Swipe down to see older lines, and swipe up to
  return to the newest.

| Input | When not connected | When connecting or connected |
|---|---|---|
| START, the top button | Connects to the saved or found BMS | Ends the connection |
| Tap the screen | Turns the scan on or off | While live: pauses or resumes polling |
| Swipe up or down | Scrolls the log | Scrolls the log |
| BACK, the bottom button | Ends the probe | Ends the probe |

Each input is logged. Swipes count as input but add no log line, so swipe to keep the probe
open without changing anything else. While live, the probe sends a request every 5 s.

## Run 1: discovery, replies, and a sleeping BMS

This run answers questions 2, 3, 6, and 7.

1. For 2 minutes before you start, keep the BMS idle: no current, and no app connected to it. It
   sleeps after 1 minute of that.
1. Open **Power Pressure** on the watch. The log shows `probe start` and `scan on`.
   - Write down the `profile FF00, status ...` line. Status `0` means success.
   - Write down every line that starts with `error`.
1. Wait 15 seconds. Write down every line that starts with `adv`, for example
   `adv JBD-SP16S020-L8S, key A4:C1:37:AA:BB:CC, mfr yes, FF00 yes`. Each different line appears
   once per scan. Also write down any line that ends in `R13 drops it`.
   - If no `adv` line appears within 30 seconds, wake the BMS by switching a load on for a moment,
     and write down that you had to.
1. Write down the `saved ... as probe-scan: START connects` line.
1. Press START. Write down these lines as they appear:
   - `connect to ...`
   - `connected ... ms after connect`. If it doesn't appear within 15 seconds, write that down,
     press START to end the connection, and press START again once.
   - `notifications on`, or a `CCCD write, status ...` line.
   - `send #1, nothing heard yet`, then either `reply ... after send #1` or
     `no reply in 2 s, send #2`. Write down every `send` and `reply` line up to the first reply.
   - The readings line, for example `26.08 V, -7.54 A, 37%`.
   - `FF02 write callback, status ...`, or that no such line appeared.
1. Let it poll for 30 seconds. Write down the size list in each `reply` line, for example the
   `20+14` in `reply 34 B in 20+14 B, 180 ms after send #1`.
1. Tap the screen once. The log shows `polling paused: tap resumes`.
1. Wait 2 minutes without tapping and without current through the BMS. Swipe up about every
   20 seconds to keep the probe open.
1. Tap the screen once. The log shows `polling on` and `send #1, BMS quiet ... s`. Write down every
   `send` and `reply` line up to the first reply.
1. Write down the input lines that the tap in the previous step produced: `input: select` and
   `input: tap at ...`.
1. Press START once. Write down the lines it produced, starting with `input: select` and
   `input: key 4 START`, then `released`.
1. Optional: hold BACK for 2 seconds and write down the lines it produced, such as `input: menu`.
1. Press BACK to end the probe.

## Run 2: advertising while the phone app is connected

This run answers question 5.

1. Open the BMS app on the phone and connect it to the BMS.
1. Open **Power Pressure** on the watch, and tap the screen once to start a scan. The log shows
   `scan on`.
1. Wait 30 seconds. Write down the status line, `scan: ... adv, last ... s ago`, and any `adv`
   lines.
1. Close the phone app completely. Write down how many seconds pass before the advertisement count
   starts to grow, or that it was already growing.
1. Press BACK to end the probe.

## Run 3: connecting to the saved BMS with no scan

This run answers question 1.

1. Make sure the phone app is closed.
1. Open **Power Pressure**. The log shows `saved ...: START connects with no scan, tap scans` and
   no `scan on`. Don't tap the screen.
1. Press START. Write down `connect to ..., saved earlier, no scan`, then the
   `connected ... ms after connect` line and the first `reply` line. If neither appears within 30
   seconds, write that down.
1. Leave the probe connected for run 4.

## Run 4: the watch closing the app on its own

This run answers question 4.

1. With the probe live from run 3, start the stopwatch and don't touch the watch. Lower your
   wrist.
1. Every few minutes, raise your wrist and look without touching. When the watch shows the watch
   face instead of the probe, write down the stopwatch time.
1. If the probe is still open after 30 minutes, write that down, and press BACK.
1. Open **Power Pressure** again. Write down the
   `last run: ... s, not closed by BACK, last input ... s before its end` line. The last number is
   how long the watch waited after your last input, give or take 5 seconds. If no `last run` line
   appears, the watch didn't save it: use the stopwatch time.
1. Press BACK to end the probe.

## Which line answers which question

| Question | Run | Line that answers it |
|---|---|---|
| 1. Does `pairDevice` on a `ScanResult` saved by an earlier run connect? | 3 | `connected ... ms after connect` after `connect to ..., saved earlier, no scan` |
| 2. Does the watch receive the advertised name and the manufacturer data? | 1 | `adv <name>, key <key>, mfr yes/no, FF00 yes/no`: the name and `mfr yes` mean yes; a key means the address can be rebuilt |
| 3. Do a tap and START reach the app as different events? | 1 | `input: tap at ...` for the tap and `input: key 4 START` for START: different lines mean yes |
| 4. Does the Venu 3 send an open app back to the watch face, and after how long? | 4 | `last run: ... s, not closed by BACK, last input ... s before its end` |
| 5. Does the BMS advertise while the phone app is connected to it? | 2 | `scan: ... adv, last ... s ago` and `adv` lines while the phone app is connected |
| 6. Do replies arrive as notifications of 20 bytes or fewer? | 1 | `reply ... B in 20+14 B, ...`: yes when every number in the list is 20 or less |
| 7. Does the first request after the BMS sleeps get an answer, or does it need a resend? | 1 | The `reply ... after send #n` that follows `send #1, nothing heard yet` and `send #1, BMS quiet ... s`: `#1` means no resend |

## Other lines to copy

Write these down whenever they appear:

- `error <call>: <message>`: a Bluetooth call failed.
- `scan state ..., status ...`: the scan started or stopped. Status `0` means success.
- `CCCD write, status ...`: turning on notifications failed.
- `disconnected after ... s`, and any `connected` line that follows it without START: the watch
  reconnected by itself.
- `no frame from ... B` and `not a basic-information reply`: bytes arrived that weren't a whole
  reply.
- `no reply after 4 sends`.
