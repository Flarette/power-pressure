# Rounds

## Power Pressure v1, October 2026

The owner runs a mains-charged LiFePO4 backup battery, eight cells at about
26 V behind a JBD SP16S020 BMS, for blackouts that usually last 4 to 6 hours,
with brief returns of mains power. They wanted its state of charge, whether
it's charging or discharging, and the time left on their Garmin Venu 3,
without opening the JBD phone app. The BMS accepts one Bluetooth LE
connection at a time and needs no bonding or password, which matters because
the Venu 3 has no Connect IQ bonding APIs. Connect IQ can't use Bluetooth in
the background, so the app connects only while it's open, and the glance and
complication estimate the battery between visits from what the app saved.

The design round settled the model behind every surface. Each Bluetooth
session saves one snapshot, and snapshots form a cycle whose rate projects
the SoC and the time left. A new cycle starts on a change of state, after a
gap of more than 12 hours, or when the capacity moves the wrong way by more
than 1%, which is how a brief return of mains looks. Twelve hours after the
last snapshot the projection stops where it was and turns gray, because an
older estimate is a guess. The inverter draws about 30 W, so a current within
±0.5 A means the battery is full or disconnected, never idle; `Empty` mirrors
`Full`. Colors carry freshness rather than state: full under an hour, muted
after, gray from 12 hours, with only the state word colored by direction. The
app is strictly read-only and sends a single command, the basic-information
read, and messages stay short without listing causes.

A probe build answered what the documentation couldn't, on the owner's
watch, and its results redesigned the plan on 22 October. Calling
`pairDevice` on a saved scan result once hung for 239 seconds and left Connect
IQ's Bluetooth unresponsive until a restart, so the app always scans first
and keeps the scan running until connected, which also cut connection time
from 4 to 15 seconds to about one. The BMS stops advertising while the phone
app holds it, the watch reconnects on its own after a drop, and the app keeps
running behind the always-on watch face, so the app releases the BMS
whenever it leaves the screen, letting the phone app connect. The
advertisement carries only the name and service `FF00`, with no address, so
a saved BMS is matched by comparing scan results; that is unproven with two
batteries in range. The owner first asked for a connection timeout, then
ruled that closing the app is the only cutoff: timeouts decide only when the
dot turns red or a message appears. The redesign also added a list of up to
eight chosen BMSes with automatic switching among them, a Details page, and a
complication for Glance Ultra, kept fresh by a background service every 15
minutes without Bluetooth.

Nineteen work packages built it, each by a fresh agent with only its slice
of the plan, reviewed by the orchestrator and an adversarial Codex review.
Two ran beside the main sequence in their own worktrees, so every simulator
command in the Makefile takes a lock and each checkout waits its turn. The
reviews caught a session that could miss scan confirmations, which became
the rule that each scan request has its own 5-second wait, and a watch
checklist whose first draft contradicted several rulings. A comment cleanup
then deleted narrating comments and pinned the behavior they described in
33 new tests.

An external audit found four real issues, all fixed in WP19. The page
switched to a fallback BMS as soon as the app started connecting to it,
because an accepted design choice made the session's key the connection
target; the session now tracks the BMS the pages show separately, so a
fallback shows only from its first reading while a BMS tapped in the list
shows at once. A minute into a session, the 60-second save put the session's
snapshot into Storage and the page appended it again, which could trigger the
bounce rule and drop the history; the plan had never said which cycle the
pages get, and now they get the cycle as it was at the session's start. A
list row kept an old name when its latest advertisement had none, and the
link accepted any bytes; it now has a single `requestBasic` call, so no other
command can even compile. The owner also ruled that a balancing list too wide
for its column shows a count such as `8 cells`.

The owner ran the merged build on the watch, and it connected. That run left
no log, because the watch writes one only when `POWER-PRESSURE.TXT` already
exists in `GARMIN/APPS/LOGS`. The app's Storage sits in files named after
the probe, which shares its app ID: `power-pressure-probe.DAT` grew from 248
to 1,752 bytes. The owner's full
checklist, `docs/watch-test.md`, was still open at merge, including what only
the watch can show: the pairing prompt on a first connection, the background
cadence of the complication, and the glance's margins. Code comments cite
the plan's rulings and tables, such as `R14`, `D7`, or `S3`, and the probe's
questions; they refer to `docs/plan.md` and `docs/probe.md` at commit
`06bbc1b`, which git history keeps.
