#!/usr/bin/env bash
# 15 — Timing flakes in the unit suite and the concurrent-clean e2e block.
#
# Observed on this device (2027-01-02, under crew load):
#   app.compat_tests.alias name fuzz never misroutes unknown names:
#     timeout cases=1 seed=0: case timed out after 30000 ms
#   scripts/e2e.sh: e2e FAIL: concurrent clean 1 exit 3 (want 0)  (1 of 8 runs)
# Causes: the alias fuzz rebuilt the full alias+catalog tables 500 times and
# resolved native ids by building every category root, and the scan phase
# classified a path that vanished between listing and validation (a racing
# clean) as a safety refusal.
# Fix: bounded exhaustive alias fuzz, cheap native-id lookup, lost-race
# classification during scan, and scripts/flake-check.sh as the repeat gate.
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

[ -x "$REPO_ROOT/scripts/flake-check.sh" ] || eval_fail "scripts/flake-check.sh is missing or not executable"
bash -n "$REPO_ROOT/scripts/flake-check.sh" || eval_fail "scripts/flake-check.sh has a syntax error"

python3 - "$REPO_ROOT" <<'PY' || eval_fail "determinism fixes are missing"
import sys
root = sys.argv[1]
compat = open(f"{root}/tests/compat_tests.blood").read()
start = compat.index('test "alias name fuzz never misroutes unknown names"')
end = compat.index('\n}\n', start)
body = compat[start:end]
assert "while n < 500u64" not in body, "alias fuzz must not loop 500 times rebuilding tables"
assert "bases.len() * suffixes.len()" in body, "alias fuzz must enumerate the base x suffix combinations once"

bb = open(f"{root}/src/bleachbit_compat.blood").read()
start = bb.index("pub fn resolve_scoped")
end = bb.index('Resolved { category: "".clone(), markers: [] }', start)
resolve = bb[start:end]
assert "app.catalog.categories()" not in resolve, "resolve_scoped must not build the category root tables"
assert "app.catalog.native_ids()" in resolve, "resolve_scoped must use the cheap native id list"

cat = open(f"{root}/src/catalog.blood").read()
assert "app.safety.vanished_denial(" in cat, "scan/remove must classify a vanished path as a lost race"
src_safety = open(f"{root}/src/safety.blood").read()
assert "pub fn vanished_denial(" in src_safety, "safety must expose the lost-race classifier"
PY
eval_repro "alias fuzz timed out at 30s under load; concurrent e2e clean exited 3 on a vanished candidate"

run_capture "$EVAL_TMP/alias.log" bash "$REPO_ROOT/scripts/test-unit.sh" -k 'alias name fuzz' \
  || { cat "$EVAL_TMP/alias.log" >&2; eval_fail "alias name fuzz did not pass"; }
grep -q "passed=1 failed=0" "$EVAL_TMP/alias.log" || { cat "$EVAL_TMP/alias.log" >&2; eval_fail "alias fuzz did not run and pass"; }
eval_pass "alias fuzz is bounded, lost races are benign, and scripts/flake-check.sh exists"
