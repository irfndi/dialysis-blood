# Baseline vs. fixed — DIAL-47 (2026-12-25)

Command: `./evals/run.sh` with the same `evals/` directory laid over two trees:

- **before** — `origin/main` at `423bf8e` (the checkout this suite was built on, before any of the tooling here landed).
- **after** — `423bf8e` + the tooling and eval cases from this PR.

| Case | before | after | What changed |
|---|---|---|---|
| 01 lock-pin-mismatch | fail | pass | `scripts/check-lock.sh` (+`--fix`), `scripts/preflight.sh` |
| 02 unit-test-state-leak | fail | pass | `scripts/test-unit.sh` |
| 03 workflow-yaml | fail | pass | `scripts/check-workflows.sh` |
| 04 changesets-install | fail | pass | `scripts/check-workflows.sh` |
| 05 version-sync | pass | pass | guard for #44 (already fixed) |
| 06 packaging-alias-collision | fail | pass | `scripts/check-packaging-aliases.sh` (guards #37/#41) |
| 07 macos-runner-capacity-cancel | fail | pass | `scripts/classify-run.py` + real run fixtures |
| 08 coverage-lock-merge-conflict | fail | pass | `scripts/resolve-merge.sh`, `measure-coverage.py --merge` |
| 09 analyze-totals-truncation | pass | pass | guard for issue #21 (already fixed) |
| 10 macos-fixture-candidates | pass | pass | guard for #38 fixture shape (already fixed) |

**Score: before 3/10 → after 10/10.**

On the before tree every case still prints its `REPRO:` line (the failure
symptom is recreated from history, e.g. the exact `pkg: package.lock: 'tui'
exceeds its package.blood edge` error, the `N != 3` schedule log leak, and the
non-YAML `release.yml`), and only the guard step fails because the tooling did
not exist yet. Cases 05, 09, 10 passed before because their fixes were already
merged; they stay as regression guards.
