#!/usr/bin/env bash
# Eval 08: generated-file merge conflicts (docs/coverage.md + package.lock).
#
# Two branches each add a distinct coverage row and touch package.lock, then
# merge into each other. `scripts/resolve-merge.sh` must union the coverage
# rows, regenerate the summary table, normalize package.lock, and leave no
# unmerged paths.
set -euo pipefail

: "${REPO_ROOT:?REPO_ROOT must be set}"
: "${EVAL_TMP:?EVAL_TMP must be set}"

source "$REPO_ROOT/evals/lib.sh"

R="$EVAL_TMP/r"
rm -rf "$R"
copy_repo "$R"
cd "$R"

eval_repro "every PR in the wave edited docs/coverage.md and package.lock, so sequential merges always conflicted on both generated files"

git init -q
git config user.name "Dialysis Eval"
git config user.email "eval@dialysis.invalid"
git symbolic-ref HEAD refs/heads/a
git add -A
git commit -qm "base"

add_coverage_row() {
  local row="$1"
  python3 - "$row" <<'PY'
import pathlib
import sys

row = sys.argv[1]
path = pathlib.Path("docs/coverage.md")
lines = path.read_text().splitlines()
start = next(i for i, line in enumerate(lines) if line.startswith("## BleachBit"))
end = next(i for i in range(start + 1, len(lines)) if lines[i].startswith("## "))
last = max(i for i in range(start, end) if lines[i].startswith("|"))
lines.insert(last + 1, row)
path.write_text("\n".join(lines) + "\n")
PY
}

add_coverage_row "| Eval conflict row A | Covered | cache.eval_a | branch A |"
sed -i 's|      ref: "refs/tags/v0.0.23"|      ref:  "refs/tags/v0.0.23"|' package.lock
git add docs/coverage.md package.lock
git commit -qm "branch A row"

git checkout -qb b HEAD~1
add_coverage_row "| Eval conflict row B | Covered | cache.eval_b | branch B |"
sed -i 's|      ref: "refs/tags/v0.0.23"|      ref:   "refs/tags/v0.0.23"|' package.lock
git add docs/coverage.md package.lock
git commit -qm "branch B row"

git checkout -q a
run_capture "$EVAL_TMP/merge.log" git merge --no-edit b
if [ "$status" -eq 0 ]; then
  eval_fail "expected the merge to conflict on docs/coverage.md and package.lock"
fi

conflicts="$(git ls-files -u | cut -f2 | sort -u)"
printf '%s\n' "$conflicts" | grep -qx "docs/coverage.md" \
  || eval_fail "docs/coverage.md did not conflict (conflicts: $conflicts)"
printf '%s\n' "$conflicts" | grep -qx "package.lock" \
  || eval_fail "package.lock did not conflict (conflicts: $conflicts)"
eval_pass "merge conflicted on docs/coverage.md and package.lock"

run_capture "$EVAL_TMP/resolve.log" bash scripts/resolve-merge.sh
if [ "$status" -ne 0 ]; then
  printf '%s\n' "$(cat "$EVAL_TMP/resolve.log")" >&2
  eval_fail "scripts/resolve-merge.sh exited $status"
fi

if [ -n "$(git ls-files -u)" ]; then
  git ls-files -u >&2
  eval_fail "unmerged paths remain after resolve-merge.sh"
fi
eval_pass "no unmerged paths remain"

grep -qF "Eval conflict row A" docs/coverage.md \
  || eval_fail "branch A's coverage row is missing after merge"
grep -qF "Eval conflict row B" docs/coverage.md \
  || eval_fail "branch B's coverage row is missing after merge"
if grep -qE '^(<<<<<<<|=======|>>>>>>>)' docs/coverage.md; then
  eval_fail "conflict markers remain in docs/coverage.md"
fi
eval_pass "both coverage rows are present"

run_capture "$EVAL_TMP/check.log" python3 scripts/measure-coverage.py --check
if [ "$status" -ne 0 ]; then
  printf '%s\n' "$(cat "$EVAL_TMP/check.log")" >&2
  eval_fail "measure-coverage.py --check failed after merge"
fi
eval_pass "measure-coverage.py --check passes"

grep -qF 'refs/tags/v0.0.23' package.lock \
  || eval_fail "package.lock lost the refs/tags/v0.0.23 pin after normalization"
if grep -qE '^(<<<<<<<|=======|>>>>>>>)' package.lock; then
  eval_fail "conflict markers remain in package.lock"
fi
eval_pass "package.lock keeps the refs/tags/v0.0.23 pin"

echo "eval 08 passed"
exit 0
