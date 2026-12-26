#!/usr/bin/env bash
# 01 — Blood package.lock pinned to an older toolchain than CI installs.
#
# Observed: every CI job failed in "Fetch Blood dependencies" with
#   pkg: package.lock: `tui` exceeds its package.blood edge: the ref pin
#   (expected refs/tags/v0.0.23 for toolchain 0.0.23; run blood pkg update)
# every wave-1/wave-2 PR had to refresh the lock by hand.
# Fix: scripts/check-lock.sh flags a stale pin with the exact remediation and
# --fix refreshes it; scripts/preflight.sh runs it before a push.
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

work="$EVAL_TMP/lock-repo"
copy_repo "$work"

python3 - "$work/package.lock" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
assert 'refs/tags/v0.0.23' in s, "package.lock does not pin v0.0.23 on main"
open(p, "w").write(s.replace('refs/tags/v0.0.23', 'refs/tags/v0.0.22', 1))
PY

run_capture "$EVAL_TMP/fetch.log" bash -c "cd '$work' && blood pkg fetch"
if [ "$status" -eq 0 ]; then
  eval_fail "expected blood pkg fetch to reject the stale v0.0.22 pin"
fi
grep -q "exceeds its package.blood edge" "$EVAL_TMP/fetch.log" || {
  cat "$EVAL_TMP/fetch.log" >&2
  eval_fail "stale pin did not reproduce the observed edge-pin error"
}
eval_repro "blood pkg fetch fails on a stale pin: $(grep -m1 'exceeds its package.blood edge' "$EVAL_TMP/fetch.log")"

# Guard: the repo checker must flag the stale lock with a remediation hint.
run_capture "$EVAL_TMP/check.log" bash -c "cd '$work' && bash scripts/check-lock.sh"
[ "$status" -ne 0 ] || eval_fail "scripts/check-lock.sh accepted a stale package.lock"
grep -q -- "--fix" "$EVAL_TMP/check.log" || {
  cat "$EVAL_TMP/check.log" >&2
  eval_fail "scripts/check-lock.sh did not print the --fix remediation"
}

# --fix refreshes the pin to the installed toolchain.
run_capture "$EVAL_TMP/fix.log" bash -c "cd '$work' && bash scripts/check-lock.sh --fix"
[ "$status" -eq 0 ] || { cat "$EVAL_TMP/fix.log" >&2; eval_fail "check-lock.sh --fix did not repair the lock"; }
grep -q 'refs/tags/v0.0.23' "$work/package.lock" || eval_fail "--fix did not restore the v0.0.23 pin"

# The repo as checked in must pass the checker.
run_capture "$EVAL_TMP/clean.log" bash "$REPO_ROOT/scripts/check-lock.sh"
[ "$status" -eq 0 ] || { cat "$EVAL_TMP/clean.log" >&2; eval_fail "current package.lock does not match the installed toolchain"; }

eval_pass "stale lock detected, repaired by --fix, and current lock is clean"
