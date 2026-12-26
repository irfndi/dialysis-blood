#!/usr/bin/env bash
# 10 — macOS-vs-Linux fixture assumption in the schedule test.
#
# Observed (macOS CI only): "schedule run is dry-run by default ..." failed with
# planned_bytes 0 != 8 because the fixture nested both 8-byte files in one
# Library/Caches/<dir>, while on macOS cache.user candidates are immediate
# children of ~/Library/Caches (one 16-byte candidate, skipped by the 8-byte
# budget). Linux CI could not see it because the fixture branched on host().
# Fix (#38): the macOS branch creates two sibling app-cache dirs. This case
# keeps the cross-platform fixture shape honest and flags a regression to the
# single-directory layout; the macOS CI job remains the runtime check.
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

old="$EVAL_TMP/old-schedule-test.blood"
git -C "$REPO_ROOT" show 6268655~1:tests/schedule_tests.blood >"$old"
# Failure point: both fixture files lived in one macOS candidate directory.
python3 - "$old" <<'PY' || eval_fail "historic fixture shape not found"
import sys
s = open(sys.argv[1]).read()
assert 'Library/Caches/dialysis-sched-test' in s, "expected the single candidate dir"
assert 'com.example.sched-a' not in s
PY
eval_repro "historic schedule_tests.blood (6268655~1) nested both files in one Library/Caches dir, so macOS saw one 16-byte candidate"

python3 - "$REPO_ROOT/tests/schedule_tests.blood" <<'PY' || eval_fail "schedule_tests.blood macOS fixture regressed to a single candidate dir"
import sys
s = open(sys.argv[1]).read()
assert 'Library/Caches/dialysis-sched-test' not in s, "single candidate dir is back"
assert 'com.example.sched-a' in s and 'com.example.sched-b' in s, "macOS fixture needs two sibling candidate dirs"
PY

if git -C "$REPO_ROOT" show 6268655~1:scripts/e2e-macos.sh 2>/dev/null | grep -q 'TMPDIR'; then :; fi
grep -q 'e2e-macos.sh' "$REPO_ROOT/.github/workflows/ci.yml" || eval_fail "CI no longer runs scripts/e2e-macos.sh on the macos job"

eval_pass "macOS cache.user fixture uses two sibling candidate dirs and macOS e2e stays wired in CI"
