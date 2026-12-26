#!/usr/bin/env bash
# 04 — Changesets workflow ran npx without installed devDependencies.
#
# Observed: the Changesets release workflow failed on every push with
#   npm error could not determine executable to run
# because `npx changeset version` ran on a checkout with no node_modules.
# Fix: changesets.yml installs deps before changesets/action, and
# scripts/check-workflows.sh enforces that ordering.
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

old="$EVAL_TMP/changesets-old.yml"
git -C "$REPO_ROOT" show 91b3f23:.github/workflows/changesets.yml >"$old"
if grep -qE 'npm (install|ci)' "$old"; then
  eval_fail "historic changesets.yml unexpectedly already installs deps"
fi
run_capture "$EVAL_TMP/old.log" bash "$REPO_ROOT/scripts/check-workflows.sh" "$old"
if [ "$status" -eq 0 ]; then
  eval_fail "check-workflows.sh accepted the historic changesets.yml without npm install"
fi
grep -q "changesets" "$EVAL_TMP/old.log" || { cat "$EVAL_TMP/old.log" >&2; eval_fail "diagnostic did not mention changesets"; }
eval_repro "historic changesets.yml (91b3f23) has no npm install before changesets/action: $(head -1 "$EVAL_TMP/old.log")"

run_capture "$EVAL_TMP/cur.log" bash "$REPO_ROOT/scripts/check-workflows.sh" "$REPO_ROOT/.github/workflows/changesets.yml"
[ "$status" -eq 0 ] || { cat "$EVAL_TMP/cur.log" >&2; eval_fail "current changesets.yml fails the install-order check"; }

eval_pass "changesets dependency install checked"
