#!/usr/bin/env bash
# 03 — Invalid workflow YAML (column-0 heredoc inside `run: |`).
#
# Observed: `.github/workflows/release.yml` from #40 was not valid YAML, so
# every push failed with a zero-job Release workflow and workflow_dispatch
# returned 422; v0.0.2 had no release assets until #45 fixed the heredoc.
# Fix: scripts/check-workflows.sh parses every workflow (CI + preflight).
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

broken="$EVAL_TMP/release-broken.yml"
git -C "$REPO_ROOT" show 37854ea:.github/workflows/release.yml >"$broken"

run_capture "$EVAL_TMP/broken.log" bash "$REPO_ROOT/scripts/check-workflows.sh" "$broken"
if [ "$status" -eq 0 ]; then
  eval_fail "check-workflows.sh accepted the historical broken release.yml"
fi
grep -q "not valid YAML" "$EVAL_TMP/broken.log" || { cat "$EVAL_TMP/broken.log" >&2; eval_fail "broken workflow failed without the YAML diagnostic"; }
eval_repro "historical release.yml (37854ea) fails YAML parse: $(head -1 "$EVAL_TMP/broken.log")"

run_capture "$EVAL_TMP/current.log" bash "$REPO_ROOT/scripts/check-workflows.sh"
[ "$status" -eq 0 ] || { cat "$EVAL_TMP/current.log" >&2; eval_fail "current workflows fail check-workflows.sh"; }

eval_pass "workflow YAML check rejects the broken historic file and passes current workflows"
