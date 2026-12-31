#!/usr/bin/env bash
# Runs `blood test` with the pinned toolchain and an isolated state directory.
#
# The schedule tests use the same state path resolution as the CLI, so a
# developer's XDG_STATE_HOME (e.g. /home/<user>/.local/state on this device)
# leaks the real schedule-logs.jsonl into the test and makes
# "schedule run is dry-run ..." fail with `N != 3`. CI starts clean, locally we
# isolate instead. The Blood binary comes from scripts/with-pinned-blood.sh so
# tests run with the version package.lock pins (and CI installs). Extra
# arguments are passed through to `blood test`.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

iso="$(mktemp -d "${TMPDIR:-/tmp}/dialysis-test-state.XXXXXX")"
trap 'rm -rf "$iso"' EXIT
export DIALYSIS_STATE_DIR="$iso/state"
export XDG_STATE_HOME="$iso/xdg"
mkdir -p "$DIALYSIS_STATE_DIR" "$XDG_STATE_HOME"

"$ROOT/scripts/with-pinned-blood.sh" test "$@"
