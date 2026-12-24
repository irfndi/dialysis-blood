#!/usr/bin/env bash
# End-to-end test: builds the real dialysis binary and drives it against a
# throwaway fixture HOME so no real user files are touched.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/dialysis-e2e.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
BIN="${DIALYSIS_BIN:-$TMP/dialysis}"

if [ -z "${DIALYSIS_BIN:-}" ]; then
  if command -v blood >/dev/null 2>&1; then
    (cd "$ROOT" && blood build -o "$BIN" >/dev/null)
  else
    echo "e2e: blood not found and DIALYSIS_BIN not set" >&2
    exit 1
  fi
fi
[ -x "$BIN" ] || { echo "e2e: binary not executable: $BIN" >&2; exit 1; }

HOME_DIR="$TMP/home"
STATE_DIR="$TMP/state"
export DIALYSIS_TEST_ROOT="$HOME_DIR"
export DIALYSIS_STATE_DIR="$STATE_DIR"
export NO_COLOR=1

python3 - "$HOME_DIR" <<'PY'
import os, sys
home = sys.argv[1]
def write(rel, size, fill=b"x"):
    p = os.path.join(home, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(fill * size)
write(".cache/thumbnails/a.png", 4096)
write(".cache/thumbnails/nested/b.png", 1024)
write(".cache/fontconfig/f.cache", 2048)
write(".cache/unknown/keep.bin", 3072)
write(".npm/_cacache/blob", 512)
write(".config/google-chrome/Default/DawnCache/d.bin", 128)
write(".var/app/org.example.App/cache/tmp.bin", 64)
write(".var/app/org.example.App/data/keep.bin", 32)
write(".cache/yay/build.bin", 64)
write(".cache/thunderbird/p1/cache2/tb.bin", 64)
write(".config/app/settings.json", 128, b"{")
write(".local/share/Trash/files/old.txt", 100)
write(".local/share/Trash/files/unmatched.txt", 64)
write(".local/share/Trash/info/old.txt.trashinfo", 40)
PY

fail() { echo "e2e FAIL: $*" >&2; exit 1; }

# 1. dry run produces a complete plan and deletes nothing
DRY_OUT="$TMP/dry.json"
"$BIN" clean --dry-run --json --only cache.user cache.devtools trash > "$DRY_OUT"
python3 - "$DRY_OUT" "$HOME_DIR" <<'PY'
import json, os, sys
out, home = sys.argv[1], sys.argv[2]
d = json.load(open(out))
assert d["command"] == "clean" and d["dry_run"] is True, d
assert d["total_bytes"] == 4096 + 1024 + 2048 + 512 + 100 + 40, d["total_bytes"]
paths = [i["path"] for i in d["items"]]
assert len(paths) == 6, paths
assert all(p.startswith(home) for p in paths), paths
assert all(i["status"] == "dry-run" for i in d["items"]), d["items"]
for rel in [".cache/thumbnails/a.png", ".cache/fontconfig/f.cache", ".npm/_cacache/blob", ".local/share/Trash/files/old.txt"]:
    assert os.path.exists(os.path.join(home, rel)), rel
PY

# 2. non-interactive real clean without --yes refuses (exit 3) and keeps files
set +e
"$BIN" clean --only cache.user > "$TMP/no_yes.out" 2> "$TMP/no_yes.err"
code=$?
set -e
[ "$code" = "3" ] || fail "clean without --yes exit $code (want 3)"
[ -f "$HOME_DIR/.cache/thumbnails/a.png" ] || fail "clean deleted before confirmation"

# 3. real clean with --yes removes only allow-listed entries and logs history
REAL_OUT="$TMP/real.json"
"$BIN" clean --yes --json --only cache.user cache.devtools trash > "$REAL_OUT"
python3 - "$REAL_OUT" "$HOME_DIR" <<'PY'
import json, os, sys
d = json.load(open(sys.argv[1]))
home = sys.argv[2]
assert d["dry_run"] is False
assert d["total_bytes"] == 4096 + 1024 + 2048 + 512 + 100 + 40, d["total_bytes"]
assert all(i["status"] == "removed" for i in d["items"]), d["items"]
for rel in [".cache/thumbnails/a.png", ".cache/thumbnails/nested/b.png", ".cache/fontconfig/f.cache", ".npm/_cacache/blob", ".local/share/Trash/files/old.txt", ".local/share/Trash/info/old.txt.trashinfo"]:
    assert not os.path.exists(os.path.join(home, rel)), "not removed: " + rel
for rel in [".cache/unknown/keep.bin", ".config/app/settings.json", ".local/share/Trash/files/unmatched.txt"]:
    assert os.path.exists(os.path.join(home, rel)), "should remain: " + rel
PY

# 3b. expanded categories remove only declared caches and leave app data
EXPANDED_OUT="$TMP/expanded.json"
"$BIN" clean --yes --json --only cache.browsers cache.desktop cache.flatpak cache.package > "$EXPANDED_OUT"
python3 - "$EXPANDED_OUT" "$HOME_DIR" <<'PY'
import json, os, sys
d = json.load(open(sys.argv[1]))
home = sys.argv[2]
assert d["total_bytes"] == 128 + 64 + 64 + 64, d["total_bytes"]
assert all(i["status"] == "removed" for i in d["items"]), d["items"]
for rel in [".config/google-chrome/Default/DawnCache/d.bin", ".var/app/org.example.App/cache/tmp.bin", ".cache/yay/build.bin", ".cache/thunderbird/p1/cache2/tb.bin"]:
    assert not os.path.exists(os.path.join(home, rel)), "not removed: " + rel
assert os.path.exists(os.path.join(home, ".var/app/org.example.App/data/keep.bin")), "app data removed"
PY

# 4. history records the operations and json output is stable
HIST="$TMP/history.json"
"$BIN" history --json > "$HIST"
python3 - "$HIST" "$STATE_DIR" <<'PY'
import json, os, sys
h = json.load(open(sys.argv[1]))
assert h["command"] == "history"
assert h["count"] == len(h["entries"]) and h["count"] >= 16, h["count"]
results = {e["result"] for e in h["entries"]}
assert "removed" in results and "dry-run" in results, results
removed = [e for e in h["entries"] if e["result"] == "removed"]
assert len(removed) == 10, len(removed)
assert all(e["command"] == "clean" and e["ts"] and e["run_id"] for e in h["entries"])
raw = open(os.path.join(sys.argv[2], "history.jsonl")).read().strip().splitlines()
assert len(raw) == h["count"]
PY

# 5. analyze and status output is correct
ANALYZE="$TMP/analyze.json"
"$BIN" analyze "$HOME_DIR" --depth 3 --top 10 --largest 5 --json > "$ANALYZE"
python3 - "$ANALYZE" "$HOME_DIR" <<'PY'
import json, sys
a = json.load(open(sys.argv[1]))
assert a["command"] == "analyze"
assert a["path"] == sys.argv[2]
assert a["scan_status"] == "complete", a
assert len(a["entries"]) >= 2
assert any(e["path"].endswith("/.cache") for e in a["entries"]), a["entries"]
PY
STATUS="$TMP/status.json"
"$BIN" status --json > "$STATUS"
python3 - "$STATUS" "$HOME_DIR" <<'PY'
import json, sys
s = json.load(open(sys.argv[1]))
assert s["command"] == "status" and s["os"] == "linux"
assert s["home"] == sys.argv[2]
assert s["disk_total_bytes"] > 0 and s["disk_free_bytes"] >= 0
assert isinstance(s["top_consumers"], list)
assert s["history_entries"] >= 16
assert s["last_cleanup_at"]
PY
CONFIG="$TMP/config.json"
"$BIN" config --json > "$CONFIG"
python3 - "$CONFIG" <<'PY'
import json, sys
c = json.load(open(sys.argv[1]))
assert c["command"] == "config"
ids = [x["id"] for x in c["categories"]]
assert "cache.user" in ids and "trash" in ids and "system.journal" in ids
assert c["whitelist_readable"] is True
PY

# 6. usage errors exit 2 and unreadable whitelist refuses exit 3
set +e
"$BIN" clean --only no.such.category --dry-run >/dev/null 2>&1
code=$?
set -e
[ "$code" = "2" ] || fail "unknown category exit $code (want 2)"
mkdir -p "$HOME_DIR/.config/dialysis"
mkdir -p "$HOME_DIR/.config/dialysis/whitelist"
set +e
"$BIN" clean --dry-run --only cache.user > "$TMP/wl.out" 2> "$TMP/wl.err"
code=$?
set -e
[ "$code" = "3" ] || fail "unreadable whitelist exit $code (want 3)"
rmdir "$HOME_DIR/.config/dialysis/whitelist"

# 7. TUI smoke under a real PTY: select cache.user, dry-run confirm, quit
mkdir -p "$HOME_DIR/.cache/thumbnails"
python3 -c 'import sys; open(sys.argv[1], "wb").write(b"tui-keep" * 64)' "$HOME_DIR/.cache/thumbnails/a.png"
python3 "$ROOT/scripts/tui_smoke.py" "$BIN" "$HOME_DIR" "$STATE_DIR"

# 8. New selectors, report-only categories and command opt-in previews
python3 - "$HOME_DIR" <<'PY'
import os, sys
home = sys.argv[1]
def write(rel, size):
    p = os.path.join(home, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(b"x" * size)
write(".local/share/TelegramDesktop/tdata/user_data9/cache/a.bin", 10)
write(".local/share/TelegramDesktop/tdata/user_data9/media_cache/b.bin", 20)
write(".local/share/TelegramDesktop/tdata/other/cache/keep.bin", 7)
write(".wine/drive_c/windows/installer/setup.msi", 30)
write(".wine/drive_c/windows/installer/keep.txt", 8)
write(".vscode/extensions/.obsolete", 5)
write(".vscode/extensions/ext/keep.bin", 9)
write("snap/org.example.App/12/.cache/one.bin", 40)
write(".local/share/claude/versions/1.0/old.bin", 50)
write(".local/share/claude/versions/2.0/active.bin", 11)
write(".local/share/claude/versions/3.0/newest.bin", 12)
for ver, stamp in (("1.0", 1000000000), ("2.0", 2000000000), ("3.0", 3000000000)):
    os.utime(os.path.join(home, ".local/share/claude/versions", ver), (stamp, stamp))
os.makedirs(os.path.join(home, ".local/bin"), exist_ok=True)
link = os.path.join(home, ".local/bin/claude")
if not os.path.islink(link):
    os.symlink(os.path.join(home, ".local/share/claude/versions/2.0"), link)
write(".cache/systemd-coredump/core.bin", 60)
write(".bash_history", 70)
write(".ollama/models/keep.bin", 13)
write(".cache/huggingface/keep.bin", 14)
write(".cache/lm-studio/keep.bin", 15)
write(".ssh/id_rsa", 16)
write(".gnupg/secring.gpg", 17)
write(".config/google-chrome/Default/Login Data", 18)
write(".config/google-chrome/Default/Cookies", 19)
PY
NEW_OUT="$TMP/new-selectors.json"
"$BIN" clean --yes --json --only cache.telegram cache.wine cache.editor_obsolete cache.snap cache.ai_versions report.coredumps report.privacy > "$NEW_OUT"
python3 - "$NEW_OUT" "$HOME_DIR" <<'PY'
import json, os, sys
d = json.load(open(sys.argv[1]))
home = sys.argv[2]
assert d["dry_run"] is False
assert d["total_bytes"] == 10 + 20 + 30 + 5 + 40 + 50, d["total_bytes"]
gone = [
    ".local/share/TelegramDesktop/tdata/user_data9/cache/a.bin",
    ".local/share/TelegramDesktop/tdata/user_data9/media_cache/b.bin",
    ".wine/drive_c/windows/installer/setup.msi",
    ".vscode/extensions/.obsolete",
    "snap/org.example.App/12/.cache/one.bin",
    ".local/share/claude/versions/1.0/old.bin",
]
for rel in gone:
    assert not os.path.exists(os.path.join(home, rel)), "not removed: " + rel
kept = [
    ".local/share/TelegramDesktop/tdata/other/cache/keep.bin",
    ".wine/drive_c/windows/installer/keep.txt",
    ".vscode/extensions/ext/keep.bin",
    ".local/share/claude/versions/2.0/active.bin",
    ".local/share/claude/versions/3.0/newest.bin",
    ".cache/systemd-coredump/core.bin",
    ".bash_history",
    ".ollama/models/keep.bin",
    ".cache/huggingface/keep.bin",
    ".cache/lm-studio/keep.bin",
    ".ssh/id_rsa",
    ".gnupg/secring.gpg",
    ".config/google-chrome/Default/Login Data",
    ".config/google-chrome/Default/Cookies",
]
for rel in kept:
    assert os.path.exists(os.path.join(home, rel)), "should remain: " + rel
PY

CMD_OUT="$TMP/cmd-preview.json"
set +e
"$BIN" clean --dry-run --json --only system.apt system.docker.prune > "$CMD_OUT"
cmd_code=$?
set -e
[ "$cmd_code" = "4" ] || fail "opt-in preview exit $cmd_code (want 4)"
python3 - "$CMD_OUT" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for c in d["categories"]:
    assert c["status"] == "skipped" and "opt-in" in c["reason"], c
PY
DOCKER_OUT="$TMP/docker-preview.json"
"$BIN" clean --dry-run --json --docker --only system.docker.prune > "$DOCKER_OUT"
python3 - "$DOCKER_OUT" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
paths = [i["path"] for i in d["items"] if i["status"] == "dry-run"]
assert "docker system prune" in paths, paths
PY

echo "e2e: PASS"
