#!/usr/bin/env bash
# 09 — analyze totals truncated with the top-N list (issue #21).
#
# Observed: `analyze` reported the sum of the top-N entries as the directory
# total, and the text output gave no hint that rows were hidden ("analyze total
# = top-N sum; slow json; no --no-color").
# Fix (#39): AnalyzeReport carries total_entries, total_bytes always covers the
# whole tree, and text/treemap headlines print `top N of M`.
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

# Reproduce the pre-fix code shape: no "top N of M" label in the historical file.
if git -C "$REPO_ROOT" show 6268655:src/commands.blood | grep -q 'top .* of '; then
  eval_fail "historic commands.blood unexpectedly already prints the top-N label"
fi
eval_repro "historic commands.blood (6268655) had no 'top N of M' label and summed only the emitted entries"

bin="$(ensure_dialysis_bin)"
home="$EVAL_TMP/home"
mkdir -p "$home"
for i in 1 2 3 4 5; do
  head -c $((i * 10)) /dev/zero >"$home/f$i.bin"
done
# Six entries total (the five files plus the tree itself is 5 files); top 2.
export HOME="$home" DIALYSIS_STATE_DIR="$EVAL_TMP/state"
run_capture "$EVAL_TMP/json.log" "$bin" analyze --json --top 2 "$home"
[ "$status" -eq 0 ] || { cat "$EVAL_TMP/json.log" >&2; eval_fail "analyze --json failed"; }
python3 - "$EVAL_TMP/json.log" <<'PY' || exit 1
import json, sys
r = json.load(open(sys.argv[1]))
assert r["total_entries"] == 5, r.get("total_entries")
assert len(r["entries"]) == 2, len(r["entries"])
assert r["total_bytes"] == 150, r.get("total_bytes")
PY
run_capture "$EVAL_TMP/text.log" "$bin" analyze --top 2 "$home"
grep -q "top 2 of 5" "$EVAL_TMP/text.log" || { cat "$EVAL_TMP/text.log" >&2; eval_fail "text headline lacks 'top 2 of 5'"; }
run_capture "$EVAL_TMP/treemap.log" "$bin" analyze --treemap --top 2 "$home"
grep -q "top 2 of 5" "$EVAL_TMP/treemap.log" || { cat "$EVAL_TMP/treemap.log" >&2; eval_fail "treemap headline lacks 'top 2 of 5'"; }

eval_pass "analyze totals cover the whole tree and truncated output is labelled"
