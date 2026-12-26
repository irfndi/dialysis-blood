#!/usr/bin/env bash
# Fast pre-push checks for agents and humans. Runs the repo hygiene checks
# that CI repeats, before a push spends a CI cycle:
#   - workflow YAML + structural rules
#   - coverage summary freshness
#   - package.lock against the installed Blood toolchain
#   - packaging alias manifests
#
# Usage: scripts/preflight.sh [--fix-lock]
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 2

fail=0
step() {
  local label="$1"; shift
  if "$@"; then
    echo "preflight: $label ok"
  else
    echo "preflight: $label FAILED" >&2
    fail=1
  fi
}

lock_args=()
[ "${1:-}" = "--fix-lock" ] && lock_args=(--fix)

step "workflows" bash scripts/check-workflows.sh
step "coverage" python3 scripts/measure-coverage.py --check
step "versions + agent doc" node scripts/sync-version.mjs --check
step "packaging aliases" bash scripts/check-packaging-aliases.sh
if command -v blood >/dev/null 2>&1 || [ -x "$HOME/.blood/bin/blood" ]; then
  step "package.lock" bash scripts/check-lock.sh "${lock_args[@]}"
else
  echo "preflight: package.lock skipped (blood not installed)"
fi

exit "$fail"
