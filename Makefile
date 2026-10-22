SHELL := /bin/bash

SDK := $(patsubst %/,%,$(shell cat "$(HOME)/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg"))
BIN := $(SDK)/bin
KEY ?= $(HOME)/.config/token-pressure/developer_key.der
DEVICE := venu3

APP_PRG := bin/power-pressure.prg
MOCK_PRG := bin/power-pressure-mock.prg
TEST_PRG := bin/power-pressure-test.prg
TEST_TIMEOUT := 60
SIM_APPS = $$TMPDIR/com.garmin.connectiq/GARMIN/APPS
# The simulator files settings and Storage under the first prg name it ran for the app id:
# POWER-PRESSURE* for the builds here; the pattern also matches a name without the hyphen.
SIM_STORAGE = "$(SIM_APPS)"/SETTINGS/POWER*PRESSURE*.SET "$(SIM_APPS)"/DATA/POWER*PRESSURE*.*

# $(1) jungles, $(2) output, $(3) extra flags, $(4) a shell command to run first, such as a umask.
# macOS ships GNU make 3.81, which ignores .SHELLFLAGS, so pipefail is set here or tee hides monkeyc's exit code.
define compile
	@mkdir -p bin && rm -f $(2)
	$(if $(4),$(4); )set -o pipefail; "$(BIN)/monkeyc" -d $(DEVICE) -f "$(1)" -o $(2) -y "$(KEY)" -l 3 -w $(3) 2>&1 | tee $(2).log
	@if grep -q WARNING $(2).log; then echo "error: compiler warnings in $(2).log" >&2; exit 1; fi
endef

.PHONY: build build-mock test test-run sim sim-scenario simulator screenshot

build:
	$(call compile,monkey.jungle,$(APP_PRG),)

build-mock:
	$(call compile,monkey.jungle;mock.jungle,$(MOCK_PRG),)

# One simulator serves every checkout, so test runs take turns; lockf waits up to 15 min for the last one.
test:
	$(call compile,monkey.jungle;mock.jungle,$(TEST_PRG),--unit-test)
	@/usr/bin/lockf -k -t 900 /tmp/power-pressure-sim.lock $(MAKE) --no-print-directory test-run

test-run:
	@$(MAKE) --no-print-directory simulator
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

sim: $(if $(SCENARIO),sim-scenario,build-mock) simulator
	"$(BIN)/monkeydo" $(MOCK_PRG) $(DEVICE)

# `make sim SCENARIO=<n>` starts mock scenario n on fresh settings and Storage.
sim-scenario:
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
