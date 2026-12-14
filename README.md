# Power Pressure

Power Pressure is a Garmin Connect IQ watch app for the Venu 3 that reads a JBD battery BMS over
Bluetooth LE. While it's connected, the main page shows the state of charge (SoC), whether the
battery is charging or discharging, the power in watts, the time left, and the voltage and current.
A swipe up shows the Details page: the temperatures, the capacity, the cycle count, the balancing
cells, and the charge and discharge switches.

The glance and a watch-face complication show the SoC between visits. They never use Bluetooth:
they project the SoC from what the app saved during its last connection. The app is read-only. The
only command it sends to the BMS is `DD A5 03 00 FF FD 77`, the read of basic information.

## Prerequisites

- macOS with Xcode Command Line Tools (for `make`).
- The Connect IQ SDK 9.3.0, installed and set as the current SDK in the Connect IQ SDK Manager.
- The Venu 3 device files: in the SDK Manager, open **Devices** and download **Venu 3**.
- A developer key in `~/.config/token-pressure/developer_key.der`, the key that Token Pressure also
  uses. To create one, run:

  ```sh
  mkdir -p ~/.config/token-pressure && cd ~/.config/token-pressure
  openssl genrsa -out developer_key.pem 4096
  openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt
  chmod 600 developer_key.pem developer_key.der
  ```

  To use a key elsewhere, pass `KEY=<path>` to `make`.
- [OpenMTP](https://openmtp.ganeshrvel.com/) in `/Applications/OpenMTP.app`, to copy the app to the
  watch.
- A JBD BMS whose Bluetooth name starts with `JBD-`, or that advertises service `FF00`.

## Build and test

| Command | What it does |
|---|---|
| `make build` | Builds the live app, `bin/power-pressure.prg`, and fails on any compiler warning. |
| `make build-mock` | Builds the mock app, which replays a scenario instead of using Bluetooth. |
| `make test` | Builds the unit tests and runs them in the simulator, with a 60 s limit. |
| `make sim SCENARIO=<n>` | Runs mock scenario `<n>` on fresh settings and Storage, until you press Ctrl-C. |
| `make shot SCENARIO=<n> OUT=<file>` | Runs mock scenario `<n>` and saves a screenshot of the simulator to `<file>`. |
| `make restart-sim` | Quits a stuck simulator and starts it again. |
| `make sideload` | Builds the release app for the watch. See [Install the app on the watch](#install-the-app-on-the-watch). |

`SCENARIO` is a number from 0 to 30, in the order of `SCENARIOS` in the `Makefile`. One simulator
serves every checkout of this repository, so the commands that use it take turns: each one waits up
to 15 minutes for another checkout's run to finish. `make shot` needs the Screen Recording
permission for your terminal app; without it, the screenshot shows only the desktop.

If the simulator window stays blank, `make test` never finishes, or `make sim` or `make shot` shows
the previous scenario, run `make restart-sim` and run the command again.

## Install the app on the watch

1. Connect the watch to your Mac with its USB cable.
2. Run `make sideload`.

   The command builds a release `bin/release/power-pressure.prg`, opens OpenMTP, and shows the file
   in Finder. The release build has no debug information, which makes it much smaller than the
   build from `make build`, and it works the same way.
3. In OpenMTP, copy `bin/release/power-pressure.prg` to the `GARMIN/APPS` folder on the watch.
4. Quit OpenMTP and disconnect the watch.

   The watch installs the app and removes the `.prg` from `GARMIN/APPS`, so an empty folder is
   normal. **Power Pressure** appears in the watch's app list. A new build installs over the old one
   as an update.
5. Open **Power Pressure** once, and choose your BMS as described in the next section. The first
   launch also starts the background updates of the complication.

## Choose the first BMS

The BMS accepts one connection at a time, and it doesn't advertise while the JBD app on your phone
is connected to it.

1. Close the JBD app on your phone.
2. Near the BMS, open **Power Pressure**.

   The first launch opens on **Choose a BMS**. The list shows each BMS that's advertising now, with
   its name and its signal in dBm, strongest first, and it updates while it's open. It reads
   `Searching...` until a BMS appears, and `No BMS found` over `Still searching` after 10 s with
   none. It keeps searching either way.
3. Tap your BMS.

   The app returns to the main page and connects. The page reads `Connecting...` until the first
   reading arrives. Then a green dot and `Live` show at the top.

   The first connection to a BMS may show a system prompt about pairing. Accept it; later
   connections don't show it.

To leave the list without choosing, press BACK. On the first launch, BACK closes the app.

To switch to another BMS later, press START on the main page or the Details page. The list marks the
current BMS with `· current`. START in the list clears it and searches again, and BACK returns to the
page you came from. The app keeps up to eight BMSes and forgets the least recently used one when you
choose a ninth.

## Use the app

- Swipe up or down to move between the main page and the Details page. A tap on either page does
  nothing.
- The dot at the top shows the connection: green while readings arrive, orange while the app is
  trying, and red once it has been trying for 10 s or more, or when Bluetooth isn't responding.
  Trying means searching, connecting, or having missed two replies in a row; after missed replies,
  the values stay on the latest reading. After 10 s of trying, a red dot means only that the BMS
  hasn't answered for that long, or that a dropped connection isn't back. The BMS being out of
  range, or the JBD app on your phone holding it, are possible causes. A page with no data yet shows
  only `Connecting...`, with no dot until it turns red. The app keeps trying until it leaves the
  screen.
- When the app leaves the screen, such as when the watch face takes over, it releases the BMS, so the
  JBD app on your phone can connect. When the app comes back, it searches and reconnects on its own.
- If the main page reads `Bluetooth not responding` over `Restart the watch`, the watch didn't
  confirm the app's Bluetooth setup or a change to its search within 5 s. Restart the watch.

## Add the glance

1. On the watch face, scroll to the end of the glance list.
2. Select **Edit**, then **Add**, and select **Power Pressure**.

The glance shows the current BMS's name, its SoC, how fast the SoC changes in percent per hour, the
time left or a state such as `Full`, and how old the data is. It reads `No BMS yet` until the app
has received a first reading from a BMS that you chose, and `No data yet` while the current BMS has
no saved data.

## Show the SoC on a watch face

Power Pressure publishes the current BMS's SoC as a complication named **Battery SoC** (short label
**BATT**), as text such as `80%`. Watch faces that support third-party complications can show it.

- While the app is open and connected, the value changes with every reading.
- While the app is closed, a background service updates the value every 15 minutes from the saved
  data, without Bluetooth. The service starts the first time that you open the app.
- The complication has no value while no BMS is chosen, before the first reading, and from 12
  hours after the last reading.

### Glance Ultra

Glance Ultra by MobileDriveway shows a third-party complication through its **Custom Complication**
setting, from version 1.31 on. Install Glance Ultra 1.31 or later from the Connect IQ Store, and make
it your watch face. Then set it up in two separate steps:

1. In the watch's own customization settings, choose Power Pressure's **Battery SoC** as the source
   of the watch's custom complication.
2. In Glance Ultra's settings, select its **Custom Complication** field.

Glance Ultra shows the value as it is, such as `80%`. The exact menu names may differ with the watch
software. For Glance Ultra's own instructions, see its
[Connect IQ Store page](https://apps.garmin.com/en-US/apps/1bed8f69-2e34-46e4-9786-3166fa3c6ab2).

### Face It

Face It shows Power Pressure's complication as **Battery SoC**. Add it to a Face It face to see the
SoC there. The exact menu names for this depend on the watch software.

## License

Power Pressure is released under the MIT License. See [LICENSE](LICENSE).
