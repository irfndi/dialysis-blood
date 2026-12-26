#!/usr/bin/env bash
# 05 — Version literals drifted from package.json.
#
# Observed: `--version` printed 0.0.1 while package.json said 0.0.2 because the
# version lived in package.blood, src/main.blood, src/commands.blood,
# src/cleaner.blood, the README badge and the banner; the old sync-version.mjs
# only rewrote package.blood, and e2e-windows.sh hardcoded the expected string.
# Fix: scripts/sync-version.mjs owns every literal and fails loudly on a
# missing pattern; the evals keep it that way.
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

work="$EVAL_TMP/version-repo"
copy_repo "$work"

# Reproduce the old drift: the historical script only touched package.blood.
old="$EVAL_TMP/old-sync-version.mjs"
git -C "$REPO_ROOT" show 91b3f23:scripts/sync-version.mjs >"$old"
python3 - "$work/package.json" <<'PY'
import json, sys
p = sys.argv[1]
d = json.load(open(p))
d["version"] = "9.9.9"
json.dump(d, open(p, "w"), indent=2)
PY
(cd "$work" && node "$old")
if grep -q '9.9.9' "$work/src/main.blood"; then
  eval_fail "historic sync-version unexpectedly updated src/main.blood"
fi
eval_repro "old sync-version.mjs left src/main.blood at $(grep -m1 -oE 'VERSION: str = "[^"]*"' "$work/src/main.blood") while package.json is 9.9.9"

# Guard: --check catches the drift before any rewrite.
if (cd "$work" && node scripts/sync-version.mjs --check) >/dev/null 2>&1; then
  eval_fail "sync-version.mjs --check passed on a drifted tree"
fi

# Guard: current script updates every owned literal and is idempotent.
before_main="$(cat "$work/src/main.blood")"
(cd "$work" && node scripts/sync-version.mjs)
grep -q '9.9.9' "$work/package.blood" || eval_fail "package.blood not synced"
grep -q 'VERSION: str = "9.9.9"' "$work/src/main.blood" || eval_fail "src/main.blood VERSION not synced"
! grep -q 'version: "0\.0\.' "$work/src/main.blood" || eval_fail "src/main.blood still carries a second version literal"
grep -q '9\.9\.9' "$work/README.md" || eval_fail "README badge not synced"
grep -q 'Current version is \*\*9\.9\.9\*\*' "$work/README.md" || eval_fail "README current-version prose not synced"
grep -q 'mole 9\.9\.9 (Dialysis' "$work/README.md" || eval_fail "README alias prose not synced"
grep -q 'v9\.9\.9' "$work/assets/banner.svg" || eval_fail "banner version not synced"
if [ "$before_main" = "$(cat "$work/src/main.blood")" ]; then
  eval_fail "src/main.blood was not rewritten"
fi
hash1="$(sha256sum "$work/src/main.blood" "$work/README.md" "$work/package.blood" | sha256sum)"
(cd "$work" && node scripts/sync-version.mjs)
hash2="$(sha256sum "$work/src/main.blood" "$work/README.md" "$work/package.blood" | sha256sum)"
[ "$hash1" = "$hash2" ] || eval_fail "sync-version.mjs is not idempotent"
(cd "$work" && node scripts/sync-version.mjs --check) || eval_fail "sync-version.mjs --check fails after sync"

# Guard: agent-doc drift is caught.
printf '\nDrifted line.\n' >> "$work/docs/agent-usage.md"
if (cd "$work" && node scripts/sync-version.mjs --check) >/dev/null 2>&1; then
  eval_fail "sync-version.mjs --check missed docs/agent-usage.md drift from AGENT_DOC"
fi

eval_pass "version and agent-doc drift reproduced, sync-version.mjs rewrites and checks every source"
