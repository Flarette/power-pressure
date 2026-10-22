# External audit of Power Pressure v1

You are auditing the `v1` branch of Power Pressure, a Connect IQ watch app with a glance and a
complication for a Garmin Venu 3. It reads a JBD battery BMS over Bluetooth LE and estimates the
battery's state between visits. The code is Monkey C, built with Connect IQ SDK 9.3.0 under strict
type checking (`-l 3`).

## Stance

Zero trust: assume the code is faulty until a probe of yours shows otherwise. The existing tests
assert their authors' assumptions; correctness is shown only by your own probes.

## Premises

- Types agree with runtime values.
- Unexpected behavior raises an explicit error; silent degradation is a bug.
- API misuse that compiles is a design gap.
- Prefer decomposition over complexity, for reuse.

## Inputs

- **The plan**, `docs/plan.md`: the owner rulings (R1 to R40) and orchestrator defaults (D1 to D50)
  in its conventions register, the building blocks, the spec tables S1 to S6, the work package
  entries, and the dated errata, which record every later ruling. The plan states intent; you
  measure the code against it.
- **The design**, `docs/design.md`, and the approved mockup, `docs/screens.html`.
- **The branch**: `source/` (the app), `source-mock/` (unit tests, the mock link, and its
  scenarios), `resources*/`, the jungles, the manifest, and the `Makefile`.
- **Toolchain notes**: `/Users/geruch/repos/garmin/.claude/skills/connect-iq/` (`SKILL.md`,
  `simulator.md`, `testing.md`).

Don't flag these unless the code doesn't do what they say:

- The owner rulings R1 to R40 and the defaults D1 to D50, as the register and errata state them.
- Costs the plan accepts: no background Bluetooth (R7); no connect timeout, because closing the
  app is the only cutoff (R30); identity by `ScanResult.equals`, unproven with two batteries
  (R12); the glance's 0.825 scale (D47).
- Deferred design: everything in `docs/DEFERRED.md` and the plan's out-of-scope list.
- What only the watch can measure, which the owner's watch test (`docs/watch-test.md`) covers.

## Deliverables

- **Probes and smoke tests**, committed in your audit worktree as evidence: unit tests under
  `source-mock/audit/` annotated `(:test)`, which `make test` compiles and runs, and any scripts
  under `audit/`. Leave `source/` untouched.
- **A report**, `audit/report.md`, committed with the probes, in four parts: completeness against
  the plan, correctness, code style, and code structure. One finding per item, each with:
  - an ID (A1, A2, ...) and a severity (blocker, major, minor, or nit);
  - the evidence probe (its file and test name) and its result;
  - the execution path, as `file:line` steps;
  - a fix proposal.
