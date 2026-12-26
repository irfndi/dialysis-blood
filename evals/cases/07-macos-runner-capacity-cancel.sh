#!/usr/bin/env bash
# 07 — macOS runner capacity cancel misread as a code failure.
#
# Observed: GitHub-hosted macOS runners were repeatedly never acquired; the
# macos job sat for ~15 minutes and was cancelled with zero steps run
# ("not acquired by Runner of type hosted"). The run summary says
# "failure" because of that cancelled job, so agents treated it as a code
# failure and re-ran code fixes. Real code failures look different: run
# 51788789848 failed at "Fetch Blood dependencies" with a stale package.lock
# ref pin ("`tui` exceeds its package.blood edge ... run blood pkg update").
# Fix: scripts/classify-run.py separates the two from real run payloads, and
# this case pins its verdicts against captured API fixtures.
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

FIXTURES="$REPO_ROOT/evals/fixtures/runs"
CLASSIFIER="$REPO_ROOT/scripts/classify-run.py"
[ -f "$CLASSIFIER" ] || eval_fail "missing $CLASSIFIER"
for f in capacity-cancel.json lock-pin-failure.json green.json lock-pin.log; do
  [ -f "$FIXTURES/$f" ] || eval_fail "missing fixture evals/fixtures/runs/$f"
done

eval_repro "macOS capacity cancel (run 51643633245) reports run conclusion=failure while the macos job ran 0 steps and only macos-latest was never acquired; misread as a code failure"

# 1. Capacity cancel: exit 0, verdict capacity-cancel, no failing step.
set +e
python3 "$CLASSIFIER" --json "$FIXTURES/capacity-cancel.json" --print-json >"$EVAL_TMP/capacity.json" 2>"$EVAL_TMP/capacity.err"
status=$?
set -e
if [ "$status" -ne 0 ]; then
  cat "$EVAL_TMP/capacity.err" "$EVAL_TMP/capacity.json" >&2
  eval_fail "classifier exited $status for capacity-cancel fixture (expected 0)"
fi
python3 - "$EVAL_TMP/capacity.json" <<'PY' || eval_fail "capacity-cancel payload is not the expected machine object"
import json, sys
m = json.load(open(sys.argv[1]))
assert m["verdict"] == "capacity-cancel", m["verdict"]
assert "macos" in m["reason"], m["reason"]
assert "do not change code" in m["advice"], m["advice"]
macos = next(j for j in m["jobs"] if j["name"] == "macos")
assert macos["conclusion"] == "cancelled", macos
assert macos["steps_run"] == 0, macos
assert macos["capacity_cancel"] is True, macos
PY
python3 "$CLASSIFIER" --json "$FIXTURES/capacity-cancel.json" >"$EVAL_TMP/capacity.txt"
grep -q "Verdict: capacity-cancel" "$EVAL_TMP/capacity.txt" || { cat "$EVAL_TMP/capacity.txt" >&2; eval_fail "human summary did not print capacity-cancel verdict"; }
grep -q "do not change code" "$EVAL_TMP/capacity.txt" || { cat "$EVAL_TMP/capacity.txt" >&2; eval_fail "human summary lacks the re-run-only advice"; }

# 2. Code failure (stale lock pin): exit 1, verdict code-failure, names the
#    failing step and surfaces the package.lock ref-pin hint from the log.
set +e
python3 "$CLASSIFIER" --json "$FIXTURES/lock-pin-failure.json" --log "$FIXTURES/lock-pin.log" >"$EVAL_TMP/lock.txt" 2>"$EVAL_TMP/lock.err"
status=$?
set -e
if [ "$status" -ne 1 ]; then
  cat "$EVAL_TMP/lock.err" "$EVAL_TMP/lock.txt" >&2
  eval_fail "classifier exited $status for lock-pin-failure fixture (expected 1)"
fi
grep -q "Verdict: code-failure" "$EVAL_TMP/lock.txt" || { cat "$EVAL_TMP/lock.txt" >&2; eval_fail "lock-pin fixture was not classified as code-failure"; }
grep -q "Fetch Blood dependencies" "$EVAL_TMP/lock.txt" || { cat "$EVAL_TMP/lock.txt" >&2; eval_fail "code-failure summary did not name the failing step"; }
grep -q "package.lock" "$EVAL_TMP/lock.txt" && grep -q "ref pin" "$EVAL_TMP/lock.txt" || {
  cat "$EVAL_TMP/lock.txt" >&2
  eval_fail "lock-pin output did not mention the stale package.lock ref pin"
}
set +e
python3 "$CLASSIFIER" --json "$FIXTURES/lock-pin-failure.json" --log "$FIXTURES/lock-pin.log" --print-json >"$EVAL_TMP/lock.json"
status=$?
set -e
[ "$status" -eq 1 ] || eval_fail "classifier JSON mode exited $status for lock-pin-failure (expected 1)"
python3 - "$EVAL_TMP/lock.json" <<'PY' || eval_fail "code-failure machine object missing the lock-pin hint"
import json, sys
m = json.load(open(sys.argv[1]))
assert m["verdict"] == "code-failure", m["verdict"]
assert any("package.lock" in h and "ref pin" in h for h in m["hints"]), m["hints"]
assert any(j.get("failing_step", {}).get("name") == "Fetch Blood dependencies" for j in m["jobs"] if j.get("failing_step")), m["jobs"]
PY

# 3. Green run: exit 0, verdict green.
set +e
python3 "$CLASSIFIER" --json "$FIXTURES/green.json" --print-json >"$EVAL_TMP/green.json" 2>"$EVAL_TMP/green.err"
status=$?
set -e
if [ "$status" -ne 0 ]; then
  cat "$EVAL_TMP/green.err" "$EVAL_TMP/green.json" >&2
  eval_fail "classifier exited $status for green fixture (expected 0)"
fi
python3 - "$EVAL_TMP/green.json" <<'PY' || eval_fail "green fixture was not classified as green"
import json, sys
m = json.load(open(sys.argv[1]))
assert m["verdict"] == "green", m["verdict"]
assert all(j["conclusion"] in ("success", "skipped") for j in m["jobs"]), m["jobs"]
PY

eval_pass "classifier separates macOS capacity cancel (0), stale lock-pin code failure (1), and green run (0)"
