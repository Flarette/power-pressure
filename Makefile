SHELL := /bin/bash

SDK := $(patsubst %/,%,$(shell cat "$(HOME)/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg"))
BIN := $(SDK)/bin
KEY ?= $(HOME)/.config/token-pressure/developer_key.der
DEVICE := venu3

APP_PRG := bin/power-pressure.prg
MOCK_PRG := bin/power-pressure-mock.prg
TEST_PRG := bin/power-pressure-test.prg
# The watch names the app's log after the .prg it installed, GARMIN/APPS/LOGS/POWER-PRESSURE.TXT, so the release
# keeps the live build's name, in a folder of its own so that neither overwrites the other.
RELEASE_PRG := bin/release/power-pressure.prg
TEST_TIMEOUT := 60
SIM_APPS = $$TMPDIR/com.garmin.connectiq/GARMIN/APPS
# The simulator files settings and Storage under the first prg name it ran for the app id:
# POWER-PRESSURE* for the builds here; the pattern also matches a name without the hyphen.
SIM_STORAGE = "$(SIM_APPS)"/SETTINGS/POWER*PRESSURE*.SET "$(SIM_APPS)"/DATA/POWER*PRESSURE*.*
# One simulator serves every checkout, so whatever drives it holds this lock; lockf waits up to 15 min,
# then fails. Recipes under the lock pass SIM_LOCKED=1, and the targets that lock check it.
SIM_LOCK := /tmp/power-pressure-sim.lock
LOCK_SIM := /usr/bin/lockf -k -t 900 $(SIM_LOCK) $(MAKE) --no-print-directory SIM_LOCKED=1
WAIT ?= 5
# The mock scenarios that SCENARIO numbers from 0, in the order of resources-mock/jsonData.xml and MockScenario.load:
# S3's main pages, Details pages, and BMS lists, then S4's glances, which the app seeds into Storage when it starts.
SCENARIOS := P1 P2 P3 P4 P5 P6 P7 P8 P9 P10 P11 P12 P13 P14 P15 P16 E1 E2 E3 E4 L1 L2 L3 G1 G2 G3 G4 G5 G6 G7 G8

# $(1) jungles, $(2) output, $(3) extra flags, $(4) a shell command to run first, such as a umask.
# macOS ships GNU make 3.81, which ignores .SHELLFLAGS, so pipefail is set here or tee hides monkeyc's exit code.
define compile
	@mkdir -p bin && rm -f $(2)
	$(if $(4),$(4); )set -o pipefail; "$(BIN)/monkeyc" -d $(DEVICE) -f "$(1)" -o $(2) -y "$(KEY)" -l 3 -w $(3) 2>&1 | tee $(2).log
	@if grep -q WARNING $(2).log; then echo "error: compiler warnings in $(2).log" >&2; exit 1; fi
endef

.PHONY: build build-mock test test-run sideload sim sim-scenario shot restart-sim hold-sim simulator screenshot

build:
	$(call compile,monkey.jungle,$(APP_PRG),)

build-mock:
	$(call compile,monkey.jungle;mock.jungle,$(MOCK_PRG),)

test:
	$(call compile,monkey.jungle;mock.jungle,$(TEST_PRG),--unit-test)
	@$(LOCK_SIM) test-run

# Run by test, under the lock.
test-run:
	@$(MAKE) --no-print-directory SIM_LOCKED=1 simulator
	@"$(BIN)/monkeydo" $(TEST_PRG) $(DEVICE) -t > bin/test.log 2>&1 & pid=$$!; \
	for i in $$(seq 1 $(TEST_TIMEOUT)); do kill -0 $$pid 2> /dev/null || break; sleep 1; done; \
	cat bin/test.log; \
	if kill -0 $$pid 2> /dev/null; then \
		pkill -P $$pid || true; kill $$pid || true; \
		echo "error: tests timed out after $(TEST_TIMEOUT) s" >&2; exit 1; \
	fi; \
	summary=$$(grep -Eo 'passed=[0-9]+, failed=[0-9]+, errors=[0-9]+' bin/test.log | tail -n 1 || true); \
	if [ -z "$$summary" ]; then echo "error: no test summary" >&2; exit 1; fi; \
	if [[ "$$summary" == passed=0,* ]]; then echo "error: no tests ran" >&2; exit 1; fi; \
	if [[ "$$summary" != *"failed=0, errors=0" ]]; then echo "error: $$summary" >&2; exit 1; fi

# A release build for the watch: debug information stripped, with the same behavior. It doesn't use the simulator.
sideload:
	@mkdir -p $(dir $(RELEASE_PRG))
	$(call compile,monkey.jungle,$(RELEASE_PRG),-r)
	open -a /Applications/OpenMTP.app
	open -R $(RELEASE_PRG)
	@echo "copy $(RELEASE_PRG) to GARMIN/APPS on the watch"

# Outside the lock, each of these runs again inside it.
ifndef SIM_LOCKED
sim sim-scenario shot restart-sim hold-sim simulator screenshot:
	@$(LOCK_SIM) $@
else
# Holds the simulator until monkeydo ends, such as with Ctrl-C.
sim: $(if $(SCENARIO),sim-scenario,build-mock) simulator
	"$(BIN)/monkeydo" $(MOCK_PRG) $(DEVICE)

# `make shot SCENARIO=<n> OUT=<file>` runs scenario n as sim does, captures it after WAIT seconds, and
# ends the run. monkeydo doesn't return while the app runs, so sim and screenshot can't be chained.
shot: $(if $(SCENARIO),sim-scenario,build-mock) simulator
	@if [ -z "$(OUT)" ]; then echo "usage: make shot SCENARIO=<n> OUT=<file>" >&2; exit 1; fi
	@"$(BIN)/monkeydo" $(MOCK_PRG) $(DEVICE) > bin/shot.log 2>&1 & pid=$$!; \
	sleep $(WAIT); \
	$(MAKE) --no-print-directory screenshot; status=$$?; \
	pkill -P $$pid 2> /dev/null; kill $$pid 2> /dev/null; exit $$status

# For a stuck simulator: a blank window, or a test run that never returns.
restart-sim:
	pkill -x simulator || true
	@sleep 2
	@$(MAKE) --no-print-directory simulator

# `make hold-sim RUN='<commands>'` holds the lock across several simulator steps. RUN must end on its own.
hold-sim:
	@bash -c "$$RUN"

# `make sim SCENARIO=<n>` starts mock scenario n on fresh settings and Storage.
sim-scenario:
	@set -- $(SCENARIOS); \
	if ! [[ "$(SCENARIO)" =~ ^[0-9]+$$ ]] || (( 10#$(SCENARIO) >= $$# )); then \
		echo "error: SCENARIO must be 0 to $$(($$# - 1))" >&2; exit 1; \
	fi; \
	shift $$((10#$(SCENARIO))); echo "scenario $(SCENARIO): $$1"
	@mkdir -p bin/sim
	@printf '<properties>\n    <property id="mockScenario" type="number">%s</property>\n</properties>\n' \
		"$(SCENARIO)" > bin/sim/properties.xml
	@echo 'base.resourcePath = $$(base.resourcePath);$(CURDIR)/bin/sim' > bin/sim.jungle
	$(call compile,monkey.jungle;mock.jungle;bin/sim.jungle,$(MOCK_PRG),)
	rm -f $(SIM_STORAGE)

simulator:
	@if ! pgrep -x simulator > /dev/null; then \
		"$(BIN)/connectiq" > /dev/null 2>&1 & \
		for i in $$(seq 1 30); do pgrep -x simulator > /dev/null && break; sleep 1; done; \
		pgrep -x simulator > /dev/null || { echo "error: simulator did not start" >&2; exit 1; }; \
		sleep 3; \
	fi

screenshot:
	@if [ -z "$(OUT)" ]; then echo "usage: make screenshot OUT=<file>" >&2; exit 1; fi
	@id=$$(swift -e 'import CoreGraphics; let l = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as! [[String: Any]]; for w in l where ["Connect IQ Device Simulator", "ConnectIQ"].contains(w["kCGWindowOwnerName"] as? String ?? "") && (w["kCGWindowName"] as? String ?? "").hasPrefix("CIQ Simulator") && (w["kCGWindowLayer"] as? Int ?? 1) == 0 { print(w["kCGWindowNumber"]!); break }'); \
	if [ -z "$$id" ]; then echo "error: simulator window not found" >&2; exit 1; fi; \
	screencapture -x -o -l "$$id" "$(OUT)"
endif