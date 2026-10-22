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
- [ ] **R13** The list shows only JBD BMSes, none of your other Bluetooth devices, such as the phone
  or headphones. After a tap on a row, the app connects within a few seconds. If a pairing prompt
  appears, accept it: the app still connects, rather than staying at `Connecting...` with an orange
  or red dot.
- [ ] **R12** Close the app with BACK and open it again: it connects to the same BMS without the
  list, and the page and the glance show the name that the list showed.
- [ ] **R6** On the main page and the Details page, a tap does nothing and START opens the list. In
  the list, a tap on a row chooses that BMS.
- [ ] **R38** Right after you choose a BMS for the first time, the main page shows only
  `Connecting...` and the page dots. If you swipe up right after the app opens, the Details page
  shows the same until the session's first reading.

### While live

- [ ] **R35** The dot before the top line is green while readings arrive, orange while the app
  searches, connects, or has missed two replies in a row, and red after 10 s of trying. The top line
  reads `Live` over this session's reading, even a frozen one, and the age otherwise.
- [ ] **R4** The SoC and the watts match the JBD app's latest reading. When you switch a load on or
  off, the watts change at the next reading, and the time left changes only gradually.
- [ ] **R8** The bottom line shows the voltage and current, such as `26.08 V · 7.54 A`, only while
  live. Opened out of range, the page has no bottom line.
- [ ] **R11** Only the state word and its triangle are colored: blue for `Charging` and `Full`,
  violet for `Discharging` and `Empty`, and blue-gray for `Disconnected`. The watts and the other
  numbers are white while live and recent.
- [ ] **R10** The ring is green above 30%, orange from 10% to 30%, and red below 10%.
- [ ] **R23** At the same SoC, the ring has the same color while charging and while discharging.
- [ ] **R25** A SoC of 99% or more reads `100%`.
- [ ] **R18** At 99% or more and not discharging, the page shows `100%` and `Full`, with no watts and
  no time left. Discharging at 100% still reads `Discharging`.
- [ ] **R19** From 1% to 98%, with no charger and no load, the page shows `Disconnected` alone, with
  no watts and no time left.
- [ ] **R3** With a load or a charger that draws less than 0.5 A on average over the session, the
  state reads `Disconnected`, not `Discharging` or `Charging`.
- [ ] **R27** `Full`, `Empty`, and `Disconnected` stand alone on their line, larger and centered.
- [ ] **R22** No value carries a `~`, and the power line never says `avg`. An estimate looks like a
  reading apart from its colors and the missing `Live`.
- [ ] **R37** Swipe up: the Details page shows the temperatures, the remaining and nominal capacity,
  the cycle count, the balancing cells, and the charge and discharge switches, and they match the
  JBD app.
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
- [ ] **R32** When it happens: if the watch's Bluetooth stops answering, the main page reads
  `Bluetooth not responding` over `Restart the watch` within about 5 s, and a restart fixes it.
  Bluetooth can stop answering after USB ends the app mid-search, so close the app with BACK before
  you plug the watch in.

### Hours later

- [ ] **R1** Close the app with BACK after a live session: the glance shows the session's last SoC
  and `Updated just now`.
- [ ] **R9** The glance and the main page are in full color under 60 minutes after the last reading,
  muted from 60 minutes, and gray from 12 hours.
- [ ] **R17** From 12 hours after the last reading, the main page and the glance are gray. They
  show the SoC and the state that the projection had at 12 hours, the state word alone, no watts,
  no time left, and `Last seen` with the age.
- [ ] **R21** Close the app while the battery charges close to full. When the projection reaches
  full, the glance shows `Full`, muted from 60 minutes after the last reading, until 12 hours after
  it.
- [ ] **R34** When it happens: at 0% while not charging, the page shows `0%` and `Empty` alone;
  charging at 0% still reads `Charging`. A discharging projection that reaches empty shows `Empty`.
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

- [ ] **R36** Needs a second BMS that you've chosen. With the current BMS out of range and the other
  in range, the app connects to the other one about 2 s after it starts searching. It never
  connects to a BMS that you haven't chosen.
- [ ] **R39** Needs nine BMSes, so the unit tests cover it. When you choose a ninth BMS, the app
  forgets the least recently used one and its history.
