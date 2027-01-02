#!/usr/bin/env bash
# Guards the drop-in alias contract in packaging manifests and, optionally,
# the argv[0] banner of a built binary.
#
#   scripts/check-packaging-aliases.sh            # check the three manifests
#   scripts/check-packaging-aliases.sh --bin BIN  # also verify the alias banner
#
# Every channel must install the drop-in aliases (mo, mole, bleachbit) by
# default next to `dialysis` as copies of the same binary: `FileUtils.cp "dialysis", a` + `bin.install` in the Homebrew formula, `install -Dm755` copies in the AUR
# PKGBUILD, and shims in the Scoop manifest over the mo.exe/mole.exe/
# bleachbit.exe copies shipped in the release zip. Symlink-based aliases are
# rejected. When invoked through an alias, the binary must print
# "<alias> <version> (Dialysis compatibility front-end)", which is not equal
# to `dialysis --version`.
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
grep -qE 'bin\.install .*"dialysis"' "$formula" || { echo "check-packaging-aliases: formula does not install dialysis" >&2; fail=1; }
if grep -qE 'install_symlink' "$formula"; then
  echo "check-packaging-aliases: formula must install alias copies, not symlinks" >&2
  fail=1
fi
grep -qE 'FileUtils\.cp "dialysis", a' "$formula" || { echo "check-packaging-aliases: formula does not install alias copies by default" >&2; fail=1; }
for alias in mo mole bleachbit; do
  grep -qE "\b$alias\b" "$formula" || { echo "check-packaging-aliases: formula is missing the $alias alias" >&2; fail=1; }
done
if grep -qiE 'installs only|opt into the drop-in|symlink them yourself|ln -sf' "$formula"; then
  echo "check-packaging-aliases: formula still tells the user to create aliases by hand" >&2
  fail=1
fi

package_body="$(awk '/^package\(\)/{flag=1} flag{print} flag && /^}/{exit}' "$pkgbuild")"
for alias in mo mole bleachbit; do
  printf '%s' "$package_body" | grep -qE "\b$alias\b" || {
    echo "check-packaging-aliases: PKGBUILD package() does not create the $alias alias" >&2
    fail=1
  }
done
if printf '%s' "$package_body" | grep -qE 'ln -s'; then
  echo "check-packaging-aliases: PKGBUILD package() must install alias copies, not symlinks" >&2
  fail=1
fi
printf '%s' "$package_body" | grep -qE 'install -Dm755 .*/usr/bin/\$\{alias\}' || {
  echo "check-packaging-aliases: PKGBUILD package() must install the aliases as copies of /usr/bin/dialysis" >&2
  fail=1
}
grep -qE '(install|_install)|/usr/bin/dialysis' "$pkgbuild" || { echo "check-packaging-aliases: PKGBUILD does not install /usr/bin/dialysis" >&2; fail=1; }
if grep -qiE 'only the dialysis binary is installed|opt into the drop-in|sudo ln -sf' "$pkgbuild"; then
  echo "check-packaging-aliases: PKGBUILD still tells the user to create aliases by hand" >&2
  fail=1
fi

if python3 - "$scoop" "$ROOT/scripts/package-windows-zip.sh" <<'PY'
import json, re, sys
data = json.load(open(sys.argv[1]))
bins = data.get("bin", [])
links = {}
for b in bins:
    if isinstance(b, list):
        if len(b) >= 2:
            links[str(b[1]).lower()] = str(b[0]).lower()
    else:
        links[str(b).lower()] = str(b).lower()
missing = [a for a in ("dialysis", "mo", "mole", "bleachbit") if a not in links]
wrong = [a for a in ("dialysis", "mo", "mole", "bleachbit")
         if a in links and links[a] != f"{a}.exe"]
zip_script = open(sys.argv[2]).read()
shipped = {n.strip() for n in re.search(r'aliases\s*=\s*\(([^)]*)\)', zip_script).group(1).replace('"', '').replace("'", "").split(",") if n.strip()}
unshipped = [a for a in ("dialysis", "mo", "mole", "bleachbit")
             if f"{a}.exe" not in shipped]
manual = any(t in " ".join(data.get("notes", [])).lower() for t in ("copy-item", "opt-in", "yourself", "installs only"))
sys.exit(1 if missing or wrong or unshipped or manual else 0)
PY
then :; else
  echo "check-packaging-aliases: Scoop manifest must map dialysis/mo/mole/bleachbit onto the .exe copies shipped in the release zip, with no manual steps" >&2
  fail=1
fi

if [ -n "$bin" ]; then
  [ -x "$bin" ] || { echo "check-packaging-aliases: binary not executable: $bin" >&2; exit 2; }
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/dialysis-alias-check.XXXXXX")"
  trap 'rm -rf "$tmp"' EXIT
  cp "$bin" "$tmp/mole"
  chmod 0755 "$tmp/mole"
  [ -f "$tmp/mole" ] && [ ! -L "$tmp/mole" ] || { echo "check-packaging-aliases: alias copy is not a regular file" >&2; fail=1; }
  cmp -s "$bin" "$tmp/mole" || { echo "check-packaging-aliases: alias copy differs from the binary" >&2; fail=1; }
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
