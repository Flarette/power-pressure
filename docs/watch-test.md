# Watch acceptance test

This checklist tests Power Pressure on the Venu 3 against the owner's rulings. Each ruling that the
watch can show has one line, which checks the part of it that you can see. R15 was removed, and
R26, the command that the app sends, doesn't show on the watch, so neither has a line. The rulings
have no R2.

## Before you start

You need the watch, the BMS, the phone with the JBD app, and a way to note the time.

1. Install the app as described in the README's
   [Install the app on the watch](../README.md#install-the-app-on-the-watch).

   Before you disconnect the watch, in OpenMTP:

   - If `POWER-PRESSURE-PROBE.PRG` is still in `GARMIN/APPS`, delete it. The probe has the same app
     ID.
   - To keep the app's log, copy an empty file named `POWER-PRESSURE.TXT` into `GARMIN/APPS/LOGS`.
     The watch appends to the log only if the file exists, and moves it to `.BAK` past 5 KB. The app
     logs only Bluetooth calls that fail.
2. Close the JBD app on your phone.
3. Open Power Pressure near the BMS, and note which screen it opens on.

   **Choose a BMS** means that no BMS is chosen: the update didn't keep data from an earlier build,
   or none was there. The main page means that it kept the BMS chosen in an earlier build. In that
   case, the first-launch parts of R33 can't be checked until you remove the app from the watch and
   install it again.

## Checklist

Check each line that passes. For a line that fails, note what you saw and the time; a photo helps.
Lines that start with "When it happens" describe conditions not to cause on purpose.

### The list and connecting

- [ ] **R33** The first launch opens on **Choose a BMS**, which reads `Searching...`, then lists your
  BMS with its name and its signal in dBm, strongest first, updating as you move. With no BMS in
  range, it reads `No BMS found` over `Still searching` after 10 s. START clears the list and
  searches again. A tap on a row returns to the main page and connects. Later, START opens the list
  from either page, with the current BMS outlined and marked `· current`, and BACK returns to the
  page that you came from. On the first launch, BACK closes the app.
- [ ] **R13** The list shows only devices whose name starts with `JBD-` or that advertise service
  `FF00`, such as your BMS. After a tap on a row, the app connects within a few seconds. If a
  pairing prompt appears, accept it: the app still connects, rather than staying at `Connecting...`.
- [ ] **R12** Close the app with BACK and open it again: it connects to the same BMS without the
  list, and the glance's title is the name that the list showed. The main page shows the name on top
  only when you've chosen two or more BMSes (R14).
- [ ] **R6** On the main page and the Details page, a tap does nothing and START opens the list. In
  the list, a tap on a row chooses that BMS.
- [ ] **R38** A page with no data shows only `Connecting...` and the page dots while the app is
  trying. Such a page is the main page of a BMS that has no reading yet, for example right after you
  choose it for the first time, or the Details page before this session's first reading, for example
  right after the app opens. After 10 s of trying, either page also shows the red dot alone at the
  top. If Bluetooth isn't responding (R32), the main page also shows `Bluetooth not responding` over
  `Restart the watch`.

### While live

- [ ] **R35** On a page with data, the dot before the top line is green while readings arrive,
  orange while the app searches, connects, or has missed two replies in a row, and red after 10 s of
  trying or when Bluetooth isn't responding (R32). The top line reads `Live` over this session's
  reading, even a frozen one, and the age otherwise. On a page with no data (R38), no dot shows
  while the app is trying for less than 10 s; the red dot shows alone at the top from 10 s of
  trying, or as soon as Bluetooth isn't responding, on both the main and Details pages (D39).
- [ ] **R4** While live, the SoC and the watts match the JBD app's last reading before you closed
  it, allowing for the time between. The time left comes from the rate of the BMS's cycle with this
  session's snapshot included, not from the latest current. On a new cycle shorter than 10 minutes,
  that rate is the session's average current, so compare the time left with it; on a longer cycle,
  the rate is the capacity change over the cycle's time, which can differ from the session's
  average.
- [ ] **R8** The bottom line shows the voltage and current, such as `26.08 V · 7.54 A`, only while
  live. Opened out of range, the page shows no voltage or current.
- [ ] **R11** Only the state word and its triangle are colored: blue for `Charging` and `Full`,
  violet for `Discharging` and `Empty`, and blue-gray for `Disconnected`. The watts and the other
  numbers are white while live and recent.
- [ ] **R10** The ring is green above 30%, orange from 10% to 30%, and red below 10%.
- [ ] **R23** At the same SoC, the ring has the same color while charging and while discharging.
- [ ] **R25** A SoC of 99% or more reads `100%`.
- [ ] **R18** At 99% or more and not discharging, with a session mean current of -0.5 A or more, the
  page shows `100%` and `Full`, with no watts and no time left. Discharging at 100% still reads
  `Discharging`.
- [ ] **R19** At a SoC from 1% to 98%, with a session mean current from -0.5 A to +0.5 A, inclusive,
  the page shows `Disconnected` alone, with no watts and no time left.
- [ ] **R3** A session mean current from -0.5 A to +0.5 A, inclusive, counts as no current: the
  state reads `Disconnected` at a SoC from 1% to 98%, `Empty` at 0%, and `Full` at 99% or more.
  Beyond 0.5 A either way, at a SoC from 1% to 98%, it reads `Discharging` or `Charging`.
- [ ] **R27** `Full`, `Empty`, and `Disconnected` stand alone on their line, larger and centered.
- [ ] **R22** No value carries a `~`, and the power line never says `avg`. An estimate looks like a
  reading apart from its colors and the missing `Live`.
- [ ] **R37** Swipe up: the Details page shows the temperatures, the remaining and nominal capacity,
  the cycle count, the balancing cells, and the charge and discharge switches, and they match the
  JBD app.
- [ ] **R41** When it happens: while more cells balance than fit under Balancing, the Details page
  shows how many instead, such as `8 cells`.
- [ ] **R14** A swipe up or down switches between the main page and the Details page. With one BMS
  chosen, no name shows on top.
- [ ] **R16** When it happens: while live, an active protection or a switched-off charge or
  discharge output replaces the voltage and current on the bottom line, in red.

### Leaving the screen and losing the BMS

- [ ] **R28** Lower your wrist until the watch face shows, and wait 30 s: the JBD app on your phone
  can connect to the BMS. Close the JBD app and return to Power Pressure: it searches and
  reconnects on its own.
- [ ] **R29** Walk out of range with the app on screen, tapping now and then to keep the screen on:
  the values stay on the last reading, and the dot turns orange, then red. Walk back: the app
  reconnects on its own, and the dot turns green.
- [ ] **R30** Stay out of range for 2 minutes with the app on screen, tapping now and then to keep the
  screen on. The app never gives up: back in range, it connects with no input.
- [ ] **R31** Open the app while the JBD app on your phone holds the BMS: the page shows the
  projection with `Updated` and its age, and the dot turns red after 10 s, with no message. Close
  the JBD app: the watch connects within a few seconds.
- [ ] **R7** With Power Pressure closed for 15 minutes or more, the JBD app on your phone connects at
  once, every time you try.
- [ ] **R5** With the Power Pressure glance on screen, the JBD app on your phone connects, and the
  glance never shows `Live`.
- [ ] **R32** When it happens: if the watch doesn't confirm a Bluetooth profile registration or a
  scan-state change within 5 s, the main page's bottom lines read `Bluetooth not responding` over
  `Restart the watch`, with a red dot. A connection attempt never causes it, so a BMS out of range
  shows only the red dot. While a reading shows, a protection or switched-off output alert (R16)
  takes the bottom lines instead. A launch after USB ended the app mid-search may cause it, so close
  the app with BACK before you plug the watch in.

### Hours later

- [ ] **R1** Close the app with BACK after a live session: the glance shows the session's last SoC
  and `Updated just now`.
- [ ] **R9** The glance and the main page are in full color under 60 minutes after the last reading,
  muted from 60 minutes, and gray from 12 hours.
- [ ] **R17** From 12 hours after the last reading, the main page and the glance are gray. They show
  the SoC and the state that the projection had at 12 hours, with `Last seen` and the age. On the
  main page, the state word stands alone, larger and centered, with no triangle, watts, or time
  left, also for `Charging` and `Discharging`. The glance shows the word in place of the time left,
  with no triangle and no rate.
- [ ] **R21** Close the app while the battery charges close to full. When the projection reaches
  full, the glance shows `Full`, muted from 60 minutes after the last reading, until 12 hours after
  it.
- [ ] **R34** When it happens: at 0% while not charging, with a session mean current of +0.5 A or
  less, the page shows `0%` and `Empty` alone; charging at 0% still reads `Charging`. A discharging
  projection that reaches empty shows `Empty`.
- [ ] **R20** After the state changes, such as when a charger is plugged in during a discharge, the
  glance's rate and time left follow the new state only, with no mix of the old direction.

### Glance and complication

- [ ] **R24** The glance shows the current BMS's name as its title, and under the SoC, smaller and
  gray, the rate in percent per hour, such as `-6.0%/h`. The rate is hidden for `Full`, `Empty`,
  `Disconnected`, and a gray glance from 12 hours on. Nothing reaches the glance's right edge, and its
  margins match the other glances.
- [ ] **R40** On Glance Ultra or a Face It face, **Battery SoC** shows the glance's SoC, such as
  `80%`. It changes with each reading while the app is open, follows the glance within 15 minutes
  while the app is closed, and shows no value from 12 hours after the last reading.

### More than one BMS

- [ ] **R36** Checkable only with a second BMS that you've chosen. The app connects to the current
  BMS as soon as a search hears it. If the current BMS isn't heard within 2 s and the other chosen
  BMS is, the app starts connecting to that one at 2 s; with several heard, to the most recently
  used. Until that BMS sends its first reading, the pages keep showing the current BMS, with its
  name and values (R14). Outside the list, the app never connects to a BMS that you haven't chosen.
- [ ] **R39** Checkable only with nine BMSes. Choosing a ninth drops the least recently used chosen
  BMS: it no longer connects on its own, and its estimate is gone.
