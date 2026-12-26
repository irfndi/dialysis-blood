#!/usr/bin/env bash
# Runs `blood test` with an isolated state directory.
#
# The schedule tests use the same state path resolution as the CLI, so a
# developer's XDG_STATE_HOME (e.g. /home/<user>/.local/state on this device)
# leaks the real schedule-logs.jsonl into the test and makes
# "schedule run is dry-run ..." fail with `N != 3`. CI starts clean, locally we
# isolate instead. Extra arguments are passed through to `blood test`.
set -euo pipefail
export PATH="$HOME/.blood/bin:$PATH"

iso="$(mktemp -d "${TMPDIR:-/tmp}/dialysis-test-state.XXXXXX")"
trap 'rm -rf "$iso"' EXIT
export DIALYSIS_STATE_DIR="$iso/state"
export XDG_STATE_HOME="$iso/xdg"
mkdir -p "$DIALYSIS_STATE_DIR" "$XDG_STATE_HOME"

blood test "$@"
