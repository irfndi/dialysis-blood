# Failure-history eval suite

Re-runnable evals for the failure modes this project actually hit during its
crew waves (2026-12-24 → 2026-12-25). Each case recreates one failure from the
history (prints a `REPRO:` line with the observed symptom) and then checks that
the repo's tooling catches or prevents it. Cases fail on the old state and pass
once the fix is in place, so the score is a regression guard for our tooling.

## Run

```bash
./evals/run.sh                 # every case
./evals/run.sh 01 05           # cases whose name contains a substring
EVAL_REBUILD=1 ./evals/run.sh  # rebuild the cached binary first
```

The runner prints a pass/fail line per case and a total score, keeps per-case
logs in `evals/.results/` (gitignored) and needs the Blood toolchain on `PATH`
(`export PATH="$HOME/.blood/bin:$PATH"`). The binary used by the CLI cases is
cached at `evals/.cache/dialysis`; a cold build takes ~40 s.

## Cases

| # | Failure | Observed in history | Guard |
|---|---|---|---|
| 01 | `package.lock` pinned to an older Blood toolchain | every CI job failed `blood pkg fetch`: "`tui` exceeds its package.blood edge … run blood pkg update" (runs 51788789848, 51785757719) | `scripts/check-lock.sh` (+ `--fix`), `scripts/preflight.sh`, CI `blood pkg fetch` |
| 02 | Test state leaks across runs | local `blood test` failed `schedule run is dry-run …`: `78 != 3` because `XDG_STATE_HOME` points at the real state dir | `scripts/test-unit.sh` |
| 03 | Invalid workflow YAML | `release.yml` from #40 was not valid YAML → zero-job Release runs, 422 dispatch | `scripts/check-workflows.sh`, `scripts/preflight.sh`, CI step |
| 04 | Changesets ran `npx` without devDependencies | Changesets workflow failed on every push: "could not determine executable to run" | `scripts/check-workflows.sh` |
| 05 | Version literals drifted from `package.json` | `--version` stayed 0.0.1 while package.json was 0.0.2 (old `sync-version.mjs` only touched `package.blood`) | `scripts/sync-version.mjs` (idempotence + coverage of every literal) |
| 06 | Packaging aliases shipped opt-in instead of ready to use; alias smoke asserted the wrong banner | Homebrew/AUR/Scoop installed only `dialysis` and told users to symlink aliases by hand after #37, `mole --version` compared to `dialysis --version` (#41) | `scripts/check-packaging-aliases.sh --bin`, CI packaging job |
| 07 | macOS hosted-runner capacity cancels misread as code failures | macos job `cancelled` with `steps: []` after 15 min (run 51643633245) vs real lock-pin failures | `scripts/classify-run.py` |
| 08 | Merge conflicts on generated files (`docs/coverage.md` + `package.lock`) | every PR in the wave conflicted after sequential merges | `scripts/resolve-merge.sh`, `scripts/measure-coverage.py --merge` |
| 09 | `analyze` totals truncated with the top-N list | issue #21: directory total was the top-N sum, no "top N of M" label | `scripts/e2e.sh` + evals guard ("top 2 of 5", `total_entries`) |
| 10 | macOS-vs-Linux fixture assumption in the schedule test | macOS-only failure `planned_bytes 0 != 8` (DIAL-33/#38): both files nested in one `Library/Caches` dir | `tests/schedule_tests.blood` macOS branch + `scripts/e2e-macos.sh` in CI |
| 11 | Chained commands in `changesets/action` `version:` input | run 51890383001: "Too many arguments passed to changesets - we only accept the command name as an argument" | `scripts/version-packages.sh`, `scripts/check-workflows.sh` |
| 12 | macOS-only schedule install-failure test blocked a hardcoded systemd path | run 52030083694, macOS job only: "schedule edit and enable surface install failures" failed because launchd install ignores `~/.config/systemd/user` | `tests/schedule_tests.blood` blocks `app.schedule.unit_dir`/`launchd_dir`, eval shape check |
| 13 | Cohort-dependent dogfood clean returned exit 4 (partial) | issue #104: full `blood test` run got `4 != 0` on the dogfood clean test; standalone and `BLOOD_TEST_COHORT=0` passed | `perform_clean_with_ctx` + `scan_ctx_with_snapshot` per-test snapshot, regression test |
| 14 | Pinned Blood toolchain missing or mismatched | `blood` on PATH v0.0.30 while `package.lock` pins v0.0.29, CI `blood pkg fetch` rejected the lock | `scripts/with-pinned-blood.sh`, `scripts/check-lock.sh`, `scripts/preflight.sh` |
| 15 | Timing flakes: alias fuzz 30 s timeout under load, concurrent clean exit 3 | `compat_tests.alias name fuzz … timed out after 30000 ms`; `e2e FAIL: concurrent clean 1 exit 3 (want 0)` (1/8 runs) | bounded exhaustive alias fuzz, cheap native-id lookup, `vanished_denial` in scan+remove, `scripts/flake-check.sh` |

Cases 06, 09 and 10 guard fixes that were already merged before the suite
existed; the other cases measure tooling added with this suite. Case 10 is a
shape check only — macOS candidate semantics can only be executed on the macOS
CI job.

## Adding a case

Create `evals/cases/<nn>-<slug>.sh`, start with

```bash
#!/usr/bin/env bash
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"
```

Use `eval_repro "…"` to record the failure you recreate, `copy_repo <dir>` for a
throwaway working tree, `ensure_dialysis_bin` for the CLI binary, and
`run_capture <log> <cmd…>` for commands expected to fail. Exit 0 only when the
guard is satisfied; anything non-zero marks the case failed. Keep fixtures
inside `$EVAL_TMP` (the runner creates and removes it per case).

## Baseline

Run against `423bf8e` (main before this suite) with only `evals/` copied in,
the reproduction lines still print for every case while the guards for the
tooling added here fail (01–05, 07, 08). See `evals/BASELINE.md`.
