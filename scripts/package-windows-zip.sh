#!/usr/bin/env bash
# Builds the manual-install Windows release zip: dialysis.exe plus alias copies
# (mo.exe, mole.exe, bleachbit.exe) so argv[0] dispatch works from an unzipped
# folder. Package managers keep installing only dialysis and create their own
# shims/symlinks.
#   scripts/package-windows-zip.sh dialysis.exe dialysis-windows-x64.zip
set -euo pipefail

BIN="${1:-}"
ASSET="${2:-}"
if [ -z "$BIN" ] || [ -z "$ASSET" ]; then
  echo "usage: scripts/package-windows-zip.sh BINARY ASSET.zip" >&2
  exit 2
fi
[ -f "$BIN" ] || { echo "package-windows-zip: binary not found: $BIN" >&2; exit 1; }

python3 - "$BIN" "$ASSET" <<'PY'
import sys, zipfile

binary, asset = sys.argv[1], sys.argv[2]
with open(binary, "rb") as f:
    data = f.read()
aliases = ("dialysis.exe", "mo.exe", "mole.exe", "bleachbit.exe")
with zipfile.ZipFile(asset, "w", zipfile.ZIP_DEFLATED) as z:
    for name in aliases:
        z.writestr(name, data)
print(f"packaged {asset}: {', '.join(aliases)}")
PY
