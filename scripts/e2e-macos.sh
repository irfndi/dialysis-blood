#!/usr/bin/env bash
# macOS end-to-end test: builds the real binary and drives it against a
# throwaway fixture HOME so no real user caches are touched.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/dialysis-macos-e2e.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
BIN="${DIALYSIS_BIN:-$TMP/dialysis}"

if [ -z "${DIALYSIS_BIN:-}" ]; then
  if command -v blood >/dev/null 2>&1; then
    (cd "$ROOT" && blood build -o "$BIN" >/dev/null)
  else
    echo "e2e-macos: blood not found and DIALYSIS_BIN not set" >&2
    exit 1
  fi
fi
[ -x "$BIN" ] || { echo "e2e-macos: binary not executable: $BIN" >&2; exit 1; }

HOME_DIR="$TMP/home"
STATE_DIR="$TMP/state"
export DIALYSIS_TEST_ROOT="$HOME_DIR"
export DIALYSIS_STATE_DIR="$STATE_DIR"
export NO_COLOR=1

python3 - "$HOME_DIR" <<'PY'
import os, sys
home = sys.argv[1]
def write(rel, size):
    p = os.path.join(home, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(b"x" * size)
write("Library/Caches/com.example.app/data.bin", 4096)
write("Library/Caches/com.1password.1password/keychain.bin", 512)
write("Library/Caches/Homebrew/downloads/bottle.tar", 1024)
write("Library/Logs/MyApp/old.log", 1024)
write("Library/Developer/Xcode/DerivedData/Proj/build.o", 2048)
write(".Trash/old.txt", 100)
write("Library/Saved Application State/com.example.state/window.data", 256)
write("Library/Mystery/keep.bin", 333)
PY

fail() { echo "e2e-macos FAIL: $*" >&2; exit 1; }

"$BIN" config --json > "$TMP/config.json"
python3 - "$TMP/config.json" <<'PY'
import json, sys
c = json.load(open(sys.argv[1]))
assert c["os"] == "macos", c["os"]
ids = [x["id"] for x in c["categories"]]
for want in ["cache.user", "cache.browsers", "cache.electron", "cache.devtools", "tmp.user", "trash", "saved_state"]:
    assert want in ids, (want, ids)
for bad in ["recycle_bin", "system.journal"]:
    assert bad not in ids, (bad, ids)
cache_user = [x for x in c["categories"] if x["id"] == "cache.user"][0]
assert len(cache_user["roots"]) == 2, cache_user["roots"]
PY

# Dry run of cache.user skips protected bundle IDs and reports sizes.
"$BIN" clean --dry-run --json --only cache.user > "$TMP/dry-user.json"
python3 - "$TMP/dry-user.json" "$HOME_DIR" <<'PY'
import json, os, sys
d = json.load(open(sys.argv[1]))
home = sys.argv[2]
assert d["command"] == "clean" and d["os"] == "macos" and d["dry_run"] is True, d
assert d["total_bytes"] == 4096 + 1024 + 1024, d["total_bytes"]
paths = [i["path"] for i in d["items"] if i["status"] == "dry-run"]
assert not any("1password" in p for p in paths), paths
assert os.path.exists(os.path.join(home, "Library/Caches/com.1password.1password/keychain.bin"))
assert os.path.exists(os.path.join(home, "Library/Caches/com.example.app/data.bin"))
PY

# Dry run of devtools covers Homebrew cache and Xcode DerivedData.
"$BIN" clean --dry-run --json --only cache.devtools > "$TMP/dry-dev.json"
python3 - "$TMP/dry-dev.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["total_bytes"] == 1024 + 2048, d["total_bytes"]
PY

# Real clean removes allow-listed caches and trash, leaves protected/unknown data.
"$BIN" clean --yes --json --only cache.user trash saved_state > "$TMP/real.json"
python3 - "$TMP/real.json" "$HOME_DIR" <<'PY'
import json, os, sys
d = json.load(open(sys.argv[1]))
home = sys.argv[2]
assert d["total_bytes"] == 4096 + 1024 + 1024 + 100 + 256, d["total_bytes"]
assert all(i["status"] in ("removed", "skipped") for i in d["items"]), d["items"]
assert any(i["reason"] == "protected app bundle" for i in d["items"]), d["items"]
gone = [
    "Library/Caches/com.example.app/data.bin",
    "Library/Caches/Homebrew/downloads/bottle.tar",
    "Library/Logs/MyApp/old.log",
    ".Trash/old.txt",
    "Library/Saved Application State/com.example.state/window.data",
]
for rel in gone:
    assert not os.path.exists(os.path.join(home, rel)), "not removed: " + rel
for rel in ["Library/Caches/com.1password.1password/keychain.bin", "Library/Mystery/keep.bin", "Library/Developer/Xcode/DerivedData/Proj/build.o"]:
    assert os.path.exists(os.path.join(home, rel)), "should remain: " + rel
PY

"$BIN" clean --yes --json --only cache.devtools > "$TMP/real-dev.json"
python3 - "$TMP/real-dev.json" "$HOME_DIR" <<'PY'
import json, os, sys
d = json.load(open(sys.argv[1]))
assert d["total_bytes"] == 2048, d["total_bytes"]
assert not os.path.exists(os.path.join(sys.argv[2], "Library/Developer/Xcode/DerivedData/Proj/build.o"))
PY

"$BIN" history --json > "$TMP/history.json"
python3 - "$TMP/history.json" "$STATE_DIR" <<'PY'
import json, os, sys
h = json.load(open(sys.argv[1]))
assert h["command"] == "history" and h["count"] >= 5, h["count"]
assert {e["result"] for e in h["entries"]} == {"removed"}, h["entries"]
assert os.path.exists(os.path.join(sys.argv[2], "history.jsonl"))
PY

"$BIN" status --json > "$TMP/status.json"
python3 - "$TMP/status.json" <<'PY'
import json, sys
s = json.load(open(sys.argv[1]))
assert s["command"] == "status" and s["os"] == "macos", s
assert s["history_entries"] >= 5
assert s["last_cleanup_items"] >= 1 and s["last_cleanup_bytes"] > 0
PY

echo "e2e-macos: PASS"
