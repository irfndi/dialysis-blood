#!/usr/bin/env bash
# Fast pre-push checks for agents and humans. Runs the repo hygiene checks
# that CI repeats, before a push spends a CI cycle:
#   - workflow YAML + structural rules
#   - coverage summary freshness
#   - the pinned Blood toolchain from package.lock
#   - package.lock against that pinned toolchain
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
    return 1
  fi
}

blood_version_of() {
  local bin="$1"
  [ -x "$bin" ] || return 0
  "$bin" --version 2>/dev/null | head -n1 | sed -n 's/^blood \([0-9][0-9.]*\).*/\1/p'
}

check_toolchain() {
  local pin pinned local_bin local_ver
  pin="$(grep -oE 'refs/tags/v[0-9]+\.[0-9]+\.[0-9]+' package.lock | head -n1 | sed 's#.*/v##')"
  if [ -z "$pin" ]; then
    echo "preflight: package.lock has no refs/tags/vX.Y.Z pin" >&2
    return 1
  fi
  if ! pinned="$(bash scripts/with-pinned-blood.sh --bin 2>/dev/null)"; then
    echo "preflight: Blood v$pin (package.lock pin) is not installed" >&2
    echo "preflight: CI installs v$pin via .github/actions/blood-setup" >&2
    echo "preflight: install it with: sh install.sh --version $pin  (https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh)" >&2
    return 1
  fi
  local_bin=""
  if command -v blood >/dev/null 2>&1; then
    local_bin="$(command -v blood)"
  elif [ -x "$HOME/.blood/bin/blood" ]; then
    local_bin="$HOME/.blood/bin/blood"
  fi
  local_ver="$(blood_version_of "$local_bin")"
  if [ -n "$local_ver" ] && [ "$local_ver" != "$pin" ]; then
    echo "preflight: local blood on PATH is v$local_ver but package.lock pins v$pin; using $pinned" >&2
  fi
  PINNED_BLOOD="$pinned"
  return 0
}

lock_args=()
[ "${1:-}" = "--fix-lock" ] && lock_args=(--fix)

step "workflows" bash scripts/check-workflows.sh
step "coverage" python3 scripts/measure-coverage.py --check
step "versions + agent doc" node scripts/sync-version.mjs --check
step "packaging aliases" bash scripts/check-packaging-aliases.sh
if step "toolchain pin" check_toolchain; then
  export BLOOD_BIN="$PINNED_BLOOD"
  step "package.lock" bash scripts/check-lock.sh "${lock_args[@]}"
  unset BLOOD_BIN
fi

exit "$fail"
