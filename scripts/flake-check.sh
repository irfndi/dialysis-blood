#!/usr/bin/env bash
# Determinism gate: runs the unit suite and the e2e suite N times in a row
# and fails if any run fails. Plain `blood test` / `scripts/e2e.sh` only tell
# you a suite passed once; a timing or shared-state flake shows up here.
#
# Usage:
#   scripts/flake-check.sh [runs] [suite]
#     runs  number of consecutive runs (default 10)
#     suite all (default) | unit | e2e
#
# Examples:
#   scripts/flake-check.sh              # 10x unit + 10x e2e
#   scripts/flake-check.sh 5 unit       # 5x scripts/test-unit.sh
#   scripts/flake-check.sh 5 e2e        # 5x scripts/e2e.sh
#
# The e2e binary is built once with the pinned Blood toolchain
# (scripts/with-pinned-blood.sh) and reused for every run. Unit runs go
# through scripts/test-unit.sh, which isolates DIALYSIS_STATE_DIR and
# XDG_STATE_HOME per run.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 2

RUNS=10
SUITE=all
if [ "${1:-}" != "" ]; then RUNS="$1"; fi
if [ "${2:-}" != "" ]; then SUITE="$2"; fi
case "$RUNS" in
  ''|*[!0-9]*|0) echo "flake-check: runs must be a positive integer: $RUNS" >&2; exit 2 ;;
esac
case "$SUITE" in
  all|unit|e2e) ;;
  *) echo "flake-check: suite must be all, unit or e2e: $SUITE" >&2; exit 2 ;;
esac

TMP="$(mktemp -d "${TMPDIR:-/tmp}/dialysis-flake-check.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

failures=0
started=$(date +%s)

report() {
  local suite="$1" run="$2" code="$3" secs="$4" log="$5"
  if [ "$code" = "0" ]; then
    echo "flake-check: $suite run $run/$RUNS ok (${secs}s)"
  else
    failures=$((failures + 1))
    echo "flake-check: $suite run $run/$RUNS FAILED exit=$code (${secs}s) — log: $log" >&2
    tail -n 20 "$log" >&2
  fi
  echo "$suite run=$run exit=$code seconds=$secs" >> "$TMP/results.txt"
}

if [ "$SUITE" = "all" ] || [ "$SUITE" = "unit" ]; then
  for i in $(seq 1 "$RUNS"); do
    log="$TMP/unit-$i.log"
    t0=$(date +%s)
    bash scripts/test-unit.sh > "$log" 2>&1
    code=$?
    t1=$(date +%s)
    report unit "$i" "$code" "$((t1 - t0))" "$log"
  done
fi

if [ "$SUITE" = "all" ] || [ "$SUITE" = "e2e" ]; then
  BIN="$TMP/dialysis"
  if ! bash scripts/with-pinned-blood.sh build -o "$BIN" > "$TMP/build.log" 2>&1; then
    echo "flake-check: blood build failed" >&2
    tail -n 20 "$TMP/build.log" >&2
    exit 1
  fi
  for i in $(seq 1 "$RUNS"); do
    log="$TMP/e2e-$i.log"
    t0=$(date +%s)
    DIALYSIS_BIN="$BIN" bash scripts/e2e.sh > "$log" 2>&1
    code=$?
    t1=$(date +%s)
    report e2e "$i" "$code" "$((t1 - t0))" "$log"
  done
fi

finished=$(date +%s)
if [ "$failures" -ne 0 ]; then
  echo "flake-check: FAILED — $failures run(s) failed in $((finished - started))s" >&2
  exit 1
fi
echo "flake-check: PASS — all runs clean in $((finished - started))s"
