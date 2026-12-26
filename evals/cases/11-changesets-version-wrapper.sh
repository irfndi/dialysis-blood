#!/usr/bin/env bash
# 11 — Changesets workflow chained two commands in `version:`.
#
# Observed: run 51890383001 failed with
#   error Too many arguments passed to changesets - we only accept the command name as an argument
# because changesets/action splits the `version:` string into argv.
# Fix: scripts/version-packages.sh wraps the two steps behind one script name
# and scripts/check-workflows.sh rejects chained changesets/action inputs.
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

old="$EVAL_TMP/changesets-old.yml"
git -C "$REPO_ROOT" show bb29e9e04:.github/workflows/changesets.yml >"$old"
if ! grep -qE '^[[:space:]]*version:.*&&' "$old"; then
  eval_fail "historic changesets.yml unexpectedly does not chain commands"
fi
run_capture "$EVAL_TMP/old.log" bash "$REPO_ROOT/scripts/check-workflows.sh" "$old"
if [ "$status" -eq 0 ]; then
  eval_fail "check-workflows.sh accepted the historic chained changesets/action input"
fi
grep -q "one command" "$EVAL_TMP/old.log" || { cat "$EVAL_TMP/old.log" >&2; eval_fail "diagnostic did not mention shell chaining"; }
eval_repro "historic changesets.yml (bb29e9e04) chains commands in version: $(head -1 "$EVAL_TMP/old.log")"

run_capture "$EVAL_TMP/cur.log" bash "$REPO_ROOT/scripts/check-workflows.sh" "$REPO_ROOT/.github/workflows/changesets.yml"
[ "$status" -eq 0 ] || { cat "$EVAL_TMP/cur.log" >&2; eval_fail "current changesets.yml fails the wrapper check"; }
[ -x "$REPO_ROOT/scripts/version-packages.sh" ] || eval_fail "scripts/version-packages.sh missing or not executable"

eval_pass "changesets version/publish inputs are single commands"
