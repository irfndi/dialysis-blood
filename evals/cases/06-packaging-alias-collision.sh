#!/usr/bin/env bash
# 06 — Packaging manifests made the drop-in aliases opt-in, and the alias smoke
#      test asserted the wrong banner.
#
# Observed: the Homebrew formula shipped `mo`, `mole`, `bleachbit` symlinks by
# default (#37) which blocked linking next to a real mole install; #37 then
# made the manifests install only `dialysis` and told users to symlink the
# aliases by hand, which users rejected ("why like this? fix it"). The
# packaging workflow's alias assertion also compared `mole --version` to
# `dialysis --version` while the front-end prints
#   mole <version> (Dialysis compatibility front-end)
# Fix: manifests install the aliases by default again (symlinks in Homebrew/AUR,
# shims in Scoop) and scripts/check-packaging-aliases.sh guards both contract
# points.
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

old_formula="$EVAL_TMP/old-formula.rb"
git -C "$REPO_ROOT" show 4e35d1e:packaging/homebrew/dialysis.rb >"$old_formula"
if grep -q 'install_symlink' "$old_formula"; then
  eval_fail "historic opt-in formula unexpectedly has alias symlinks"
fi
run_capture "$EVAL_TMP/old.log" env FORMULA_FILE="$old_formula" bash "$REPO_ROOT/scripts/check-packaging-aliases.sh"
if [ "$status" -eq 0 ]; then
  eval_fail "check-packaging-aliases.sh accepted the historic opt-in formula"
fi
eval_repro "historic opt-in formula (4e35d1e) ships no default alias symlinks: $(head -1 "$EVAL_TMP/old.log")"

bin="$(ensure_dialysis_bin)"
run_capture "$EVAL_TMP/current.log" bash "$REPO_ROOT/scripts/check-packaging-aliases.sh" --bin "$bin"
[ "$status" -eq 0 ] || { cat "$EVAL_TMP/current.log" >&2; eval_fail "current manifests or alias banner failed the checker"; }
grep -q "(Dialysis compatibility front-end)" "$EVAL_TMP/current.log" || { cat "$EVAL_TMP/current.log" >&2; eval_fail "alias banner assertion missing"; }

eval_pass "opt-in manifests rejected; current default-alias manifests and alias banner pass"
