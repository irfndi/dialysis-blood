#!/usr/bin/env bash
# Verifies package.lock against the Blood toolchain.
#
# A lockfile pinned to an older Blood release makes CI's `blood pkg fetch`
# fail with "exceeds its package.blood edge ... run blood pkg update".
# Use BLOOD_BIN to point at the pinned binary (scripts/preflight.sh passes it
# from scripts/with-pinned-blood.sh); otherwise `blood` on PATH is used, which
# is what CI has after .github/actions/blood-setup.
#   scripts/check-lock.sh         # exit 1 with the remediation message
#   scripts/check-lock.sh --fix   # refresh the lock pins with `blood pkg update`
set -uo pipefail

fix=0
[ "${1:-}" = "--fix" ] && fix=1

if [ -n "${BLOOD_BIN:-}" ] && [ -x "$BLOOD_BIN" ]; then
  BLOOD="$BLOOD_BIN"
else
  export PATH="$HOME/.blood/bin:$PATH"
  if ! command -v blood >/dev/null 2>&1; then
    echo "check-lock: blood not found in PATH (set BLOOD_BIN or run scripts/with-pinned-blood.sh)" >&2
    exit 2
  fi
  BLOOD="$(command -v blood)"
fi

out="$("$BLOOD" pkg fetch 2>&1)"
status=$?
if [ "$status" -eq 0 ]; then
  echo "check-lock: package.lock matches the installed toolchain ($("$BLOOD" --version 2>/dev/null | head -1))"
  exit 0
fi

echo "$out" >&2
if printf '%s' "$out" | grep -q "run blood pkg update"; then
  if [ "$fix" -eq 1 ]; then
    "$BLOOD" pkg update || exit $?
    "$BLOOD" pkg fetch || exit $?
    echo "check-lock: refreshed package.lock with blood pkg update"
    exit 0
  fi
  echo "check-lock: stale package.lock pin for the installed toolchain ($("$BLOOD" --version | head -1))." >&2
  echo "check-lock: run 'scripts/check-lock.sh --fix' and commit package.lock with the PR." >&2
  exit 1
fi
exit "$status"
