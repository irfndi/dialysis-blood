#!/usr/bin/env bash
# 14 — Required Blood toolchain neither documented nor pinned for contributors.
#
# Observed (issue #118): README said "Blood 0.0.21 or newer" while package.lock
# pinned v0.0.29 and CI installed that exact version; a fresh checkout with the
# latest Blood failed before any test ran, and nothing pointed at the pin.
# Fix: README states the pinned version (synced from package.lock by
# sync-version.mjs), scripts/with-pinned-blood.sh runs the pinned binary, and
# preflight/check-lock/test-unit resolve the pin.
set -euo pipefail
source "$REPO_ROOT/evals/lib.sh"

work="$EVAL_TMP/toolchain-repo"
copy_repo "$work"

pin="$(grep -oE 'refs/tags/v[0-9]+\.[0-9]+\.[0-9]+' "$REPO_ROOT/package.lock" | head -n1 | sed 's#.*/v##')"
[ -n "$pin" ] || eval_fail "package.lock has no refs/tags/vX.Y.Z pin"

# Helper resolves the pinned binary and reports the pinned version.
bin="$(bash "$REPO_ROOT/scripts/with-pinned-blood.sh" --bin)" || eval_fail "with-pinned-blood.sh --bin failed"
[ -x "$bin" ] || eval_fail "with-pinned-blood.sh --bin did not return an executable: $bin"
"$bin" --version | grep -q " $pin" || eval_fail "pinned binary is not Blood v$pin: $("$bin" --version)"

# README documents the pin, its source, CI's installer, and the helper.
grep -q "Requires the pinned Blood toolchain, \*\*v$pin\*\*" "$REPO_ROOT/README.md" || eval_fail "README build section does not state Blood v$pin"
grep -q "The toolchain is pinned to Blood \*\*v$pin\*\*" "$REPO_ROOT/README.md" || eval_fail "README testing section does not state Blood v$pin"
grep -q 'refs/tags/vX.Y.Z' "$REPO_ROOT/README.md" || eval_fail "README does not say the version comes from package.lock refs/tags"
grep -q '.github/actions/blood-setup' "$REPO_ROOT/README.md" || eval_fail "README does not mention CI's blood-setup action"
grep -q 'with-pinned-blood.sh' "$REPO_ROOT/README.md" || eval_fail "README does not mention the pinned-helper script"
grep -q "sh install.sh --version $pin" "$REPO_ROOT/README.md" || eval_fail "README lacks the numbered install command"

# Missing pinned toolchain fails with install instructions instead of silently
# running a different Blood release.
fake_home="$EVAL_TMP/fake-home"
mkdir -p "$fake_home/.blood/bin"
cat >"$fake_home/.blood/bin/blood" <<'EOF'
#!/bin/sh
echo "blood 0.0.28 (fake)"
EOF
chmod +x "$fake_home/.blood/bin/blood"
run_capture "$EVAL_TMP/missing.log" env HOME="$fake_home" PATH="$fake_home/.blood/bin:$PATH" \
  bash "$REPO_ROOT/scripts/with-pinned-blood.sh" test
[ "$status" -eq 127 ] || eval_fail "with-pinned-blood.sh ran a mismatched local blood (exit $status)"
grep -q -- "--version $pin" "$EVAL_TMP/missing.log" || {
  cat "$EVAL_TMP/missing.log" >&2
  eval_fail "missing-toolchain message does not print the install command"
}
eval_repro "helper refuses to run local blood 0.0.28 when package.lock pins v$pin"

# Drift between README and package.lock is caught by sync-version --check.
python3 - "$work/README.md" "$pin" <<'PY'
import sys
p, pin = sys.argv[1], sys.argv[2]
s = open(p).read()
open(p, "w").write(s.replace(f"Requires the pinned Blood toolchain, **v{pin}**", "Requires the pinned Blood toolchain, **v9.9.9**"))
PY
if (cd "$work" && node scripts/sync-version.mjs --check) >/dev/null 2>&1; then
  eval_fail "sync-version.mjs --check missed README Blood pin drift"
fi
(cd "$work" && node scripts/sync-version.mjs) >/dev/null
grep -q "Requires the pinned Blood toolchain, \*\*v$pin\*\*" "$work/README.md" || eval_fail "sync-version.mjs did not restore the README Blood pin"

eval_pass "pinned Blood version documented, helper resolves it, and README drift is guarded"
