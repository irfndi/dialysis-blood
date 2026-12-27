#!/usr/bin/env bash
# 12 — macOS-only schedule install-failure test used a hardcoded systemd path.
#
# Observed (run 52030083694, macOS job only): "schedule edit and enable surface
# install failures" failed on macOS because the test wrote its blocker file at
# ~/.config/systemd/user while the macOS installer writes LaunchAgents plists,
# so the install succeeded and the asserts failed. Linux passed.
# Fix: the test blocks the platform installer directory via
# app.schedule.unit_dir / launchd_dir instead of a hardcoded systemd path. This
# case flags a regression to the hardcoded path; the macOS CI job remains the
# runtime check.
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

python3 - "$REPO_ROOT/tests/schedule_tests.blood" <<'PY' || eval_fail "schedule_tests.blood blocks a hardcoded systemd path again"
import sys
s = open(sys.argv[1]).read()
start = s.index('test "schedule edit and enable surface install failures"')
end = s.index('\ntest "', start + 10)
body = s[start:end]
assert '.config/systemd' not in body, "install-failure test hardcodes the systemd unit dir"
assert 'app.schedule.unit_dir' in body and 'app.schedule.launchd_dir' in body, \
    "install-failure test must block the platform installer dir via app.schedule helpers"
PY
eval_repro "historic schedule_tests.blood wrote the install blocker at ~/.config/systemd/user, which macOS launchd install ignores"

grep -q "macos" "$REPO_ROOT/.github/workflows/ci.yml" || eval_fail "macOS CI job is gone"

eval_pass "install-failure test blocks the platform installer directory"
