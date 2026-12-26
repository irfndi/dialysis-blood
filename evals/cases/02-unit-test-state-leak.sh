#!/usr/bin/env bash
# 02 — Test state leaks across runs through XDG_STATE_HOME.
#
# Observed on this device (where XDG_STATE_HOME=/home/<user>/.local/state):
#   blood test
#   fail app.schedule_tests.schedule run is dry-run by default and applies
#        budget and age guards: 78 != 3
# read_logs() resolves the state dir through XDG_STATE_HOME, so the real
# ~/.local/state/dialysis/schedule-logs.jsonl accumulates into logs.len().
# Fix: scripts/test-unit.sh runs blood test with an isolated state dir.
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

polluted="$EVAL_TMP/xdg"
mkdir -p "$polluted/dialysis"
python3 - "$polluted/dialysis/schedule-logs.jsonl" <<'PY'
import json, sys
line = {
    "ts": "2026-12-25T12:23:11.471111598Z",
    "schedule_run_id": "sched-eval-1",
    "rule": "nightly",
    "dry_run": True,
    "status": "ok",
    "freed_bytes": 0,
    "planned_bytes": 8,
    "items": 2,
    "budget_skipped": 1,
    "exit_code": 0,
    "errors": [],
}
with open(sys.argv[1], "w") as f:
    for i in range(5):
        row = dict(line, schedule_run_id=f"sched-eval-{i}")
        f.write(json.dumps(row) + "\n")
PY

# Raw blood test must fail against the polluted state (the real leak).
run_capture "$EVAL_TMP/raw.log" env -u DIALYSIS_STATE_DIR XDG_STATE_HOME="$polluted" \
  bash -c "cd '$REPO_ROOT' && export PATH=\"\$HOME/.blood/bin:\$PATH\" && blood test -k 'schedule run is dry-run'"
if [ "$status" -eq 0 ]; then
  eval_fail "raw blood test unexpectedly passed with polluted XDG_STATE_HOME"
fi
grep -qE "!= 3" "$EVAL_TMP/raw.log" || { cat "$EVAL_TMP/raw.log" >&2; eval_fail "leak did not reproduce the observed count mismatch"; }
eval_repro "raw blood test fails against polluted state: $(grep -m1 '!= 3' "$EVAL_TMP/raw.log" | tr -s ' ')"

# Guard: the isolated wrapper passes in the same polluted environment.
run_capture "$EVAL_TMP/iso.log" env -u DIALYSIS_STATE_DIR XDG_STATE_HOME="$polluted" \
  bash "$REPO_ROOT/scripts/test-unit.sh" -k 'schedule run is dry-run'
[ "$status" -eq 0 ] || { cat "$EVAL_TMP/iso.log" >&2; eval_fail "scripts/test-unit.sh did not isolate the state"; }
grep -q "passed=1 failed=0" "$EVAL_TMP/iso.log" || { cat "$EVAL_TMP/iso.log" >&2; eval_fail "isolated test run did not pass the schedule test"; }

eval_pass "leak reproduced and scripts/test-unit.sh isolates state"
