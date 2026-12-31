#!/usr/bin/env bash
# Runs the Blood toolchain pinned by package.lock.
#
# The first `refs/tags/vX.Y.Z` in package.lock is the toolchain version CI
# installs through .github/actions/blood-setup. Scripts and contributors can
# run that exact binary instead of whatever `blood` happens to be on PATH:
#
#   scripts/with-pinned-blood.sh test
#   scripts/with-pinned-blood.sh pkg fetch
#   scripts/with-pinned-blood.sh --bin     # print the pinned binary path
#
# Exit 127 with install instructions when the pinned toolchain is missing.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

PIN="$(grep -oE 'refs/tags/v[0-9]+\.[0-9]+\.[0-9]+' "$ROOT/package.lock" | head -n1 | sed 's#.*/v##')"
if [ -z "$PIN" ]; then
  echo "with-pinned-blood: package.lock has no refs/tags/vX.Y.Z pin" >&2
  exit 2
fi

blood_version() {
  local bin="$1"
  [ -x "$bin" ] || return 0
  "$bin" --version 2>/dev/null | head -n1 | sed -n 's/^blood \([0-9][0-9.]*\).*/\1/p'
}

candidates=("$HOME/.blood/toolchains/v$PIN/blood")
if command -v blood >/dev/null 2>&1; then
  candidates+=("$(command -v blood)")
fi
candidates+=("$HOME/.blood/bin/blood")

pinned=""
for candidate in "${candidates[@]}"; do
  if [ "$(blood_version "$candidate")" = "$PIN" ]; then
    pinned="$candidate"
    break
  fi
done

if [ -z "$pinned" ]; then
  echo "with-pinned-blood: Blood v$PIN (package.lock pin) is not installed" >&2
  if command -v blood >/dev/null 2>&1; then
    echo "with-pinned-blood: local blood is $(blood --version 2>/dev/null | head -n1 || echo unknown)" >&2
  fi
  echo "with-pinned-blood: install the pinned toolchain with:" >&2
  echo "  curl -fsSLO https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh && sh install.sh --version $PIN" >&2
  echo "with-pinned-blood: CI installs the same version via .github/actions/blood-setup" >&2
  exit 127
fi

if [ "${1:-}" = "--bin" ]; then
  printf '%s\n' "$pinned"
  exit 0
fi

exec "$pinned" "$@"
