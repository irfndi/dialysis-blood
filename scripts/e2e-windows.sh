#!/usr/bin/env bash
# Windows end-to-end smoke test under Wine: runs the cross-built dialysis.exe
# against throwaway files inside the Wine profile so no real data is touched.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/dialysis-win-e2e.XXXXXX")"
BIN="${DIALYSIS_BIN:-$TMP/dialysis.exe}"

fail() { echo "e2e-windows FAIL: $*" >&2; exit 1; }

if [ -z "${DIALYSIS_BIN:-}" ]; then
  if command -v blood >/dev/null 2>&1; then
    (cd "$ROOT" && blood build --target windows-x64 -o "$BIN" >/dev/null)
  else
    echo "e2e-windows: blood not found and DIALYSIS_BIN not set" >&2
    exit 1
  fi
fi
[ -f "$BIN" ] || { echo "e2e-windows: binary not found: $BIN" >&2; exit 1; }
command -v wine >/dev/null 2>&1 || { echo "e2e-windows: wine not installed" >&2; exit 1; }

export WINEPREFIX="$TMP/wine"
export WINEARCH=win64
export WINEDEBUG=-all
export WINEDLLOVERRIDES="mscoree,mshtml="
trap 'wineserver -w >/dev/null 2>&1 || true; rm -rf "$TMP"' EXIT
wineboot -u >/dev/null 2>&1 || true
wineserver -w >/dev/null 2>&1 || true

win_env() {
  wine cmd /c "echo %$1%" </dev/null 2>/dev/null | tr -d '\r' | grep -v '^$' | tail -n 1
}
win_unix() {
  winepath -u "$1" 2>/dev/null | head -n 1
}

WINPROFILE="$(win_env USERPROFILE)"
WINLOCAL="$(win_env LOCALAPPDATA)"
WINAPPDATA="$(win_env APPDATA)"
WINTEMP="$(win_env TEMP)"
[ -n "$WINPROFILE" ] && [ -n "$WINLOCAL" ] && [ -n "$WINAPPDATA" ] && [ -n "$WINTEMP" ] || fail "cannot query Wine profile paths"
HOME_DIR="$(readlink -f "$(win_unix "$WINPROFILE")")"
LOCAL_DIR="$(readlink -f "$(win_unix "$WINLOCAL")")"
APPDATA_DIR="$(readlink -f "$(win_unix "$WINAPPDATA")")"
TEMP_DIR="$(readlink -f "$(win_unix "$WINTEMP")")"
FIX="$WINEPREFIX/drive_c/fixture"
STATE_DIR="$FIX/state"
mkdir -p "$FIX"

python3 - "$HOME_DIR" "$LOCAL_DIR" "$APPDATA_DIR" "$TEMP_DIR" <<'PY'
import os, sys, time
home, local, appdata, temp = sys.argv[1:5]
def write(path, size):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(b"x" * size)
old = time.time() - 10 * 24 * 3600
old_media = time.time() - 100 * 24 * 3600
p = os.path.join(temp, "old.tmp")
write(p, 4096)
os.utime(p, (old, old))
write(os.path.join(temp, "fresh.tmp"), 128)
write(os.path.join(local, "Microsoft/Windows/INetCache/entry.dat"), 2048)
write(os.path.join(local, "pip/cache/wheel.bin"), 2048)
write(os.path.join(local, "npm-cache/blob.bin"), 512)
write(os.path.join(home, ".cargo/registry/cache/crate.bin"), 256)
write(os.path.join(home, "scoop/cache/app#1#url"), 1024)
write(os.path.join(local, "Google/Chrome/User Data/Default/Cache/cache.bin"), 4096)
write(os.path.join(appdata, "Code/Cache/code.bin"), 2048)
write(os.path.join(local, "other/keep.bin"), 333)
# WIN-04 game media (90-day age guard) and WIN-11 report-only privacy paths
old_game = os.path.join(home, "Videos/Captures/old-game.mp4")
write(old_game, 3072)
os.utime(old_game, (old_media, old_media))
write(os.path.join(home, "Videos/Captures/recent-game.mp4"), 2048)
write(os.path.join(appdata, "Microsoft/Windows/Recent/recent-doc.lnk"), 777)
# WIN-09 leftover scan/backup/undo fixture
write(os.path.join(local, "ExampleApp/cache.bin"), 1500)
write(os.path.join(local, "ExampleApp/nested/profile.dat"), 222)
PY

run_win() {
  env \
    DIALYSIS_TEST_ROOT="$WINPROFILE" \
    DIALYSIS_STATE_DIR='C:\fixture\state' \
    NO_COLOR=1 \
    wine "$BIN" "$@" </dev/null
}

EXPECTED_VERSION="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$ROOT/package.json")"
run_win --version > "$TMP/version.out" 2> "$TMP/version.err"
grep -q "$EXPECTED_VERSION" "$TMP/version.out" || fail "version output (want $EXPECTED_VERSION): $(cat "$TMP/version.out")"

run_win config --json > "$TMP/config.json"
python3 - "$TMP/config.json" <<'PY'
import json, sys
c = json.load(open(sys.argv[1]))
assert c["command"] == "config" and c["os"] == "windows", c
ids = [x["id"] for x in c["categories"]]
for want in ["tmp.user", "cache.inet", "cache.explorer", "cache.browsers", "cache.electron", "cache.devtools", "cache.scoop", "cache.winget", "cache.choco", "cache.games", "cache.game_media", "report.privacy", "recycle_bin"]:
    assert want in ids, (want, ids)
assert "trash" not in ids and "system.journal" not in ids
PY

run_win clean --dry-run --json --only tmp.user cache.inet cache.devtools cache.scoop > "$TMP/dry.json"
python3 - "$TMP/dry.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["command"] == "clean" and d["os"] == "windows" and d["dry_run"] is True, d
# old.tmp 4096 + INetCache 2048 + pip 2048 + npm 512 + cargo 256 + scoop 1024
assert d["total_bytes"] == 4096 + 2048 + 2048 + 512 + 256 + 1024, d["total_bytes"]
paths = [i["path"] for i in d["items"] if i["status"] == "dry-run"]
assert not any("fresh.tmp" in p for p in paths), paths
PY

run_win clean --dry-run --json --game-media --only cache.game_media > "$TMP/gamemedia.json"
python3 - "$TMP/gamemedia.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["total_bytes"] == 3072, d["total_bytes"]
paths = [i["path"] for i in d["items"] if i["status"] == "dry-run"]
assert any("old-game.mp4" in p for p in paths), paths
assert not any("recent-game.mp4" in p for p in paths), paths
PY

run_win clean --dry-run --json --only report.privacy > "$TMP/privacy.json"
python3 - "$TMP/privacy.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert sum(i["bytes"] for i in d["items"]) >= 777, d["items"]
assert all(i["status"] == "report" for i in d["items"]), d["items"]
PY

run_win windows inventory --json > "$TMP/inventory.json"
python3 - "$TMP/inventory.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["command"] == "inventory" and d["os"] == "windows", d
assert isinstance(d["apps"], list), d
PY

run_win windows leftovers "Example App" --yes --json > "$TMP/leftovers.json"
python3 - "$TMP/leftovers.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["command"] == "leftovers" and d["dry_run"] is False, d
assert d["backup_id"].startswith("winleft-"), d
assert any(i["status"] == "backed-up" for i in d["items"]), d["items"]
assert d["total_bytes"] == 1722, d["total_bytes"]
PY
WIN_BACKUP="$STATE_DIR/backups"
ls "$WIN_BACKUP"/*.jsonl >/dev/null 2>&1 || fail "leftover backup manifest missing"

run_win windows undo --json > "$TMP/undo.json"
python3 - "$TMP/undo.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["command"] == "undo" and d["restored"] == 1, d
assert d["failed"] == 0, d
PY
[ -f "$LOCAL_DIR/ExampleApp/cache.bin" ] || fail "leftover backup was not restored"

run_win clean --dry-run --json --only cache.browsers cache.electron > "$TMP/dry2.json"
python3 - "$TMP/dry2.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["total_bytes"] == 4096 + 2048, d["total_bytes"]
PY

run_win clean --dry-run --json --only recycle_bin > "$TMP/dry3.json"
python3 - "$TMP/dry3.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["total_bytes"] == 0 and len(d["items"]) == 1, d
assert d["items"][0]["status"] == "dry-run", d["items"]
PY

run_win clean --yes --json --only tmp.user cache.inet cache.devtools cache.scoop > "$TMP/real.json"
python3 - "$TMP/real.json" "$HOME_DIR" "$LOCAL_DIR" "$TEMP_DIR" <<'PY'
import json, os, sys
d = json.load(open(sys.argv[1]))
home, local, temp = sys.argv[2:5]
assert d["total_bytes"] == 4096 + 2048 + 2048 + 512 + 256 + 1024, d["total_bytes"]
assert all(i["status"] == "removed" for i in d["items"]), d["items"]
gone = [
    os.path.join(temp, "old.tmp"),
    os.path.join(local, "Microsoft/Windows/INetCache/entry.dat"),
    os.path.join(local, "pip/cache/wheel.bin"),
    os.path.join(local, "npm-cache/blob.bin"),
    os.path.join(home, ".cargo/registry/cache/crate.bin"),
    os.path.join(home, "scoop/cache/app#1#url"),
]
for pth in gone:
    assert not os.path.exists(pth), "not removed: " + pth
for pth in [os.path.join(temp, "fresh.tmp"), os.path.join(local, "other/keep.bin"), os.path.join(local, "Google/Chrome/User Data/Default/Cache/cache.bin")]:
    assert os.path.exists(pth), "should remain: " + pth
PY

[ -f "$STATE_DIR/history.jsonl" ] || fail "history.jsonl not written"
run_win history --json > "$TMP/history.json"
python3 - "$TMP/history.json" <<'PY'
import json, sys
h = json.load(open(sys.argv[1]))
assert h["command"] == "history" and h["count"] >= 6, h["count"]
assert {e["result"] for e in h["entries"]} == {"removed"}, h["entries"]
PY

run_win status --json > "$TMP/status.json"
python3 - "$TMP/status.json" <<'PY'
import json, sys
s = json.load(open(sys.argv[1]))
assert s["command"] == "status" and s["os"] == "windows", s
assert s["history_entries"] >= 6
assert s["last_cleanup_items"] >= 1 and s["last_cleanup_bytes"] > 0
PY

echo "e2e-windows: PASS"
