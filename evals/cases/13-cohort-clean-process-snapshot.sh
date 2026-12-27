#!/usr/bin/env bash
# 13 — cohort-dependent dogfood clean returned exit 4 (partial).
#
# Observed (issue #104, Blood 0.0.24): in a full cohort `blood test` run the
# "linux dogfood coverage additions clean new caches and keep linked projects"
# test got exit_code 4 from perform_clean because cache.headless_chrome was
# marked blocked from an ambient unknown process snapshot, while the same test
# passed standalone and with BLOOD_TEST_COHORT=0.
# Fix: scan_ctx_with_snapshot / perform_clean_with_ctx let the test pass a known
# per-test process snapshot, and the regression test covers blocked -> known.
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

python3 - "$REPO_ROOT/src/cleaner.blood" "$REPO_ROOT/src/catalog.blood" "$REPO_ROOT/tests/catalog_tests.blood" <<'PY' \
  || eval_fail "cleaner/dogfood test regressed to ambient process state"
import sys
cleaner, catalog, tests = (open(p).read() for p in sys.argv[1:4])
assert 'pub fn perform_clean_with_ctx(' in cleaner and 'app.catalog.scan_ctx(' in cleaner, \
    "cleaner must expose an injected-scan-context clean path"
assert 'pub fn scan_ctx_with_snapshot(' in catalog, \
    "catalog must build a scan context from an explicit process snapshot"
start = tests.index('test "linux dogfood coverage additions clean new caches and keep linked projects"')
end = tests.index('\ntest "', start + 10)
body = tests[start:end]
assert 'perform_clean_with_ctx' in body and 'scan_ctx_with_snapshot' in body, \
    "dogfood clean test must inject its own known process snapshot"
assert 'clean honours an injected process snapshot' in tests, \
    "regression test for injected process snapshots is missing"
PY
eval_repro "issue #104: full blood test run returned exit_code 4 (partial) for the dogfood clean test"

grep -q "BLOOD_TEST_COHORT" "$REPO_ROOT/scripts/test-unit.sh" && \
  eval_fail "test-unit.sh must not hide the failure by disabling cohorting"
eval_pass "dogfood clean test isolates its process snapshot under default cohorting"
