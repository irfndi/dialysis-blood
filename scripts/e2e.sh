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
for name in ("aa1b2c3d4e5f-le64.cache-12", "bb6c7d8e9f00-le64.cache-12"):
    link = os.path.join(home, ".cache/fontconfig", name)
    if not os.path.islink(link):
        os.symlink("/var/cache/fontconfig/" + name, link)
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
planned = [i for i in d["items"] if i["status"] == "dry-run"]
paths = [i["path"] for i in planned]
assert len(paths) == 6, paths
assert all(p.startswith(home) for p in paths), paths
skipped = [i for i in d["items"] if i["status"] == "skipped"]
assert len(skipped) == 2 and all(i["reason"] == "symlink (not followed)" for i in skipped), skipped
assert not [i for i in d["items"] if i["status"] == "refused"], d["items"]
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
removed = [i for i in d["items"] if i["status"] == "removed"]
assert len(removed) == 6, d["items"]
assert not [i for i in d["items"] if i["status"] == "refused"], d["items"]
assert os.path.islink(os.path.join(home, ".cache/fontconfig/aa1b2c3d4e5f-le64.cache-12"))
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
assert h["count"] == len(h["entries"]) and h["count"] == 10, h["count"]
results = {e["result"] for e in h["entries"]}
assert results == {"removed"}, results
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
# Headline total is the whole directory size, not the sum of the top-N rows.
"$BIN" analyze "$HOME_DIR" --top 2 --largest 1 --no-color --json > "$TMP/analyze-top2.json"
python3 - "$TMP/analyze-top2.json" "$HOME_DIR" <<'PY'
import json, os, sys
a = json.load(open(sys.argv[1]))
home = sys.argv[2]
full = 0
for root, dirs, files in os.walk(home):
    for f in files:
        p = os.path.join(root, f)
        if not os.path.islink(p):
            full += os.path.getsize(p)
assert len(a["entries"]) == 2, a["entries"]
assert a["total_entries"] > 2, a.get("total_entries")
assert a["total_bytes"] == full, (a["total_bytes"], full)
assert sum(e["bytes"] for e in a["entries"]) < a["total_bytes"]
PY
"$BIN" analyze "$HOME_DIR" --top 2 --no-color > "$TMP/analyze-top2.txt"
grep -q "top 2 of " "$TMP/analyze-top2.txt" || fail "analyze output does not label top N of M"
grep -q '\[#' "$TMP/analyze-top2.txt" || fail "analyze text output has no bar chart"
grep -q '%' "$TMP/analyze-top2.txt" || fail "analyze text output has no percentages"
"$BIN" analyze "$HOME_DIR" --largest 2 --json > "$TMP/analyze-largest.json"
python3 - "$TMP/analyze-largest.json" <<'PY'
import json, sys
a = json.load(open(sys.argv[1]))
assert len(a["largest"]) == 2, a["largest"]
assert all(e["kind"] == "file" for e in a["largest"])
pairs = [(e["bytes"], e["path"]) for e in a["largest"]]
assert pairs == sorted(pairs, key=lambda x: (-x[0], x[1])), pairs
PY
"$BIN" analyze "$HOME_DIR" --largest 5 --threads 1 --json > "$TMP/analyze-serial.json"
"$BIN" analyze "$HOME_DIR" --largest 5 --threads 4 --json > "$TMP/analyze-parallel.json"
cmp "$TMP/analyze-serial.json" "$TMP/analyze-parallel.json" || fail "parallel analyze output differs from serial"
"$BIN" analyze "$HOME_DIR" --top 1 --no-color > /dev/null
"$BIN" analyze "$HOME_DIR" --tree --depth 2 --top 10 --no-color > "$TMP/analyze-tree.txt"
"$BIN" analyze "$HOME_DIR" --treemap --top 5 --no-color > "$TMP/analyze-treemap.txt"
"$BIN" analyze "$HOME_DIR" --csv --top 5 --no-color > "$TMP/analyze.csv"
printf '1\nq\n' | "$BIN" analyze "$HOME_DIR" --interactive > "$TMP/analyze-interactive.txt"
grep -q 'Dialysis tree' "$TMP/analyze-tree.txt"
grep -q '(disk ' "$TMP/analyze-tree.txt"
grep -q '%' "$TMP/analyze-treemap.txt"
head -n 1 "$TMP/analyze.csv" | grep -q '^path,kind,bytes,disk_bytes'
grep -q 'Dialysis tree' "$TMP/analyze-interactive.txt"
# 5a. progress on stderr, --quiet, streamed text sections, and interrupted partial output
LARGE="$TMP/large-home"
python3 - "$LARGE" <<'PY'
import os, sys
root = sys.argv[1]
for i in range(150):
    d = os.path.join(root, "d%03d" % i)
    os.makedirs(d, exist_ok=True)
    for j in range(100):
        with open(os.path.join(d, "f%03d.bin" % j), "wb") as fh:
            fh.write(b"x" * (1 + (i + j) % 24))
PY
"$BIN" analyze "$LARGE" --threads 1 --progress --top 2 --largest 1 --no-color > "$TMP/analyze-progress.txt" 2> "$TMP/analyze-progress.err"
grep -q 'entries visited' "$TMP/analyze-progress.err" || fail "analyze --progress wrote no progress"
grep -q 'elapsed ' "$TMP/analyze-progress.err" || fail "analyze --progress lacks elapsed time"
grep -q 'Dialysis analyze' "$TMP/analyze-progress.txt" || fail "analyze text report missing"
"$BIN" analyze "$LARGE" --top 2 --no-color > "$TMP/analyze-noprogress.txt" 2> "$TMP/analyze-noprogress.err"
[ ! -s "$TMP/analyze-noprogress.err" ] || fail "analyze wrote progress without TTY or --progress"
"$BIN" analyze "$LARGE" --progress --quiet --top 2 --no-color > "$TMP/analyze-quiet.txt" 2> "$TMP/analyze-quiet.err"
[ ! -s "$TMP/analyze-quiet.err" ] || fail "analyze --quiet did not suppress progress"
"$BIN" analyze "$LARGE" --progress --json --top 2 --largest 1 > "$TMP/analyze-progress.json" 2> "$TMP/analyze-progress-json.err"
"$BIN" analyze "$LARGE" --json --top 2 --largest 1 > "$TMP/analyze-quiet.json" 2>/dev/null
cmp "$TMP/analyze-progress.json" "$TMP/analyze-quiet.json" || fail "analyze --json output changed with --progress"
python3 - "$TMP/analyze-progress.json" <<'PY'
import json, sys
a = json.load(open(sys.argv[1]))
assert a["command"] == "analyze" and a["scan_status"] == "complete", a
PY
grep -q 'entries visited' "$TMP/analyze-progress-json.err" || fail "analyze --json --progress wrote no stderr progress"
python3 - "$BIN" "$LARGE" "$TMP" <<'PY'
import os, signal, subprocess, sys, time
binp, root, tmp = sys.argv[1], sys.argv[2], sys.argv[3]
for sig in (signal.SIGINT, signal.SIGTERM):
    tag = "int" if sig == signal.SIGINT else "term"
    outp = os.path.join(tmp, "analyze-" + tag + ".out")
    errp = os.path.join(tmp, "analyze-" + tag + ".err")
    out = open(outp, "wb")
    err = open(errp, "wb")
    p = subprocess.Popen([binp, "analyze", root, "--threads", "1", "--progress", "--top", "3", "--largest", "2", "--no-color"], stdout=out, stderr=err)
    deadline = time.time() + 10
    saw = False
    while time.time() < deadline:
        if os.path.getsize(errp) > 0:
            saw = True
            break
        if p.poll() is not None:
            break
        time.sleep(0.001)
    if not saw or p.poll() is not None:
        p.kill()
        p.wait()
        out.close(); err.close()
        print("analyze finished before signal could be delivered", file=sys.stderr)
        sys.exit(1)
    p.send_signal(sig)
    rc = p.wait(timeout=10)
    out.close(); err.close()
    if rc == 0:
        print("analyze exited 0 after signal " + tag, file=sys.stderr)
        sys.exit(1)
PY
grep -q 'Dialysis analyze' "$TMP/analyze-int.out" || fail "interrupted analyze printed no partial report"
grep -q 'interrupted' "$TMP/analyze-int.out" || fail "interrupted analyze report is not marked interrupted"
grep -q 'Dialysis analyze' "$TMP/analyze-term.out" || fail "SIGTERM analyze printed no partial report"
grep -q 'interrupted' "$TMP/analyze-term.out" || fail "SIGTERM analyze report is not marked interrupted"
# 5b. read-only archive browsing: uncompressed sizes, largest members, corrupt handling
ARCHIVE_HOME="$TMP/home-archives"
python3 - "$ARCHIVE_HOME" <<'PY'
import gzip, io, os, sys, tarfile, zipfile
root = sys.argv[1]
os.makedirs(os.path.join(root, "sub"), exist_ok=True)
with zipfile.ZipFile(os.path.join(root, "a.zip"), "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("docs/big.txt", "x" * 5000)
    z.writestr("small.txt", "hi")
with tarfile.open(os.path.join(root, "sub", "b.tar"), "w", format=tarfile.USTAR_FORMAT) as t:
    data = b"y" * 3000
    ti = tarfile.TarInfo("dir/big.bin"); ti.size = len(data); t.addfile(ti, io.BytesIO(data))
    ti = tarfile.TarInfo("tiny.txt"); ti.size = 3; t.addfile(ti, io.BytesIO(b"abc"))
buf = io.BytesIO()
with tarfile.open(fileobj=buf, mode="w", format=tarfile.USTAR_FORMAT) as t:
    data = b"z" * 4000
    ti = tarfile.TarInfo("nested/big.txt"); ti.size = len(data); t.addfile(ti, io.BytesIO(data))
with open(os.path.join(root, "sub", "c.tar.gz"), "wb") as f:
    f.write(gzip.compress(buf.getvalue(), mtime=0))
with open(os.path.join(root, "bad.zip"), "wb") as f:
    f.write(b"PK\x03\x04junk")
with open(os.path.join(root, "trunc.tar"), "wb") as f:
    ti = tarfile.TarInfo("missing.bin"); ti.size = 5000
    f.write(ti.tobuf(tarfile.USTAR_FORMAT)[:512] + b"A" * 10)
PY
find "$ARCHIVE_HOME" -type f -exec sha256sum {} + | sort > "$TMP/archive-before.sha"
"$BIN" analyze "$ARCHIVE_HOME" --archives --largest 3 --no-color --json > "$TMP/analyze-archives.json"
"$BIN" analyze "$ARCHIVE_HOME" --archives --largest 3 --no-color --json > "$TMP/analyze-archives-2.json"
cmp "$TMP/analyze-archives.json" "$TMP/analyze-archives-2.json" || fail "archive scan output not deterministic"
"$BIN" analyze "$ARCHIVE_HOME" --archives --largest 3 --no-color > "$TMP/analyze-archives.txt"
"$BIN" analyze "$ARCHIVE_HOME" --archives --largest 3 --csv > "$TMP/analyze-archives.csv"
find "$ARCHIVE_HOME" -type f -exec sha256sum {} + | sort > "$TMP/archive-after.sha"
cmp "$TMP/archive-before.sha" "$TMP/archive-after.sha" || fail "analyze --archives modified archives"
grep -q 'Archives (read-only):' "$TMP/analyze-archives.txt"
grep -q 'archive-member' "$TMP/analyze-archives.csv"
python3 - "$TMP/analyze-archives.json" "$ARCHIVE_HOME" "$ANALYZE" <<'PY'
import json, os, sys
a = json.load(open(sys.argv[1]))
by = {os.path.basename(x["path"]): x for x in a["archives"]}
assert a["command"] == "analyze" and a["scan_status"] == "complete", a
assert set(by) == {"a.zip", "bad.zip", "b.tar", "c.tar.gz", "trunc.tar"}, sorted(by)
assert by["a.zip"]["format"] == "zip" and by["a.zip"]["uncompressed_bytes"] == 5002, by["a.zip"]
assert by["a.zip"]["largest"][0]["path"] == "docs/big.txt" and by["a.zip"]["largest"][0]["bytes"] == 5000
assert by["a.zip"]["status"] == "ok"
assert by["b.tar"]["format"] == "tar" and by["b.tar"]["uncompressed_bytes"] == 3003, by["b.tar"]
assert by["b.tar"]["largest"][0]["path"] == "dir/big.bin"
assert by["c.tar.gz"]["format"] == "tar.gz" and by["c.tar.gz"]["uncompressed_bytes"] == 4000, by["c.tar.gz"]
assert by["c.tar.gz"]["compressed_bytes"] < by["c.tar.gz"]["uncompressed_bytes"]
assert by["c.tar.gz"]["largest"][0]["path"] == "nested/big.txt"
assert by["bad.zip"]["status"] == "corrupt" and by["bad.zip"]["note"], by["bad.zip"]
assert by["trunc.tar"]["status"] == "partial" and "truncated" in by["trunc.tar"]["note"], by["trunc.tar"]
assert [x["path"] for x in a["archives"]] == sorted(x["path"] for x in a["archives"])
base = json.load(open(sys.argv[3]))
assert base["archives"] == [], "archives should be empty without --archives"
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
assert s["history_entries"] == 10
assert s["last_cleanup_at"]
assert s["last_cleanup_items"] == 4, s["last_cleanup_items"]
assert s["last_cleanup_bytes"] == 128 + 64 + 64 + 64, s["last_cleanup_bytes"]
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
assert "docker system df" in paths, paths
assert "docker system prune" in paths, paths
assert all(" -f" not in p and " -y" not in p for p in paths), paths
PY

# Docker prune: explicit --docker/--yes gate, df reported before pruning.
FAKE_DOCKER_BIN="$TMP/fake-docker-bin"
mkdir -p "$FAKE_DOCKER_BIN"
cat > "$FAKE_DOCKER_BIN/docker" <<'FAKE'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$FAKE_DOCKER_LOG"
case "$1 $2" in
  "system df")
    printf 'TYPE            TOTAL     ACTIVE    SIZE      RECLAIMABLE\n'
    printf 'Images          3         1         1.2GB     0.9GB (75%%)\n'
    ;;
  "system prune")
    printf 'Total reclaimed space: 0B\n'
    ;;
esac
FAKE
chmod +x "$FAKE_DOCKER_BIN/docker"
export FAKE_DOCKER_LOG="$TMP/fake-docker.log"
GATE_OUT="$TMP/docker-gate.json"
set +e
PATH="$FAKE_DOCKER_BIN:$PATH" "$BIN" clean --json --docker --only system.docker.prune < /dev/null > "$GATE_OUT"
gate_code=$?
set -e
[ "$gate_code" = "3" ] || fail "docker prune without --yes exit $gate_code (want 3)"
[ ! -s "$FAKE_DOCKER_LOG" ] || fail "docker ran without --yes"
PRUNE_OUT="$TMP/docker-prune.json"
PATH="$FAKE_DOCKER_BIN:$PATH" "$BIN" clean --yes --json --docker --only system.docker.prune > "$PRUNE_OUT"
python3 - "$PRUNE_OUT" "$FAKE_DOCKER_LOG" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
log = open(sys.argv[2]).read().splitlines()
assert log and log[-1] == "system prune", log
assert log.count("system prune") == 1 and log.count("system df") >= 1, log
assert all(a in ("system df", "system prune") for a in log), log
prune_items = [i for i in d["items"] if i["category"] == "system.docker.prune"]
assert [i["path"] for i in prune_items] == ["docker system df", "docker system prune"], prune_items
assert prune_items[0]["status"] == "report" and "Images" in prune_items[0]["reason"], prune_items
assert prune_items[1]["status"] == "removed", prune_items
cat = [c for c in d["categories"] if c["id"] == "system.docker.prune"][0]
assert "df:" in cat["reason"] and "Images" in cat["reason"], cat
PY

# 9. drop-in aliases (mo, mole, bleachbit), rule corpus loader, timeout/signal codes
HOME2="$TMP/home2"
STATE2="$TMP/state2"
ALIAS="$TMP/bin"
mkdir -p "$ALIAS" "$HOME2/.config/mole" "$HOME2/.config/dialysis"
cp "$BIN" "$ALIAS/mo"
cp "$BIN" "$ALIAS/mole"
cp "$BIN" "$ALIAS/bleachbit"
chmod 0755 "$ALIAS/mo" "$ALIAS/mole" "$ALIAS/bleachbit"
export DIALYSIS_TEST_ROOT="$HOME2"
export DIALYSIS_STATE_DIR="$STATE2"

python3 - "$HOME2" <<'PYFIX'
import os, sys
home = sys.argv[1]
def write(rel, size, fill=b"x"):
    p = os.path.join(home, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(fill * size)
write(".cache/thumbnails/a.png", 4096)
write(".cache/fontconfig/f.cache", 2048)
write(".npm/_cacache/blob", 512)
write(".config/google-chrome/Default/DawnCache/d.bin", 128)
write(".local/share/Trash/files/old.txt", 100)
write(".local/share/Trash/info/old.txt.trashinfo", 40)
write(".cache/rulecache/a.bin", 64)
write(".cache/rulecache/keep.bin", 32)
write(".cache/rulecache/keep/Login Data", 16)
write(".xine/catalog.cache", 64)
write(".xine/config", 32)
write(".gl-117/logfile.txt", 48)
write(".gl-117/config.cfg", 16)
PYFIX
printf '# mole whitelist\n# mole_whitelist_format=2\n~/.cache/thumbnails\n' > "$HOME2/.config/mole/whitelist"

"$ALIAS/mo" --version | grep "mole" >/dev/null || fail "mo --version"
"$ALIAS/mole" --help | grep "Mole-compatible" >/dev/null || fail "mole --help"
"$ALIAS/mo" clean --dry-run > "$TMP/mo_dry.out" 2> "$TMP/mo_dry.err" || fail "mo clean --dry-run exit"
grep -Eq 'cache\.user +1 items' "$TMP/mo_dry.out" || fail "mole whitelist was not applied"
[ -f "$HOME2/.cache/thumbnails/a.png" ] || fail "mo dry-run deleted files"
"$ALIAS/mo" clean --whitelist > "$TMP/mo_wl.out" || fail "mo clean --whitelist"
grep -q "thumbnails" "$TMP/mo_wl.out" || fail "mo whitelist not listed"
set +e
"$ALIAS/mo" uninstall > /dev/null 2> "$TMP/mo_uninstall.err"; code=$?
set -e
[ "$code" = "1" ] || fail "mo uninstall without target exit $code (want 1)"
grep -q "missing app" "$TMP/mo_uninstall.err" || fail "mo uninstall usage message"
set +e
"$ALIAS/mo" clean > /dev/null 2> "$TMP/mo_clean_no_tty.err"; code=$?
set -e
[ "$code" = "1" ] || fail "mo clean without tty exit $code (want 1)"
[ -f "$HOME2/.cache/fontconfig/f.cache" ] || fail "mo clean deleted without confirmation"
MO_DEBUG=1 "$ALIAS/mo" clean --dry-run > /dev/null 2> "$TMP/mo_debug.err"
grep -q "mo\[debug\]" "$TMP/mo_debug.err" || fail "MO_DEBUG ignored"
# dry-run previews and refused/skipped items never reach the operations log
python3 - "$HOME2" <<'PY'
import os, sys
home = sys.argv[1]
for rel, data in ((".local/share/Trash/files/seed.txt", b"seed"), (".local/share/Trash/info/seed.txt.trashinfo", b"[Trash Info]")):
    p = os.path.join(home, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    open(p, "wb").write(data)
PY
[ ! -f "$STATE2/history.jsonl" ] || fail "dry-run previews wrote history.jsonl"
"$BIN" clean --yes --only trash > /dev/null || fail "seed history with a real clean"
before=$(wc -l < "$STATE2/history.jsonl")
MO_NO_OPLOG=1 "$ALIAS/mo" clean --dry-run > /dev/null
after=$(wc -l < "$STATE2/history.jsonl")
[ "$before" = "$after" ] || fail "MO_NO_OPLOG / dry-run still logged operations"
python3 -c 'import json,sys; lines=[json.loads(l) for l in open(sys.argv[1])]; assert lines and all(e["result"]=="removed" for e in lines), lines' "$STATE2/history.jsonl"
"$ALIAS/mo" history --limit 1 --json > "$TMP/mo_hist.json" || fail "mo history --limit 1"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["count"] == 1, d["count"]' "$TMP/mo_hist.json"
set +e
"$ALIAS/mo" history --limit 0 >/dev/null 2>&1; code=$?
set -e
[ "$code" = "1" ] || fail "mo history --limit 0 exit $code (want 1)"
"$ALIAS/mo" status --json > "$TMP/mo_status.json" || fail "mo status --json"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["command"]=="status", d' "$TMP/mo_status.json"

"$ALIAS/bleachbit" --list-cleaners > "$TMP/bb_list.out" || fail "bleachbit --list-cleaners"
grep -qx "firefox.cache" "$TMP/bb_list.out" || fail "bleachbit list missing firefox.cache"
grep -qx "cache.user" "$TMP/bb_list.out" || fail "bleachbit list missing native category id"
"$ALIAS/bleachbit" --list-cleaners --json > "$TMP/bb_list.json" || fail "bleachbit --list-cleaners --json"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert any(c["name"]=="system.tmp" for c in d["cleaners"]), d' "$TMP/bb_list.json"
"$ALIAS/bleachbit" --preview firefox.cache > /dev/null || fail "bleachbit --preview"
[ -f "$HOME2/.config/google-chrome/Default/DawnCache/d.bin" ] || fail "bleachbit preview deleted files"
set +e
"$ALIAS/bleachbit" --clean nosuch.cleaner >/dev/null 2>&1; code=$?
set -e
[ "$code" = "1" ] || fail "bleachbit unknown cleaner exit $code (want 1)"
set +e
"$ALIAS/bleachbit" --shred firefox.cache >/dev/null 2> "$TMP/bb_shred.err"; code=$?
set -e
[ "$code" = "1" ] || fail "bleachbit --shred exit $code (want 1)"
grep -q "not supported" "$TMP/bb_shred.err" || fail "bleachbit --shred message"
[ -f "$HOME2/.config/google-chrome/Default/DawnCache/d.bin" ] || fail "bleachbit --shred deleted files"
# cleaner aliases stay scoped to their own cache roots
"$ALIAS/bleachbit" --preview npm.cache --json > "$TMP/bb_scope.json" || fail "bleachbit --preview npm.cache"
python3 - "$TMP/bb_scope.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
planned = [i for i in d["items"] if i["status"] == "dry-run"]
assert planned and all("_cacache" in i["path"] for i in planned), planned
ids = [c["id"] for c in d["categories"]]
assert ids == ["cache.devtools"], ids
PY
[ -f "$HOME2/.config/google-chrome/Default/DawnCache/d.bin" ] || fail "npm.cache preview touched chrome"
"$ALIAS/bleachbit" --preview firefox.cache > /dev/null || fail "bleachbit --preview firefox.cache"
# a running Brave must not block other browsers' cleaner aliases
cp "$(command -v sleep)" "$TMP/brave"
"$TMP/brave" 30 &
BRAVE_PID=$!
sleep 0.2
"$ALIAS/bleachbit" --preview google_chrome.cache --json > "$TMP/bb_chrome.json" || fail "bleachbit --preview google_chrome.cache while brave runs"
kill "$BRAVE_PID" 2>/dev/null || true
python3 - "$TMP/bb_chrome.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
planned = [i for i in d["items"] if i["status"] == "dry-run"]
assert any("google-chrome" in i["path"] for i in planned), planned
assert all("chrome" in i["path"] for i in planned), planned
PY
"$ALIAS/bleachbit" --clean google_chrome.cache --no-delete-confirmation > /dev/null || fail "bleachbit --clean"
[ ! -f "$HOME2/.config/google-chrome/Default/DawnCache/d.bin" ] || fail "bleachbit --clean did not remove"
[ -f "$HOME2/.npm/_cacache/blob" ] || fail "google_chrome.cache removed unrelated caches"
"$ALIAS/bleachbit" --preset --preview --json > "$TMP/bb_preset.json" || fail "bleachbit --preset --preview"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["dry_run"] is True and len(d["categories"]) >= 4, d["categories"]' "$TMP/bb_preset.json"
"$ALIAS/bleachbit" --preview --exclude system.trash --preset --json > "$TMP/bb_except.json" || fail "bleachbit --exclude"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); ids=[c["id"] for c in d["categories"]]; assert "trash" not in ids, ids' "$TMP/bb_except.json"
set +e
"$ALIAS/bleachbit" --clean --preview firefox.cache >/dev/null 2>&1; code=$?
set -e
[ "$code" = "1" ] || fail "bleachbit conflicting commands exit $code (want 1)"
"$ALIAS/bleachbit" --sysinfo --json > "$TMP/bb_sysinfo.json" || fail "bleachbit --sysinfo"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["os"]=="linux" and d["home"]==sys.argv[2], d' "$TMP/bb_sysinfo.json" "$HOME2"

# remaining BleachBit cleaners: file/glob roots stay scoped to their own path
"$ALIAS/bleachbit" --preview xine --json > "$TMP/bb_xine.json" || fail "bleachbit --preview xine"
python3 - "$TMP/bb_xine.json" <<'PYX'
import json, sys
d = json.load(open(sys.argv[1]))
planned = [i for i in d["items"] if i["status"] == "dry-run"]
assert planned and all(i["path"].endswith(".xine/catalog.cache") for i in planned), planned
PYX
"$ALIAS/bleachbit" --clean xine --no-delete-confirmation > /dev/null || fail "bleachbit --clean xine"
[ ! -f "$HOME2/.xine/catalog.cache" ] || fail "xine cleaner did not remove catalog.cache"
[ -f "$HOME2/.xine/config" ] || fail "xine cleaner removed unrelated config"
"$ALIAS/bleachbit" --clean gl-117 --no-delete-confirmation > /dev/null || fail "bleachbit --clean gl-117"
[ ! -f "$HOME2/.gl-117/logfile.txt" ] || fail "gl-117 cleaner did not remove logfile"
[ -f "$HOME2/.gl-117/config.cfg" ] || fail "gl-117 cleaner removed unrelated config"

cat > "$TMP/rules.toml" <<'RULES'
[rule]
id = "rule_cache"
name = "Rule Cache"
category = "test"
risk = "safe"
platform = "linux"

[applicability]
conditions = [
    { type = "path_exists", path = "${HOME}/.cache/rulecache" }
]

[targets]
paths = [
    { path = "${HOME}/.cache/rulecache/*", matcher = "glob" },
]

[disposal]
default_action = "permanent"
protect_subpaths = ["*/keep*"]
RULES
cat > "$TMP/evil.toml" <<'RULES'
[[rules]]
name = "evil"
pattern = "*"
path = "${HOME}/../../etc"
match_type = "both"
RULES
"$BIN" rules --rules-path "$TMP/rules.toml" --json > "$TMP/rules.json" || fail "rules report"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["accepted"]==1 and d["refused"]==0 and d["rules"][0]["status"]=="ok", d' "$TMP/rules.json"
set +e
"$BIN" rules --rules-path "$ROOT/corpora/mcdu/defaults.toml" --json > "$TMP/mcdu_rules.json"; code=$?
set -e
[ "$code" = "1" ] || fail "mcdu corpus report exit $code (want 1: some rules refused)"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["total"] >= 100, d["total"]' "$TMP/mcdu_rules.json"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["accepted"] >= 60 and d["total"] >= 100, (d["accepted"], d["total"])' "$TMP/mcdu_rules.json"
set +e
"$BIN" rules --rules-path "$TMP/evil.toml" --json > "$TMP/evil.json"; code=$?
set -e
[ "$code" = "1" ] || fail "malicious rule exit $code (want 1)"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["refused"]==1 and d["rules"][0]["status"]=="refused", d' "$TMP/evil.json"
"$BIN" clean --rules-path "$TMP/rules.toml" --dry-run --json --only cache.electron > "$TMP/rules_dry.json" || fail "clean --rules-path dry-run"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); items=[i for i in d["items"] if i["category"]=="rule.rule_cache"]; assert any(i["path"].endswith("rulecache/a.bin") for i in items), items' "$TMP/rules_dry.json"
[ -f "$HOME2/.cache/rulecache/a.bin" ] || fail "rules dry-run deleted files"
"$BIN" clean --rules-path "$TMP/rules.toml" --yes > "$TMP/rules_real.out" || fail "clean --rules-path --yes"
[ ! -f "$HOME2/.cache/rulecache/a.bin" ] || fail "rule candidate not removed"
[ -f "$HOME2/.cache/rulecache/keep.bin" ] || fail "protect_subpaths was ignored"
[ -f "$HOME2/.cache/rulecache/keep/Login Data" ] || fail "credential file was removed"

mkdir -p "$HOME2/.cache/selcache" "$HOME2/.cache/procguard"
printf 'aaaa' > "$HOME2/.cache/selcache/a.bin"
printf 'bbbb' > "$HOME2/.cache/selcache/b.txt"
printf 'kkkk' > "$HOME2/.cache/selcache/keep.bin"
cat > "$TMP/selectors.toml" <<'RULES'
[[rules]]
name = "selector_cache"
pattern = "*"
path = "${HOME}/.cache/selcache"
match_type = "glob"
selectors = ["suffix:.bin", "except:keep.bin"]
RULES
cat > "$TMP/toolrule.toml" <<'RULES'
[[rules]]
name = "tool_cache"
pattern = "*"
path = "${HOME}/.cache/selcache"
match_type = "glob"
selectors = ["tool:dialysis-no-such-tool"]
RULES
cat > "$TMP/procguard.toml" <<'RULES'
[rule]
id = "procguard"
name = "Proc Guard"
category = "test"
risk = "safe"
platform = "linux"
locking_processes = ["sleep"]

[targets]
paths = [
    { path = "${HOME}/.cache/procguard/*", matcher = "glob" },
]
RULES
"$BIN" rules --rules-path "$TMP/selectors.toml" --json > "$TMP/selectors.json" || fail "selectors rules report"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["accepted"]==1 and d["rules"][0]["selectors"]==["suffix:.bin","except:keep.bin"], d' "$TMP/selectors.json"
"$BIN" clean --rules-path "$TMP/selectors.toml" --dry-run --json > "$TMP/selectors_dry.json" || fail "selectors dry-run"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); items=[i for i in d["items"] if i["category"]=="rule.selector_cache"]; assert len(items)==1 and items[0]["path"].endswith("selcache/a.bin"), items' "$TMP/selectors_dry.json"
"$BIN" clean --rules-path "$TMP/selectors.toml" --yes > "$TMP/selectors_real.out" || fail "selectors clean"
[ ! -f "$HOME2/.cache/selcache/a.bin" ] || fail "selector candidate not removed"
[ -f "$HOME2/.cache/selcache/b.txt" ] || fail "suffix selector removed non-matching file"
[ -f "$HOME2/.cache/selcache/keep.bin" ] || fail "except selector removed excluded file"
set +e
"$BIN" clean --rules-path "$TMP/toolrule.toml" --dry-run --json > "$TMP/toolrule.json"; code=$?
set -e
[ "$code" = "4" ] || fail "tool selector skip exit $code (want 4)"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); items=[i for i in d["items"] if i["category"]=="rule.tool_cache"]; assert items and items[0]["status"]=="skipped" and "required tool not installed" in items[0]["reason"], items' "$TMP/toolrule.json"
[ -f "$HOME2/.cache/selcache/keep.bin" ] || fail "tool-gated rule deleted files"
printf 'pppp' > "$HOME2/.cache/procguard/p.bin"
sleep 30 &
SLEEP_PID=$!
set +e
"$BIN" clean --rules-path "$TMP/procguard.toml" --yes --json > "$TMP/procguard.json"; code=$?
set -e
kill "$SLEEP_PID" 2>/dev/null || true
wait "$SLEEP_PID" 2>/dev/null || true
[ "$code" = "4" ] || fail "locking-process guard exit $code (want 4)"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); items=[i for i in d["items"] if i["category"]=="rule.procguard"]; assert items and "sleep is running" in items[0]["reason"], items' "$TMP/procguard.json"
[ -f "$HOME2/.cache/procguard/p.bin" ] || fail "rule deleted files while locking process was running"

mkdir -p "$TMP/fakebin"
printf '#!/bin/sh\nsleep 5\n' > "$TMP/fakebin/journalctl"
chmod +x "$TMP/fakebin/journalctl"
set +e
PATH="$TMP/fakebin:$PATH" DIALYSIS_COMMAND_TIMEOUT_SEC=1 "$BIN" clean --system --only system.journal --yes > "$TMP/timeout.out" 2>&1; code=$?
set -e
[ "$code" = "124" ] || fail "command timeout exit $code (want 124)"

"$BIN" status --watch --json > /dev/null 2>&1 &
pid=$!
sleep 0.4
kill -TERM "$pid"
set +e
wait "$pid"; code=$?
set -e
[ "$code" = "143" ] || fail "SIGTERM exit $code (want 143)"

# 10. Linux dogfood coverage: new devtool caches, opt-in headless Chrome, and link safety
HOME3="$TMP/home3"
STATE3="$TMP/state3"
export DIALYSIS_TEST_ROOT="$HOME3"
export DIALYSIS_STATE_DIR="$STATE3"
python3 - "$HOME3" <<'PY'
import os, sys
home = sys.argv[1]
def write(rel, size, fill=b"x"):
    p = os.path.join(home, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(fill * size)
devtools = [
    ".cache/.bun/install/cache/pkg/a.bin",
    ".cache/bun/b.bin",
    ".npm/_npx/c.bin",
    ".cache/fframes-tmp/d.bin",
    ".cache/ffmpeg-sys-fframes/e.bin",
    ".cache/gotmp/f.bin",
    ".cache/golangci-lint/g.bin",
    ".cache/blood/h.bin",
    ".cache/gh/i.bin",
    ".cache/omarchy/j.bin",
]
for rel in devtools:
    write(rel, 64)
write(".project/keep.txt", 7, b"p")
pkg = os.path.join(home, ".cache/.bun/install/cache/pkg")
os.symlink(os.path.join(home, ".project/keep.txt"), os.path.join(pkg, "escape"))
os.link(os.path.join(home, ".project/keep.txt"), os.path.join(pkg, "hard.txt"))
write(".cache/google-chrome-headless/Default/Cache/k.bin", 64)
write(".cache/google-chrome-for-testing-headless/l.bin", 64)
PY
DEV_OUT="$TMP/linux-gaps-devtools.json"
"$BIN" clean --yes --json --only cache.devtools > "$DEV_OUT"
python3 - "$DEV_OUT" "$HOME3" <<'PY'
import json, os, sys
d = json.load(open(sys.argv[1]))
home = sys.argv[2]
assert all(i["status"] == "removed" for i in d["items"]), d["items"]
for rel in [".cache/.bun/install/cache/pkg/a.bin", ".cache/bun/b.bin", ".npm/_npx/c.bin", ".cache/fframes-tmp/d.bin", ".cache/ffmpeg-sys-fframes/e.bin", ".cache/gotmp/f.bin", ".cache/golangci-lint/g.bin", ".cache/blood/h.bin", ".cache/gh/i.bin", ".cache/omarchy/j.bin"]:
    assert not os.path.exists(os.path.join(home, rel)), "not removed: " + rel
project = os.path.join(home, ".project/keep.txt")
assert os.path.exists(project) and open(project, "rb").read() == b"p" * 7, "linked project file lost"
assert os.path.exists(os.path.join(home, ".cache/google-chrome-headless/Default/Cache/k.bin")), "headless Chrome cache removed without opt-in"
assert os.path.exists(os.path.join(home, ".cache/google-chrome-for-testing-headless/l.bin")), "headless Chrome cache removed without opt-in"
PY
HEADLESS_OUT="$TMP/linux-gaps-headless.json"
"$BIN" clean --yes --json --only cache.headless_chrome > "$HEADLESS_OUT"
python3 - "$HEADLESS_OUT" "$HOME3" <<'PY'
import json, os, sys
d = json.load(open(sys.argv[1]))
home = sys.argv[2]
assert all(i["status"] == "removed" for i in d["items"]), d["items"]
for rel in [".cache/google-chrome-headless/Default/Cache/k.bin", ".cache/google-chrome-for-testing-headless/l.bin"]:
    assert not os.path.exists(os.path.join(home, rel)), "not removed: " + rel
assert os.path.exists(os.path.join(home, ".project/keep.txt")), "linked project file lost"
PY
# 11. mole remaining commands: uninstall, optimize, purge, installer, slim, completion
HOMEM="$TMP/home-mole-ops"
STATEM="$TMP/state-mole-ops"
export DIALYSIS_TEST_ROOT="$HOMEM"
export DIALYSIS_STATE_DIR="$STATEM"
python3 - "$HOMEM" <<'PYMOLEOPS'
import os, sys, time
home = sys.argv[1]
old = time.time() - 30 * 86400
def write(rel, data, mtime=None):
    p = os.path.join(home, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    if isinstance(data, str):
        data = data.encode()
    with open(p, "wb") as f:
        f.write(data)
    if mtime is not None:
        os.utime(p, (mtime, mtime))
write("Downloads/setup.exe", b"MZ" + b"x" * 100)
write("Downloads/app.msi", bytes([0xD0,0xCF,0x11,0xE0,0xA1,0xB1,0x1A,0xE1]) + b"x" * 100)
write("Downloads/tool.deb", b"!<arch>\n" + b"x" * 100)
write("Downloads/disk.dmg", b"koly" + b"x" * 508)
write("Downloads/bad.exe", b"not-an-exe")
write("Downloads/keep.txt", b"keep")
write(".local/share/applications/example-app.desktop", "[Desktop Entry]\nName=Example App\nExec=/opt/example\n")
write(".local/share/applications/keep.desktop", "[Desktop Entry]\nName=Keep\nExec=/opt/keep\n")
write(".local/share/applications/firefox.desktop", "[Desktop Entry]\nName=Firefox\nExec=/usr/bin/firefox\n")
write(".cache/example-app/cache.bin", b"y" * 500)
write(".config/example-app/settings.json", b"{}")
write(".cache/fontconfig/f.cache", b"f" * 64)
write("Projects/proj/node_modules/pkg/a.js", b"a" * 1000, old)
write("Projects/proj/target/debug/bin", b"b" * 1000, old)
write("Projects/proj/dist/out.js", b"c" * 1000, old)
write("Projects/proj/young/node_modules/a.js", b"d" * 100, time.time())
write("Projects/proj/nested/.git/HEAD", b"ref", old)
write("Projects/proj/nested/node_modules/a.js", b"e" * 100, old)
write("Projects/proj2/node_modules/a.js", b"f" * 100, old)
write("Projects/proj2/deploy_key", b"secret", old)
for rel in [
    "Projects/proj/node_modules", "Projects/proj/target", "Projects/proj/dist",
    "Projects/proj/nested/node_modules", "Projects/proj/nested",
    "Projects/proj2/node_modules", "Projects/proj2",
]:
    for root, dirs, files in os.walk(os.path.join(home, rel), topdown=False):
        for f in files:
            p = os.path.join(root, f)
            if rel == "Projects/proj2" and f == "deploy_key":
                continue
            os.utime(p, (old, old))
        for d in dirs:
            os.utime(os.path.join(root, d), (old, old))
    os.utime(os.path.join(home, rel), (old, old))
PYMOLEOPS
mkdir -p "$HOMEM/.config/mole"
printf '~/Projects/proj\n' > "$HOMEM/.config/mole/purge_paths"

# completion for both front-ends
"$ALIAS/mo" completion bash | grep "complete -F _mole_completion mo mole" >/dev/null || fail "mo completion bash"
"$ALIAS/mo" completion zsh | grep "compdef _mole mo mole" >/dev/null || fail "mo completion zsh"
"$ALIAS/mo" completion fish | grep "complete -c mole" >/dev/null || fail "mo completion fish"
"$BIN" completion bash | grep "complete -F _dialysis_completion dialysis" >/dev/null || fail "dialysis completion bash"
"$BIN" completion zsh | grep "compdef _dialysis dialysis" >/dev/null || fail "dialysis completion zsh"
"$BIN" completion fish | grep "complete -c dialysis" >/dev/null || fail "dialysis completion fish"
set +e
"$ALIAS/mo" completion powershell >/dev/null 2>&1; code=$?
set -e
[ "$code" = "1" ] || fail "completion unknown shell exit $code (want 1)"

# installer: header validation + dry-run + trash removal
INST_DRY="$TMP/installer-dry.json"
"$ALIAS/mo" installer --dry-run --json > "$INST_DRY" || fail "mo installer --dry-run"
python3 - "$INST_DRY" <<'PYI'
import json, sys
d = json.load(open(sys.argv[1]))
planned = sorted(i["path"].rsplit("/", 1)[-1] for i in d["items"] if i["status"] == "planned")
assert planned == ["app.msi", "disk.dmg", "setup.exe", "tool.deb"], planned
bad = [i for i in d["items"] if i["path"].endswith("bad.exe")]
assert bad and bad[0]["status"] == "skipped" and "invalid installer header" in bad[0]["reason"], bad
PYI
[ -f "$HOMEM/Downloads/setup.exe" ] || fail "installer dry-run removed files"
set +e
"$ALIAS/mo" installer >/dev/null 2>&1; code=$?
set -e
[ "$code" = "1" ] || fail "installer without --yes exit $code (want 1)"
"$ALIAS/mo" installer --yes --json > "$TMP/installer-real.json" || fail "mo installer --yes"
python3 - "$TMP/installer-real.json" "$HOMEM" <<'PYI2'
import json, os, sys
d = json.load(open(sys.argv[1]))
home = sys.argv[2]
assert d["total_bytes"] > 0, d
for rel in ["Downloads/setup.exe", "Downloads/app.msi", "Downloads/tool.deb", "Downloads/disk.dmg"]:
    assert not os.path.exists(os.path.join(home, rel)), rel
assert os.path.exists(os.path.join(home, "Downloads/bad.exe")), "invalid header file was removed"
assert os.path.exists(os.path.join(home, "Downloads/keep.txt")), "non-installer was removed"
PYI2

# uninstall: list, dry-run, real removal with leftover data
"$ALIAS/mo" uninstall --list > "$TMP/uninstall-list.out" || fail "mo uninstall --list"
grep -q "example-app" "$TMP/uninstall-list.out" || fail "uninstall list missing example-app"
UN_DISPLAY="$(sed -n 's/^  example-app\t\([^\t]*\)\t.*/\1/p' "$TMP/uninstall-list.out" | head -1)"
[ -n "$UN_DISPLAY" ] || fail "uninstall list name parse"
"$ALIAS/mo" uninstall "$UN_DISPLAY" --with-data --dry-run --json > "$TMP/uninstall-dry.json" || fail "mo uninstall --dry-run"
python3 - "$TMP/uninstall-dry.json" <<'PYU'
import json, sys
d = json.load(open(sys.argv[1]))
paths = [i["path"] for i in d["items"] if i["status"] == "planned"]
assert any(p.endswith("example-app.desktop") for p in paths), paths
assert any(p.endswith("/.config/example-app") for p in paths), paths
assert any(p.endswith("/.cache/example-app") for p in paths), paths
PYU
[ -d "$HOMEM/.config/example-app" ] || fail "uninstall dry-run removed leftovers"
set +e
"$ALIAS/mo" uninstall "$UN_DISPLAY" --with-data >/dev/null 2>&1; code=$?
set -e
[ "$code" = "1" ] || fail "uninstall without --yes exit $code (want 1)"
"$ALIAS/mo" uninstall "$UN_DISPLAY" --with-data --yes --json > "$TMP/uninstall-real.json" || fail "mo uninstall --yes"
python3 - "$TMP/uninstall-real.json" "$HOMEM" <<'PYU2'
import json, os, sys
d = json.load(open(sys.argv[1]))
home = sys.argv[2]
assert all(i["status"] == "removed" for i in d["items"] if i["path"].endswith(("example-app.desktop", "/example-app"))), d["items"]
for rel in [".local/share/applications/example-app.desktop", ".config/example-app", ".cache/example-app"]:
    assert not os.path.exists(os.path.join(home, rel)), "not removed: " + rel
assert os.path.exists(os.path.join(home, ".local/share/applications/keep.desktop")), "unrelated app entry removed"
PYU2

# uninstall --references: read-only preview against the bundled MIT lists
"$ALIAS/mo" uninstall --references --json > "$TMP/uninstall-refs.json" || fail "mo uninstall --references"
"$BIN" uninstall --references --json > "$TMP/dialysis-uninstall-refs.json" || fail "dialysis uninstall --references"
python3 - "$TMP/uninstall-refs.json" "$TMP/dialysis-uninstall-refs.json" "$HOMEM" <<'PYUR'
import json, os, sys
for path in sys.argv[1:3]:
    d = json.load(open(path))
    assert d["command"] == "uninstall" and d["mode"] == "references" and d["read_only"] is True, d
    lists = {l["name"]: l for l in d["lists"]}
    assert lists["win11debloat"]["entries"] == 164 and lists["winutil"]["entries"] == 242 and lists["winutil-appx"]["entries"] == 34, lists
    ff = [m for m in d["matches"] if m["installed_name"] == "Firefox" and m["installed_path"].endswith("/firefox.desktop") and m["installed_path"].startswith(sys.argv[3])]
    assert len(ff) == 1 and ff[0]["id"] == "Mozilla.Firefox", d["matches"]
assert os.path.exists(os.path.join(sys.argv[3], ".local/share/applications/firefox.desktop")), "reference preview removed an app"
PYUR
"$ALIAS/mo" uninstall --references | grep "read-only preview" >/dev/null || fail "uninstall --references text output"

# purge: age, nested repo, deploy-key guards, --paths, permanent deletion
"$ALIAS/mo" purge --paths | grep "Projects/proj" >/dev/null || fail "mo purge --paths"
PURGE_DRY="$TMP/purge-dry.json"
"$ALIAS/mo" purge "$HOMEM/Projects/proj" "$HOMEM/Projects/proj2" --dry-run --json > "$PURGE_DRY" || fail "mo purge --dry-run"
python3 - "$PURGE_DRY" "$HOMEM" <<'PYP'
import json, os, sys
d = json.load(open(sys.argv[1]))
home = sys.argv[2]
planned = sorted(i["path"] for i in d["items"] if i["status"] == "planned")
expected = sorted(os.path.join(home, r) for r in ["Projects/proj/node_modules", "Projects/proj/target", "Projects/proj/dist"])
assert planned == expected, planned
reasons = {i["path"]: i["reason"] for i in d["items"] if i["status"] == "skipped"}
assert "younger than age guard" in reasons[os.path.join(home, "Projects/proj/young/node_modules")], reasons
assert "deploy key guard" in reasons[os.path.join(home, "Projects/proj2/node_modules")], reasons
assert not any("nested/node_modules" in p for p in [i["path"] for i in d["items"]]), "nested repo descended"
PYP
[ -f "$HOMEM/Projects/proj/node_modules/pkg/a.js" ] || fail "purge dry-run removed files"
"$ALIAS/mo" purge "$HOMEM/Projects/proj" "$HOMEM/Projects/proj2" --yes --permanent --json > "$TMP/purge-real.json" || fail "mo purge --yes --permanent"
python3 - "$TMP/purge-real.json" "$HOMEM" <<'PYP2'
import json, os, sys
d = json.load(open(sys.argv[1]))
home = sys.argv[2]
assert d["total_bytes"] == 3000, d["total_bytes"]
for rel in ["Projects/proj/node_modules", "Projects/proj/target", "Projects/proj/dist"]:
    assert not os.path.exists(os.path.join(home, rel)), "not removed: " + rel
for rel in ["Projects/proj/young/node_modules", "Projects/proj/nested/node_modules", "Projects/proj2/node_modules"]:
    assert os.path.exists(os.path.join(home, rel)), "guard failed: " + rel
PYP2

# optimize: bounded refresh + report-only checks
OPT_DRY="$TMP/optimize-dry.json"
"$ALIAS/mo" optimize --dry-run --json > "$OPT_DRY" || fail "mo optimize --dry-run"
python3 - "$OPT_DRY" <<'PYO'
import json, sys
d = json.load(open(sys.argv[1]))
items = {i["path"]: i for i in d["items"]}
assert items["fontconfig-refresh"]["status"] == "planned", items
assert items["dns-cache"]["status"] == "report", items
assert "sqlite-vacuum" in items and items["sqlite-vacuum"]["status"] == "report", items
PYO
mkdir -p "$TMP/fake-mole-bin"
printf '#!/bin/sh\nexit 0\n' > "$TMP/fake-mole-bin/fc-cache"
chmod +x "$TMP/fake-mole-bin/fc-cache"
PATH="$TMP/fake-mole-bin:$PATH" "$ALIAS/mo" optimize --json > "$TMP/optimize-real.json" || fail "mo optimize"
python3 - "$TMP/optimize-real.json" <<'PYO2'
import json, sys
d = json.load(open(sys.argv[1]))
items = {i["path"]: i for i in d["items"]}
assert items["fontconfig-refresh"]["status"] == "done", items
assert items["dns-cache"]["status"] == "report", items
PYO2
"$ALIAS/mo" optimize --whitelist | grep "Dialysis whitelist" >/dev/null || fail "mo optimize --whitelist"

# slim is report-only and never changes files
"$ALIAS/mo" slim --json > "$TMP/slim.json" || fail "mo slim"
python3 - "$TMP/slim.json" <<'PYSL'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["dry_run"] is True, d
assert any("explicit non-goal" in i["reason"] for i in d["items"]), d["items"]
PYSL

# history logged the new operations
python3 - "$STATEM/history.jsonl" <<'PYH'
import json, sys
cmds = {json.loads(l)["command"] for l in open(sys.argv[1]) if l.strip()}
assert {"installer", "uninstall", "purge", "optimize", "slim"} <= cmds, cmds
PYH
# 12. Read-only Czkawka-compatible find family
FIND_DIR="$TMP/find"
python3 - "$FIND_DIR" <<'PY'
import os, sys
base = sys.argv[1]
def w(rel, data):
    p = os.path.join(base, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(data)
os.makedirs(os.path.join(base, "empty-dir"), exist_ok=True)
os.makedirs(os.path.join(base, "sub"), exist_ok=True)
os.makedirs(os.path.join(base, "node_modules"), exist_ok=True)
w("dup-a.txt", b"same duplicate payload")
w("sub/dup-b.txt", b"same duplicate payload")
w("empty.txt", b"")
w("sub/work.tmp", b"temp")
w("node_modules/skip.tmp", b"temp")
w("big.bin", b"z" * (1024 * 1024 + 9))
w("photo_1.jpg", b"\xff\xd8\xff\xe0aaa\xff\xd9")
w("photo_2.jpg", b"\xff\xd8\xff\xe0bbb\xff\xd9")
w("bad name.txt", b"x")
os.symlink("/nonexistent/target", os.path.join(base, "broken-link"))
os.symlink(os.path.join(base, "dup-a.txt"), os.path.join(base, "good-link"))
PY
"$BIN" find dup -d "$FIND_DIR" --json > "$TMP/find-dup.json"
python3 - "$TMP/find-dup.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["command"] == "find" and d["tool"] == "dup" and d["scan_status"] == "complete", d
group = [g for g in d["groups"] if any(f["path"].endswith("/dup-a.txt") for f in g["files"])]
assert len(group) == 1 and len(group[0]["files"]) == 2, d["groups"]
assert len(group[0]["hash"]) == 64
PY
"$BIN" find dup -d "$FIND_DIR" -s partial --json > "$TMP/find-dup-partial.json"
"$BIN" find dup -d "$FIND_DIR" --same-basename --json > "$TMP/find-dup-samebase.json"
"$BIN" find dup -d "$FIND_DIR" --cache-file "$TMP/find-cache.json" --json > "$TMP/find-cache-1.json"
"$BIN" find dup -d "$FIND_DIR" --cache-file "$TMP/find-cache.json" --json > "$TMP/find-cache-2.json"
python3 - "$TMP/find-dup-partial.json" "$TMP/find-dup-samebase.json" "$TMP/find-cache-1.json" "$TMP/find-cache-2.json" <<'PY2'
import json, sys
partial, same, c1, c2 = [json.load(open(p)) for p in sys.argv[1:5]]
assert partial["total_files"] >= 2 and all(g["key"] == "size+partial+hash" for g in partial["groups"]), partial
assert same["total_files"] == 0, same
assert c1["cache_hits"] == 0 and c2["cache_hits"] >= 1, (c1["cache_hits"], c2["cache_hits"])
assert len(c2["groups"]) == len(c1["groups"])
PY2
"$BIN" find dup -d "$FIND_DIR" --json > "$TMP/find-cold.json"
"$BIN" find dup -d "$FIND_DIR" -Z "$TMP/prehash.json" --json > "$TMP/find-prehash-1.json"
"$BIN" find dup -d "$FIND_DIR" --prehash-cache "$TMP/prehash.json" --json > "$TMP/find-prehash-2.json"
printf 'not a valid cache' > "$TMP/prehash-corrupt.json"
"$BIN" find dup -d "$FIND_DIR" -Z "$TMP/prehash-corrupt.json" --json > "$TMP/find-prehash-3.json"
python3 - "$TMP/find-cold.json" "$TMP/find-prehash-1.json" "$TMP/find-prehash-2.json" "$TMP/find-prehash-3.json" "$TMP/prehash.json" "$TMP/prehash-corrupt.json" <<'PY3'
import json, sys
cold, p1, p2, p3 = [json.load(open(p)) for p in sys.argv[1:5]]
assert cold == p1 == p2 == p3, (cold, p1, p2, p3)
for cache_path in sys.argv[5:7]:
    cache = json.load(open(cache_path))
    assert cache["version"] == 1 and len(cache["entries"]) >= 2, cache
PY3
"$BIN" find dup -d "$FIND_DIR" -R --json > "$TMP/find-dup-norec.json"
python3 - "$TMP/find-dup-norec.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["total_files"] == 0, d
PY
"$BIN" find temp -d "$FIND_DIR" -E DEFAULT --json > "$TMP/find-temp.json"
python3 - "$TMP/find-temp.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
paths = [i["path"] for i in d["items"]]
assert any(p.endswith("/sub/work.tmp") for p in paths), paths
assert not any("node_modules" in p for p in paths), paths
PY
"$BIN" find empty-files -d "$FIND_DIR" --json > "$TMP/find-empty-files.json"
"$BIN" find empty-folders -d "$FIND_DIR" --json > "$TMP/find-empty-folders.json"
"$BIN" find symlinks -d "$FIND_DIR" --json > "$TMP/find-symlinks.json"
"$BIN" find broken -d "$FIND_DIR" --json > "$TMP/find-broken.json"
"$BIN" find similar -d "$FIND_DIR" --json > "$TMP/find-similar.json"
"$BIN" find bad-names -d "$FIND_DIR" --json > "$TMP/find-bad-names.json"
"$BIN" find ext -d "$FIND_DIR" -x jpg --json > "$TMP/find-ext.json"
"$BIN" find big -d "$FIND_DIR" -m 1M --json > "$TMP/find-big.json"
"$BIN" find recent -d "$FIND_DIR" --days 1 --json > "$TMP/find-recent.json"
"$BIN" find disk-usage -d "$FIND_DIR" --json > "$TMP/find-disk.json"
python3 - "$TMP" "$FIND_DIR" <<'PY'
import json, os, sys
tmp, base = sys.argv[1], sys.argv[2]
def load(name):
    return json.load(open(os.path.join(tmp, name)))
ef = load("find-empty-files.json")
assert any(i["path"].endswith("/empty.txt") for i in ef["items"]), ef
efo = load("find-empty-folders.json")
assert any(i["path"].endswith("/empty-dir") for i in efo["items"]), efo
sym = load("find-symlinks.json")
assert sym["total_files"] == 2, sym
br = load("find-broken.json")
assert len(br["items"]) == 1 and br["items"][0]["path"].endswith("/broken-link"), br
sim = load("find-similar.json")
assert any(g["key"] == "photo.jpg" for g in sim["groups"]), sim
bn = load("find-bad-names.json")
assert any(i["path"].endswith("/bad name.txt") for i in bn["items"]), bn
ext = load("find-ext.json")
assert len(ext["groups"]) == 1 and len(ext["groups"][0]["files"]) == 2, ext
big = load("find-big.json")
assert len(big["items"]) == 1 and big["items"][0]["path"].endswith("/big.bin"), big
rec = load("find-recent.json")
assert rec["total_files"] >= 8, rec
du = load("find-disk.json")
assert any(i["path"] == base and i["size"] >= 1024 * 1024 for i in du["items"]), du
PY
"$BIN" find dup -d "$FIND_DIR" -f "$TMP/find-file.json" --json > "$TMP/find-stdout.json"
python3 - "$TMP/find-file.json" "$TMP/find-stdout.json" <<'PY'
import json, sys
a = json.load(open(sys.argv[1]))
b = json.load(open(sys.argv[2]))
assert a["tool"] == "dup" and a == b, (a, b)
PY
set +e
"$BIN" find dup -d "$FIND_DIR" -D >/dev/null 2>"$TMP/find-delete.err"
code=$?
set -e
[ "$code" = "1" ] || fail "find -D exit $code (want 1)"
grep -q "read-only" "$TMP/find-delete.err" || fail "find -D refusal message missing"
set +e
"$BIN" find dup --json >/dev/null 2>&1
code=$?
set -e
[ "$code" = "2" ] || fail "find missing -d exit $code (want 2)"
set +e
"$BIN" find nope -d "$FIND_DIR" >/dev/null 2>&1
code=$?
set -e
[ "$code" = "2" ] || fail "find unknown tool exit $code (want 2)"
[ -f "$FIND_DIR/dup-a.txt" ] && [ -f "$FIND_DIR/sub/work.tmp" ] && [ -L "$FIND_DIR/broken-link" ] || fail "find deleted or mutated fixture files"
PARTIAL_DIR="$TMP/find-partial"
mkdir -p "$PARTIAL_DIR/readable" "$PARTIAL_DIR/locked"
printf 'data' > "$PARTIAL_DIR/readable/a.bin"
printf 'data' > "$PARTIAL_DIR/locked/b.bin"
chmod 000 "$PARTIAL_DIR/locked"
set +e
"$BIN" find big -d "$PARTIAL_DIR" --json > "$TMP/find-partial.json" 2>/dev/null
partial_code=$?
set -e
chmod 755 "$PARTIAL_DIR/locked"
if [ "$(id -u)" != "0" ]; then
  [ "$partial_code" = "4" ] || fail "find partial scan exit $partial_code (want 4)"
  grep -q '"scan_status":"partial"' "$TMP/find-partial.json" || fail "find partial scan status missing"
fi

# 13. Wave 3: media finders, reverse-path orphans, status dashboard and dua mark-delete
MEDIA_DIR="$TMP/media"
python3 - "$MEDIA_DIR" <<'PYM'
import os, sys
base = sys.argv[1]
def w(rel, data):
    p = os.path.join(base, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(data)
png = b"\x89PNG\r\n\x1a\n" + bytes(range(256)) * 4
w("img/a.png", png)
w("img/b.png", png)
w("img/other.png", b"\x89PNG\r\n\x1a\n" + bytes(reversed(range(256))) * 4)
mp4 = b"\x00\x00\x00\x18ftypisom" + b"\x00\x00\x00\x20mvhd" + bytes(range(64)) * 20
w("vid/a.mp4", mp4)
w("vid/b.mp4", mp4)
mp3 = b"ID3\x04\x00\x00\x00\x00\x00\x24" + b"TIT2" + (5).to_bytes(4, "big") + b"\x00\x00\x00Song" + b"TPE1" + (5).to_bytes(4, "big") + b"\x00\x00\x00Band"
w("music/one.mp3", mp3)
w("music/two.mp3", mp3)
w("fake.png", b"this is plain text")
w("photo.jpg", b"\xff\xd8\xff\xe0" + b"Exif\x00\x00" + b"x" * 32)
PYM
"$BIN" find similar-images -d "$MEDIA_DIR" --json > "$TMP/media-img.json"
"$BIN" find similar-videos -d "$MEDIA_DIR" --json > "$TMP/media-vid.json"
"$BIN" find same-music -d "$MEDIA_DIR" --json > "$TMP/media-music.json"
"$BIN" find bad-extensions -d "$MEDIA_DIR" --json > "$TMP/media-bad.json"
"$BIN" find exif-remover -d "$MEDIA_DIR" --json > "$TMP/media-exif.json"
"$BIN" find video-optimizer -d "$MEDIA_DIR" -m 1K --json > "$TMP/media-vidopt.json"
python3 - "$TMP" <<'PY'
import json, os, sys
tmp = sys.argv[1]
def load(name): return json.load(open(os.path.join(tmp, name)))
si = load("media-img.json")
assert any(len(g["files"]) >= 2 and any(f["path"].endswith("/a.png") for f in g["files"]) for g in si["groups"]), si
sv = load("media-vid.json")
assert any(len(g["files"]) >= 2 for g in sv["groups"]), sv
sm = load("media-music.json")
assert any("song" in g["key"] and len(g["files"]) == 2 for g in sm["groups"]), sm
be = load("media-bad.json")
assert any(i["path"].endswith("/fake.png") for i in be["items"]), be
ex = load("media-exif.json")
assert any(i["path"].endswith("/photo.jpg") for i in ex["items"]), ex
vo = load("media-vidopt.json")
assert any(i["path"].endswith(".mp4") for i in vo["items"]), vo
assert os.path.exists(os.path.join(tmp, "media", "fake.png")), "find mutated media"
PY

HD="$TMP/home-wave3"
export DIALYSIS_TEST_ROOT="$HD"
export DIALYSIS_STATE_DIR="$TMP/state-wave3"
mkdir -p "$HD/.config/autostart" "$HD/.config/systemd/user" "$HD/Applications/Example.app/Contents" \
         "$HD/Library/Application Support/com.example.app" "$HD/Library/Caches/orphanapp" \
         "$HD/Library/Preferences" "$HD/tree"
printf '[Desktop Entry]\nName=Demo\n' > "$HD/.config/autostart/demo.desktop"
printf '[Service]\n' > "$HD/.config/systemd/user/demo.service"
printf '<plist><dict><key>CFBundleIdentifier</key><string>com.example.app</string><key>CFBundleExecutable</key><string>example</string></dict></plist>' > "$HD/Applications/Example.app/Contents/Info.plist"
printf 'keep' > "$HD/Library/Application Support/com.example.app/keep.bin"
printf 'orphan' > "$HD/Library/Caches/orphanapp/blob"
printf 'plist' > "$HD/Library/Preferences/com.orphan.app.plist"
printf 'victim' > "$HD/tree/victim.bin"

"$BIN" status --json > "$TMP/status-w3.json"
"$BIN" uninstall --orphans --json > "$TMP/orphans-dry.json"
[ -f "$HD/Library/Caches/orphanapp/blob" ] || fail "orphan dry-run removed data"
"$BIN" uninstall --orphans --yes --json > "$TMP/orphans-real.json"
printf 'm 1\nd\nq\n' | "$BIN" analyze "$HD/tree" --interactive > "$TMP/mark-delete.txt"
python3 - "$TMP" "$HD" <<'PY'
import json, os, sys
tmp, home = sys.argv[1], sys.argv[2]
st = json.load(open(os.path.join(tmp, "status-w3.json")))
assert any(e["name"] == "demo.desktop" for e in st["startup_apps"]), st["startup_apps"]
assert any(e["name"] == "demo.service" for e in st["services"]), st["services"]
assert isinstance(st["processes"], list) and "process_count" in st
od = json.load(open(os.path.join(tmp, "orphans-dry.json")))
planned = [i["path"] for i in od["items"] if i["status"] == "planned"]
assert any(p.endswith("orphanapp") for p in planned), planned
assert any(p.endswith("com.orphan.app.plist") for p in planned), planned
assert not any("com.example.app" in p for p in planned), planned
orun = json.load(open(os.path.join(tmp, "orphans-real.json")))
assert any(i["status"] == "removed" and i["path"].endswith("orphanapp") for i in orun["items"]), orun
assert not os.path.exists(os.path.join(home, "Library/Caches/orphanapp")), "orphan not removed"
assert os.path.exists(os.path.join(home, "Library/Application Support/com.example.app/keep.bin")), "known app data removed"
assert not os.path.exists(os.path.join(home, "tree/victim.bin")), "interactive mark-delete did not remove"
PY
# 12. scheduled cleanup (UX + AX): config, plan/apply, OS entries, dry-run and budget
SH="$TMP/home-schedule"
export DIALYSIS_TEST_ROOT="$SH"
export DIALYSIS_STATE_DIR="$TMP/state-schedule"
mkdir -p "$SH/.cache/thumbnails"
for n in a b c; do head -c 4096 /dev/zero > "$SH/.cache/thumbnails/$n.png"; done

"$BIN" schedule add nightly --when "daily 03:30" --categories cache.user --max-bytes 4096 --json > "$TMP/sched-add.json"
"$BIN" schedule list --json > "$TMP/sched-list.json"
"$BIN" schedule emit --cron > "$TMP/sched-cron.txt"
"$BIN" schedule status --json > "$TMP/sched-status.json"
if [ -f "$SH/.config/systemd/user/dialysis-schedule-nightly.timer" ]; then cp "$SH/.config/systemd/user/dialysis-schedule-nightly.timer" "$TMP/sched-timer.txt"; fi
"$BIN" schedule run-now nightly --json > "$TMP/sched-dry.json"
ls "$SH/.cache/thumbnails" | sort > "$TMP/sched-after-dry.txt"
set +e
"$BIN" schedule add liveone --when "hourly" --categories cache.user --live --json > "$TMP/sched-live-no-yes.json"
live_no_yes=$?
set -e
[ "$live_no_yes" = "3" ] || fail "schedule add --live without --yes exit $live_no_yes (want 3)"
"$BIN" schedule edit nightly --live --json > "$TMP/sched-edit.json"
"$BIN" schedule run nightly --scheduled --json > "$TMP/sched-live.json"
"$BIN" schedule logs --json > "$TMP/sched-logs.json"
printf '[[rule]]\nname = "nightly"\nwhen = "daily 03:30"\ncategories = ["cache.user"]\ndry_run = false\nmax_bytes = 4096\n[[rule]]\nname = "weekly"\nwhen = "weekly sun 04:00"\ncategories = ["cache.user"]\ndry_run = true\nmax_bytes = 1024\n' > "$TMP/sched-proposal.toml"
"$BIN" schedule plan --from "$TMP/sched-proposal.toml" --json > "$TMP/sched-plan.json"
set +e
"$BIN" schedule apply --from "$TMP/sched-proposal.toml" --json > "$TMP/sched-apply-no-yes.json"
apply_no_yes=$?
set -e
[ "$apply_no_yes" = "3" ] || fail "schedule apply without --yes exit $apply_no_yes (want 3)"
"$BIN" schedule apply --from "$TMP/sched-proposal.toml" --yes --json > "$TMP/sched-apply.json"
"$BIN" schedule list --json > "$TMP/sched-list2.json"
"$BIN" agent-doc > "$TMP/agent-doc.txt"
"$BIN" schedule uninstall --purge --json > "$TMP/sched-uninstall.json"
python3 - "$TMP" "$SH" <<'PY'
import json, os, sys
tmp, home = sys.argv[1], sys.argv[2]
def load(name): return json.load(open(os.path.join(tmp, name)))
add = load("sched-add.json")
assert add["command"] == "schedule.add" and add["rule"]["dry_run"] is True, add
assert any(p.endswith("dialysis-schedule-nightly.timer") for p in add["installed"]) or add["installed"] == [], add
lst = load("sched-list.json")
assert lst["count"] == 1 and lst["rules"][0]["cron"] == "30 3 * * *", lst
assert lst["rules"][0]["next_run"], lst
cron = open(os.path.join(tmp, "sched-cron.txt")).read()
assert "30 3 * * *" in cron and "schedule run nightly --scheduled --no-color" in cron, cron
status = load("sched-status.json")
assert status["backend"] in ("systemd", "launchd", "schtasks"), status
timer_path = os.path.join(home, ".config/systemd/user/dialysis-schedule-nightly.timer")
if status["backend"] == "systemd":
    assert len(status["installed"]) == 2, status
    timer = open(os.path.join(tmp, "sched-timer.txt")).read()
    assert "Persistent=true" in timer and "RandomizedDelaySec=" in timer, timer
    assert "OnCalendar=*-*-* 03:30:00" in timer, timer
dry = load("sched-dry.json")
assert dry["dry_run"] is True and dry["freed_bytes"] == 0 and dry["planned_bytes"] == 4096, dry
assert dry["budget_skipped"] == 2 and dry["exit_code"] == 0, dry
after_dry = open(os.path.join(tmp, "sched-after-dry.txt")).read().split()
assert after_dry == ["a.png", "b.png", "c.png"], after_dry
edited = load("sched-edit.json")
assert edited["rule"]["dry_run"] is False, edited
live = load("sched-live.json")
assert live["dry_run"] is False and live["freed_bytes"] == 4096 and live["budget_skipped"] == 2, live
remaining = sorted(os.listdir(os.path.join(home, ".cache/thumbnails")))
assert len(remaining) == 2, remaining
logs = load("sched-logs.json")
assert logs["count"] == 2 and all(e["schedule_run_id"] for e in logs["entries"]), logs
plan = load("sched-plan.json")
assert plan["write"] is False and plan["ok"] is True, plan
actions = {d["name"]: d["action"] for d in plan["diff"]}
assert actions.get("weekly") == "add", plan
cfg_before = open(os.path.join(home, ".config/dialysis/schedule.toml")).read()
assert "weekly" not in cfg_before, "plan wrote config"
applied = load("sched-apply.json")
assert applied["write"] is True and "weekly" in applied["applied"], applied
lst2 = load("sched-list2.json")
assert lst2["count"] == 2, lst2
doc = open(os.path.join(tmp, "agent-doc.txt")).read()
assert "Safety caps" in doc and "plan --from" in doc and "max_bytes" in doc, doc[:200]
un = load("sched-uninstall.json")
assert un["purge"] is True and un["removed_rules"] == 2, un
after = open(os.path.join(home, ".config/dialysis/schedule.toml")).read()
assert "[[rule]]" not in after, after
if status["backend"] == "systemd":
    assert not os.path.exists(timer_path)
PY

# Unwritable state dir fails closed before deleting anything
NOSTATE_HOME="$TMP/nostate-home"
NOSTATE_FILE="$NOSTATE_HOME/.npm/_cacache/blob"
mkdir -p "$(dirname "$NOSTATE_FILE")"
printf 'x' > "$NOSTATE_FILE"
set +e
DIALYSIS_TEST_ROOT="$NOSTATE_HOME" DIALYSIS_STATE_DIR=/dev/null/nope "$BIN" clean --yes --json --only cache.devtools > "$TMP/nostate.json" 2> "$TMP/nostate.err"
nostate_code=$?
set -e
[ "$nostate_code" = "1" ] || fail "unwritable state dir clean exit $nostate_code (want 1)"
[ -f "$NOSTATE_FILE" ] || fail "unwritable state dir clean deleted files"
grep -q "not writable" "$TMP/nostate.json" || fail "unwritable state dir clean did not explain refusal"

# Two concurrent cleans treat lost-race removals as benign, not safety refusals
RACE_HOME="$TMP/race-home"
RACE_STATE="$TMP/race-state"
python3 - "$RACE_HOME" <<'PYRACE'
import os, sys
root = os.path.join(sys.argv[1], ".npm/_cacache")
os.makedirs(root)
for i in range(800):
    with open(os.path.join(root, f"f{i}.bin"), "wb") as f:
        f.write(b"xxxxxxxx")
PYRACE
set +e
DIALYSIS_TEST_ROOT="$RACE_HOME" DIALYSIS_STATE_DIR="$RACE_STATE" "$BIN" clean --only cache.devtools --yes --json > "$TMP/race1.json" 2> "$TMP/race1.err" &
race_p1=$!
DIALYSIS_TEST_ROOT="$RACE_HOME" DIALYSIS_STATE_DIR="$RACE_STATE" "$BIN" clean --only cache.devtools --yes --json > "$TMP/race2.json" 2> "$TMP/race2.err" &
race_p2=$!
wait "$race_p1"; race_c1=$?
wait "$race_p2"; race_c2=$?
set -e
[ "$race_c1" = "0" ] || fail "concurrent clean 1 exit $race_c1 (want 0)"
[ "$race_c2" = "0" ] || fail "concurrent clean 2 exit $race_c2 (want 0)"
python3 - "$TMP/race1.json" "$TMP/race2.json" "$RACE_STATE" <<'PYRACE'
import json, os, sys
total = 0
for path in sys.argv[1:3]:
    d = json.load(open(path))
    refused = [i for i in d["items"] if i["status"] == "refused"]
    assert not refused, refused[:3]
    for i in d["items"]:
        assert i["status"] in ("removed", "skipped"), i
        if i["status"] == "skipped":
            assert i["reason"] == "already gone", i
        if i["status"] == "removed":
            total += 1
assert total == 800, total
lines = open(os.path.join(sys.argv[3], "history.jsonl")).read().strip().splitlines()
assert len(lines) == 800, len(lines)
PYRACE

# 12b. concurrent schedule add calls are serialized on the config lock
SC="$TMP/home-schedule-race"
export DIALYSIS_TEST_ROOT="$SC"
export DIALYSIS_STATE_DIR="$TMP/state-schedule-race"
mkdir -p "$SC"
race_pids=""
for i in $(seq 1 20); do
  "$BIN" schedule add "r$i" --when hourly --no-install --json > "$TMP/sched-race-$i.json" &
  race_pids="$race_pids $!"
done
race_failed=0
for p in $race_pids; do
  wait "$p" || race_failed=1
done
[ "$race_failed" = "0" ] || fail "concurrent schedule add failed"
"$BIN" schedule list --json > "$TMP/sched-race-list.json"
python3 - "$TMP" <<'PY'
import json, os, sys
tmp = sys.argv[1]
lst = json.load(open(os.path.join(tmp, "sched-race-list.json")))
assert lst["count"] == 20, lst["count"]
PY

# 13. undo journal: Trash-routed removals are recorded and restorable
UNDO_HOME="$TMP/home-undo"
UNDO_STATE="$TMP/state-undo"
python3 - "$UNDO_HOME" <<'PYUNDO'
import os, sys
home = sys.argv[1]
def write(rel, data):
    p = os.path.join(home, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(data.encode() if isinstance(data, str) else data)
plist = "<plist><dict><key>CFBundleIdentifier</key><string>com.example.%s</string><key>CFBundleExecutable</key><string>%s</string></dict></plist>"
write("Applications/Demo.app/Contents/Info.plist", plist % ("demo", "Demo"))
write("Applications/Demo.app/Contents/MacOS/Demo", "#!/bin/sh\n")
write("Applications/Other.app/Contents/Info.plist", plist % ("other", "Other"))
PYUNDO
export DIALYSIS_TEST_ROOT="$UNDO_HOME"
export DIALYSIS_STATE_DIR="$UNDO_STATE"
"$BIN" uninstall Demo --yes --json > "$TMP/undo-uninstall.json" || fail "undo fixture uninstall failed"
[ ! -e "$UNDO_HOME/Applications/Demo.app" ] || fail "uninstall left the demo app bundle"
[ -f "$UNDO_STATE/undo.jsonl" ] || fail "uninstall did not write the undo journal"
"$BIN" undo --json > "$TMP/undo-list.json" || fail "dialysis undo list failed"
python3 - "$TMP/undo-list.json" "$UNDO_STATE" "$UNDO_HOME" <<'PYLIST'
import json, os, sys
d = json.load(open(sys.argv[1]))
assert d["command"] == "undo" and d["restored"] == 0 and d["failed"] == 0, d
assert len(d["items"]) == 1, d["items"]
it = d["items"][0]
assert it["status"] == "available", it
assert it["id"].startswith("undo-"), it
assert it["path"] == os.path.join(sys.argv[3], "Applications/Demo.app"), it
assert it["trash_path"].startswith(os.path.join(sys.argv[3], ".local/share/Trash/files")), it
rows = [json.loads(l) for l in open(os.path.join(sys.argv[2], "undo.jsonl")) if l.strip()]
assert len(rows) == 1 and rows[0]["schema_version"] == 1, rows
assert rows[0]["path"] == it["path"] and rows[0]["trash_path"] == it["trash_path"] and rows[0]["ts"], rows
PYLIST
UN_ID="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["items"][0]["id"])' "$TMP/undo-list.json")"
UN_TRASH="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["items"][0]["trash_path"])' "$TMP/undo-list.json")"
"$BIN" undo --id "$UN_ID" --dry-run --json > "$TMP/undo-dry.json" || fail "dialysis undo --dry-run"
python3 - "$TMP/undo-dry.json" "$UNDO_HOME" <<'PYDRY'
import json, os, sys
d = json.load(open(sys.argv[1]))
assert d["dry_run"] is True and d["restored"] == 0 and d["failed"] == 0, d
assert d["items"][0]["status"] == "dry-run", d["items"]
assert not os.path.exists(os.path.join(sys.argv[2], "Applications/Demo.app")), "dry-run restored the app"
PYDRY
[ -e "$UN_TRASH" ] || fail "dry-run removed the trash copy"
"$BIN" undo --id "$UN_ID" --json > "$TMP/undo-real.json" || fail "dialysis undo --id failed"
python3 - "$TMP/undo-real.json" "$UNDO_HOME" "$UN_TRASH" <<'PYREAL'
import json, os, sys
d = json.load(open(sys.argv[1]))
assert d["restored"] == 1 and d["refused"] == 0 and d["failed"] == 0, d
assert d["items"][0]["status"] == "restored", d["items"]
app = os.path.join(sys.argv[2], "Applications/Demo.app")
assert os.path.isfile(os.path.join(app, "Contents/Info.plist")), "app bundle not restored"
assert not os.path.exists(sys.argv[3]), "trash copy still present after restore"
info = os.path.join(sys.argv[2], ".local/share/Trash/info/Demo.app.trashinfo")
assert not os.path.exists(info), "trashinfo sidecar still present after restore"
PYREAL
set +e
"$BIN" undo --id "$UN_ID" --json > "$TMP/undo-again.json"; code=$?
set -e
[ "$code" = "3" ] || fail "already restored undo exit $code (want 3)"
python3 - "$TMP/undo-again.json" <<'PYAGAIN'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["refused"] == 1 and d["restored"] == 0, d
assert d["items"][0]["reason"] == "already restored", d["items"]
PYAGAIN
set +e
"$BIN" undo --id undo-does-not-exist --json > "$TMP/undo-unknown.json"; code=$?
set -e
[ "$code" = "1" ] || fail "unknown undo id exit $code (want 1)"
grep -q "unknown undo id" "$TMP/undo-unknown.json" || fail "unknown undo id reason missing"

# refuses when the destination exists and keeps both copies untouched
"$BIN" uninstall Other --yes --json > "$TMP/undo-uninstall2.json" || fail "undo conflict fixture uninstall failed"
"$BIN" undo --json > "$TMP/undo-list2.json" || fail "undo list after second removal"
OTHER_ID="$(python3 - "$TMP/undo-list2.json" <<'PYOTHER'
import json, sys
d = json.load(open(sys.argv[1]))
pick = [i for i in d["items"] if i["status"] == "available" and i["path"].endswith("Other.app")]
assert pick, d["items"]
print(pick[0]["id"])
PYOTHER
)"
OTHER_TRASH="$(python3 - "$TMP/undo-list2.json" <<'PYOTHER2'
import json, sys
d = json.load(open(sys.argv[1]))
pick = [i for i in d["items"] if i["status"] == "available" and i["path"].endswith("Other.app")]
print(pick[0]["trash_path"])
PYOTHER2
)"
mkdir -p "$UNDO_HOME/Applications/Other.app/Contents"
printf 'replacement' > "$UNDO_HOME/Applications/Other.app/Contents/marker.txt"
set +e
"$BIN" undo --id "$OTHER_ID" --json > "$TMP/undo-conflict.json"; code=$?
set -e
[ "$code" = "3" ] || fail "destination-exists undo exit $code (want 3)"
python3 - "$TMP/undo-conflict.json" "$UNDO_HOME" "$OTHER_TRASH" <<'PYCONFLICT'
import json, os, sys
d = json.load(open(sys.argv[1]))
assert d["refused"] == 1 and d["restored"] == 0, d
assert d["items"][0]["reason"] == "destination exists", d["items"]
marker = os.path.join(sys.argv[2], "Applications/Other.app/Contents/marker.txt")
assert os.path.isfile(marker), "refused restore overwrote the destination"
assert os.path.exists(sys.argv[3]), "refused restore lost the trash copy"
PYCONFLICT

# empty journal lists cleanly; unreadable journal fails closed
EMPTY_HOME="$TMP/home-undo-empty"
mkdir -p "$EMPTY_HOME"
DIALYSIS_TEST_ROOT="$EMPTY_HOME" DIALYSIS_STATE_DIR="$TMP/state-undo-empty" "$BIN" undo --json > "$TMP/undo-empty.json" || fail "empty undo journal list failed"
python3 - "$TMP/undo-empty.json" <<'PYEMPTY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["items"] == [] and d["failed"] == 0, d
PYEMPTY
CORRUPT_HOME="$TMP/home-undo-corrupt"
CORRUPT_STATE="$TMP/state-undo-corrupt"
mkdir -p "$CORRUPT_HOME" "$CORRUPT_STATE"
printf 'not-json\n' > "$CORRUPT_STATE/undo.jsonl"
set +e
DIALYSIS_TEST_ROOT="$CORRUPT_HOME" DIALYSIS_STATE_DIR="$CORRUPT_STATE" "$BIN" undo --json > "$TMP/undo-corrupt.json"; code=$?
set -e
[ "$code" = "1" ] || fail "corrupt undo journal exit $code (want 1)"
[ "$(cat "$CORRUPT_STATE/undo.jsonl")" = "not-json" ] || fail "corrupt undo journal was overwritten"

# an unwritable undo journal rolls the Trash move back (fail closed)
BAD_HOME="$TMP/home-undo-badstate"
BAD_STATE="$TMP/undo-bad-state-file"
python3 - "$BAD_HOME" <<'PYBAD'
import os, sys
home = sys.argv[1]
p = os.path.join(home, "Applications/Bad.app/Contents/Info.plist")
os.makedirs(os.path.dirname(p), exist_ok=True)
open(p, "w").write("<plist><dict><key>CFBundleIdentifier</key><string>com.example.bad</string><key>CFBundleExecutable</key><string>Bad</string></dict></plist>")
PYBAD
printf 'not a directory' > "$BAD_STATE"
set +e
DIALYSIS_TEST_ROOT="$BAD_HOME" DIALYSIS_STATE_DIR="$BAD_STATE" "$BIN" uninstall Bad --yes --json > "$TMP/undo-bad.json" 2> "$TMP/undo-bad.err"
bad_code=$?
set -e
[ "$bad_code" = "3" ] || fail "unwritable undo journal uninstall exit $bad_code (want 3)"
[ -f "$BAD_HOME/Applications/Bad.app/Contents/Info.plist" ] || fail "unwritable undo journal did not roll back the Trash move"
grep -q "cannot record undo entry" "$TMP/undo-bad.json" || fail "unwritable undo journal refusal reason missing"

echo "e2e: PASS"
