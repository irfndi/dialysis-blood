#!/usr/bin/env bash
# Failure-history eval runner for dialysis-blood.
#
#   ./evals/run.sh              run every case
#   ./evals/run.sh 01 05        run cases whose file name contains a substring
#   EVAL_REBUILD=1 ./evals/run.sh   rebuild the cached binary first
#
# Each case is evals/cases/<id>-<slug>.sh and exits 0 on pass. Logs land in
# evals/.results/<id>.log and a summary in evals/.results/summary.txt.
set -uo pipefail

EVALS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$EVALS_DIR/.." && pwd)"
RESULTS="$EVALS_DIR/.results"
mkdir -p "$RESULTS"
export REPO_ROOT
export EVAL_BIN_CACHE="${EVAL_BIN_CACHE:-$EVALS_DIR/.cache/dialysis}"

filters=("$@")
selected=()
for f in "$EVALS_DIR"/cases/*.sh; do
  [ -f "$f" ] || continue
  name="$(basename "$f" .sh)"
  if [ "${#filters[@]}" -eq 0 ]; then
    selected+=("$f")
    continue
  fi
  for pat in "${filters[@]}"; do
    case "$name" in *"$pat"*) selected+=("$f"); break ;; esac
  done
done

if [ "${#selected[@]}" -eq 0 ]; then
  echo "no eval cases matched" >&2
  exit 2
fi

passed=0
failed=0
summary="$RESULTS/summary.txt"
: >"$summary"

for case_file in "${selected[@]}"; do
  name="$(basename "$case_file" .sh)"
  log="$RESULTS/$name.log"
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/dialysis-eval-$name.XXXXXX")"
  start=$(date +%s)
  ( cd "$REPO_ROOT" && EVAL_TMP="$tmp" timeout "${EVAL_TIMEOUT:-900}" bash "$case_file" ) >"$log" 2>&1
  status=$?
  rm -rf "$tmp"
  elapsed=$(( $(date +%s) - start ))
  if [ "$status" -eq 0 ]; then
    passed=$((passed + 1))
    verdict="pass"
  else
    failed=$((failed + 1))
    verdict="fail"
  fi
  printf '%-4s %-40s %3ss\n' "$verdict" "$name" "$elapsed"
  {
    printf '%s  %s (%ss)\n' "$verdict" "$name" "$elapsed"
    sed 's/^/    /' "$log"
    printf '\n'
  } >>"$summary"
done

echo
echo "score: $passed/$((passed + failed)) passed (logs in evals/.results/)"
[ "$failed" -eq 0 ]
