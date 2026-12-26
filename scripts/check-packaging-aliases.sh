#!/usr/bin/env bash
# Guards the drop-in alias contract in packaging manifests and, optionally,
# the argv[0] banner of a built binary.
#
#   scripts/check-packaging-aliases.sh            # check the three manifests
#   scripts/check-packaging-aliases.sh --bin BIN  # also verify the alias banner
#
# Manifests must install only `dialysis` (mo/mole/bleachbit are opt-in so they
# never collide with a real mole/bleachbit install). When invoked through an
# alias symlink, the binary must print "<alias> <version> (Dialysis compatibility
# front-end)", which is not equal to `dialysis --version`.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
bin=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --bin) bin="${2:-}"; shift 2 ;;
    *) echo "check-packaging-aliases: unknown argument $1" >&2; exit 2 ;;
  esac
done

formula="${FORMULA_FILE:-$ROOT/packaging/homebrew/dialysis.rb}"
pkgbuild="${PKGBUILD_FILE:-$ROOT/packaging/aur/PKGBUILD}"
scoop="${SCOOP_FILE:-$ROOT/packaging/scoop/dialysis.json}"

fail=0
if grep -qE 'install_symlink' "$formula"; then
  echo "check-packaging-aliases: Homebrew formula installs alias symlinks by default" >&2
  fail=1
fi
grep -qE 'bin\.install "dialysis"' "$formula" || { echo "check-packaging-aliases: formula does not install dialysis" >&2; fail=1; }

package_body="$(awk '/^package\(\)/{flag=1} flag{print} flag && /^}/{exit}' "$pkgbuild")"
if printf '%s' "$package_body" | grep -qE '\b(mo|mole|bleachbit)\b'; then
  echo "check-packaging-aliases: PKGBUILD creates alias symlinks in package()" >&2
  fail=1
fi
grep -qE '(install|_install)|/usr/bin/dialysis' "$pkgbuild" || { echo "check-packaging-aliases: PKGBUILD does not install /usr/bin/dialysis" >&2; fail=1; }

if python3 - "$scoop" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
bins = data.get("bin", [])
flat = []
for b in bins:
    flat.extend(b if isinstance(b, list) else [b])
bad = [b for b in flat if any(str(x).lower().endswith(("mo", "mole", "bleachbit")) for x in (b if isinstance(b, list) else [b]))]
sys.exit(1 if bad else 0)
PY
then :; else
  echo "check-packaging-aliases: Scoop manifest ships alias shims by default" >&2
  fail=1
fi

if [ -n "$bin" ]; then
  [ -x "$bin" ] || { echo "check-packaging-aliases: binary not executable: $bin" >&2; exit 2; }
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/dialysis-alias-check.XXXXXX")"
  trap 'rm -rf "$tmp"' EXIT
  ln -s "$(cd "$(dirname "$bin")" && pwd)/$(basename "$bin")" "$tmp/mole"
  dialysis_out="$("$bin" --version 2>/dev/null | head -1)"
  alias_out="$("$tmp/mole" --version 2>/dev/null | head -1)"
  case "$alias_out" in
    "mole "*" (Dialysis compatibility front-end)") ;;
    *) echo "check-packaging-aliases: 'mole --version' printed unexpected banner: $alias_out" >&2; fail=1 ;;
  esac
  if [ "$alias_out" = "$dialysis_out" ]; then
    echo "check-packaging-aliases: alias banner must differ from dialysis --version" >&2
    fail=1
  fi
  echo "check-packaging-aliases: alias banner ok ($alias_out)"
fi

if [ "$fail" -eq 0 ]; then
  echo "check-packaging-aliases: manifests ok"
fi
exit "$fail"
