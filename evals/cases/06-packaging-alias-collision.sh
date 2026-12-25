#!/usr/bin/env bash
# 06 — Packaging manifests collided with real mo/mole/bleachbit installs, and
#      the alias smoke test asserted the wrong banner.
#
# Observed: the Homebrew formula (and PKGBUILD) shipped `mo`, `mole`,
# `bleachbit` symlinks by default, which blocked linking next to a real mole
# install; the packaging workflow's alias assertion compared `mole --version`
# to `dialysis --version` while the front-end prints
#   mole <version> (Dialysis compatibility front-end)
# Fix (#37/#41): manifests install only `dialysis` and print opt-in symlink
# caveats; scripts/check-packaging-aliases.sh guards both contract points.
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

old_formula="$EVAL_TMP/old-formula.rb"
git -C "$REPO_ROOT" show 37854ea:packaging/homebrew/dialysis.rb >"$old_formula"
if ! grep -q 'install_symlink' "$old_formula"; then
  eval_fail "historic formula unexpectedly has no alias symlinks"
fi
run_capture "$EVAL_TMP/old.log" env FORMULA_FILE="$old_formula" bash "$REPO_ROOT/scripts/check-packaging-aliases.sh"
if [ "$status" -eq 0 ]; then
  eval_fail "check-packaging-aliases.sh accepted the historic formula with default aliases"
fi
eval_repro "historic formula (37854ea) ships default alias symlinks: $(head -1 "$EVAL_TMP/old.log")"

bin="$(ensure_dialysis_bin)"
run_capture "$EVAL_TMP/current.log" bash "$REPO_ROOT/scripts/check-packaging-aliases.sh" --bin "$bin"
[ "$status" -eq 0 ] || { cat "$EVAL_TMP/current.log" >&2; eval_fail "current manifests or alias banner failed the checker"; }
grep -q "(Dialysis compatibility front-end)" "$EVAL_TMP/current.log" || { cat "$EVAL_TMP/current.log" >&2; eval_fail "alias banner assertion missing"; }

eval_pass "default-alias manifests rejected; current manifests and alias banner pass"
