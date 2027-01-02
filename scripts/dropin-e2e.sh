#!/usr/bin/env bash
# Drop-in readiness e2e: installs the built binary through install.sh into a
# throwaway prefix, asserts the mo/mole/bleachbit aliases dispatch, and drives
# the mole, BleachBit and Czkawka-compatible find surfaces against a fixture
# home. Nothing outside the temp directory is touched.
#   DIALYSIS_BIN=./dialysis ./scripts/dropin-e2e.sh
#   DIALYSIS_BIN=./dialysis.exe ./scripts/dropin-e2e.sh --wine
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODE="native"
case "${1:-}" in
  "") ;;
  --wine) MODE="wine" ;;
  *) echo "dropin-e2e: unknown argument: $1 (use --wine for a Windows binary under Wine)" >&2; exit 2 ;;
esac

TMP="$(mktemp -d "${TMPDIR:-/tmp}/dialysis-dropin.XXXXXX")"
cleanup() {
  if [ "$MODE" = "wine" ]; then wineserver -w >/dev/null 2>&1 || true; fi
  rm -rf "$TMP"
}
trap cleanup EXIT

fail() { echo "dropin-e2e FAIL: $*" >&2; exit 1; }
step() { echo "dropin-e2e: $*"; }

BIN="${DIALYSIS_BIN:-}"
if [ "$MODE" = "wine" ]; then
  if [ -z "$BIN" ]; then
    command -v blood >/dev/null 2>&1 || fail "blood not found and DIALYSIS_BIN not set"
    BIN="$TMP/dialysis.exe"
    (cd "$ROOT" && blood build --target windows-x64 -o "$BIN" >/dev/null)
  fi
  [ -f "$BIN" ] || fail "binary not found: $BIN"
  command -v wine >/dev/null 2>&1 || fail "wine not installed"
else
  BIN="${BIN:-$TMP/dialysis}"
  if [ -z "${DIALYSIS_BIN:-}" ]; then
    command -v blood >/dev/null 2>&1 || fail "blood not found and DIALYSIS_BIN not set"
    (cd "$ROOT" && blood build -o "$BIN" >/dev/null)
  fi
  [ -x "$BIN" ] || fail "binary not executable: $BIN"
fi

expect_exit() {
  local want="$1" desc="$2"
  shift 3
  set +e
  "$@" > "$TMP/last.out" 2> "$TMP/last.err" </dev/null
  local code=$?
  set -e
  [ "$code" = "$want" ] || fail "$desc: exit $code (want $want): $(head -c 300 "$TMP/last.err" | tr '\n' ' ')"
}

wdir() { echo "$1"; }

# ---------------------------------------------------------------------------
# 1. Install / alias plumbing
# ---------------------------------------------------------------------------
if [ "$MODE" = "native" ]; then
  step "install.sh into a temp prefix"
  OS_RAW="$(uname -s)"
  ARCH_RAW="$(uname -m)"
  case "$OS_RAW" in Linux) OS=linux ;; Darwin) OS=macos ;; *) fail "unsupported OS $OS_RAW" ;; esac
  case "$ARCH_RAW" in x86_64|amd64) ARCH=x64 ;; aarch64|arm64) ARCH=arm64 ;; *) fail "unsupported arch $ARCH_RAW" ;; esac
  ASSET="dialysis-${OS}-${ARCH}.tar.gz"
  REL="$TMP/release"
  mkdir -p "$REL/stage"
  cp "$BIN" "$REL/stage/dialysis"
  chmod 755 "$REL/stage/dialysis"
  tar -czf "$REL/$ASSET" -C "$REL/stage" dialysis
  (cd "$REL" && sha256sum "$ASSET" > SHA256SUMS.txt)
  FAKEBIN="$TMP/fakebin"
  mkdir -p "$FAKEBIN"
  cat > "$FAKEBIN/curl" <<'SH'
#!/bin/sh
out=""; url=""
while [ $# -gt 0 ]; do
  case "$1" in
    -o) out="$2"; shift 2 ;;
    -*) shift ;;
    *) url="$1"; shift ;;
  esac
done
src="$DROPIN_RELEASE_DIR/${url##*/}"
[ -f "$src" ] || { echo "curl: (22) The requested URL returned error: 404: $url" >&2; exit 22; }
cp "$src" "$out"
SH
  chmod +x "$FAKEBIN/curl"

  sh "$ROOT/install.sh" --help > "$TMP/install-help.out" || fail "install.sh --help exit"
  grep -q -- "--prefix" "$TMP/install-help.out" || fail "install.sh --help missing --prefix"
  grep -q -- "--no-verify" "$TMP/install-help.out" || fail "install.sh --help missing --no-verify"
  grep -q -- "--uninstall" "$TMP/install-help.out" || fail "install.sh --help missing --uninstall"
  expect_exit 2 "install.sh unknown option" -- sh "$ROOT/install.sh" --bogus
  REL_NOSUM="$TMP/release-nosum"
  mkdir -p "$REL_NOSUM"
  cp "$REL/$ASSET" "$REL_NOSUM/$ASSET"
  expect_exit 1 "install.sh fails closed without SHA256SUMS.txt" -- env DROPIN_RELEASE_DIR="$REL_NOSUM" PATH="$FAKEBIN:$PATH" sh "$ROOT/install.sh" --prefix "$TMP/prefix-nosum"
  expect_exit 0 "install.sh --no-verify skips a missing SHA256SUMS.txt" -- env DROPIN_RELEASE_DIR="$REL_NOSUM" PATH="$FAKEBIN:$PATH" sh "$ROOT/install.sh" --prefix "$TMP/prefix-noverify" --no-verify

  PREFIX="$TMP/prefix"
  DROPIN_RELEASE_DIR="$REL" PATH="$FAKEBIN:$PATH" sh "$ROOT/install.sh" --prefix "$PREFIX" \
    > "$TMP/install.log" 2> "$TMP/install.err" || fail "install.sh failed: $(head -c 400 "$TMP/install.err")"
  grep -q "Installed dialysis to $PREFIX/dialysis" "$TMP/install.log" || fail "install.sh install message"
  grep -q "Aliases: $PREFIX/mo, $PREFIX/mole, $PREFIX/bleachbit" "$TMP/install.log" || fail "install.sh alias message"
  [ -x "$PREFIX/dialysis" ] || fail "dialysis not installed"
  for a in mo mole bleachbit; do
    [ -f "$PREFIX/$a" ] || fail "alias $a is not a regular file in $PREFIX"
    [ ! -L "$PREFIX/$a" ] || fail "alias $a is a symlink in $PREFIX"
    [ -x "$PREFIX/$a" ] || fail "alias $a is not executable in $PREFIX"
    cmp -s "$PREFIX/dialysis" "$PREFIX/$a" || fail "alias $a is not byte-identical to dialysis in $PREFIX"
  done
  step "install.sh --uninstall removes the alias copies it installed"
  sh "$ROOT/install.sh" --uninstall --prefix "$PREFIX" > "$TMP/uninstall.log" 2>&1 || fail "install.sh --uninstall failed"
  for a in mo mole bleachbit; do
    [ ! -e "$PREFIX/$a" ] || fail "install.sh --uninstall left alias $a in $PREFIX"
  done
  [ ! -e "$PREFIX/dialysis" ] || fail "install.sh --uninstall left dialysis in $PREFIX"
  step "install.sh --uninstall keeps a foreign alias file"
  DROPIN_RELEASE_DIR="$REL" PATH="$FAKEBIN:$PATH" sh "$ROOT/install.sh" --prefix "$PREFIX" \
    > "$TMP/install.log" 2> "$TMP/install.err" || fail "install.sh reinstall failed: $(head -c 400 "$TMP/install.err")"
  printf 'not dialysis' > "$PREFIX/bleachbit"
  sh "$ROOT/install.sh" --uninstall --prefix "$PREFIX" > "$TMP/uninstall-guard.log" 2>&1 || fail "install.sh --uninstall guard run failed"
  [ -f "$PREFIX/bleachbit" ] || fail "install.sh --uninstall deleted a foreign bleachbit file"
  [ ! -e "$PREFIX/mo" ] && [ ! -e "$PREFIX/mole" ] || fail "install.sh --uninstall left alias copies behind"
  DROPIN_RELEASE_DIR="$REL" PATH="$FAKEBIN:$PATH" sh "$ROOT/install.sh" --prefix "$PREFIX" \
    > "$TMP/install.log" 2> "$TMP/install.err" || fail "install.sh final reinstall failed: $(head -c 400 "$TMP/install.err")"
  for a in mo mole bleachbit; do
    [ -f "$PREFIX/$a" ] && [ ! -L "$PREFIX/$a" ] && cmp -s "$PREFIX/dialysis" "$PREFIX/$a" || fail "reinstalled alias $a is not a copy of dialysis"
  done
  MO_CMD=("$PREFIX/mo")
  MOLE_CMD=("$PREFIX/mole")
  BB_CMD=("$PREFIX/bleachbit")
  DIA_CMD=("$PREFIX/dialysis")
else
  step "wine prefix and alias copies"
  export WINEPREFIX="$TMP/wine" WINEARCH=win64 WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="
  wineboot -u >/dev/null 2>&1 || true
  wineserver -w >/dev/null 2>&1 || true
  win_env() { wine cmd /c "echo %$1%" </dev/null 2>/dev/null | tr -d '\r' | grep -v '^$' | tail -n 1; }
  win_unix() { winepath -u "$1" 2>/dev/null | head -n 1; }
  wdir() { winepath -w "$1"; }
  WINPROFILE="$(win_env USERPROFILE)"
  WINLOCAL="$(win_env LOCALAPPDATA)"
  WINAPPDATA="$(win_env APPDATA)"
  WINTEMP="$(win_env TEMP)"
  [ -n "$WINPROFILE" ] && [ -n "$WINLOCAL" ] && [ -n "$WINAPPDATA" ] && [ -n "$WINTEMP" ] || fail "cannot query Wine profile paths"
  HOME_FS="$(readlink -f "$(win_unix "$WINPROFILE")")"
  TEMP_FS="$(readlink -f "$(win_unix "$WINTEMP")")"

  step "windows release zip ships alias copies"
  WINZIP="$TMP/winzip"
  mkdir -p "$WINZIP"
  bash "$ROOT/scripts/package-windows-zip.sh" "$BIN" "$TMP/dialysis-windows-x64.zip" > "$TMP/winzip.log"
  python3 - "$TMP/dialysis-windows-x64.zip" "$WINZIP" "$BIN" <<'PY'
import sys, zipfile
z = zipfile.ZipFile(sys.argv[1])
names = set(z.namelist())
want = {"dialysis.exe", "mo.exe", "mole.exe", "bleachbit.exe"}
assert names == want, names
data = open(sys.argv[3], "rb").read()
for n in sorted(names):
    assert z.read(n) == data, f"{n} is not a copy of dialysis.exe"
z.extractall(sys.argv[2])
PY
  chmod +x "$WINZIP"/*.exe
  python3 - "$ROOT/packaging/scoop/dialysis.json" <<'PY'
import json, sys
m = json.load(open(sys.argv[1]))
links = {b[1]: b[0] for b in m["bin"] if isinstance(b, list)}
assert links.get("dialysis") == "dialysis.exe", m["bin"]
for alias in ("mo", "mole", "bleachbit"):
    assert alias in links, m["bin"]
    assert links[alias] == f"{alias}.exe", m["bin"]
notes = " ".join(m.get("notes", [])).lower()
assert "copy-item" not in notes and "opt-in" not in notes, m.get("notes")
PY
  ALIASES="$WINZIP"
  MO_CMD=(wine "$ALIASES/mo.exe")
  MOLE_CMD=(wine "$ALIASES/mole.exe")
  BB_CMD=(wine "$ALIASES/bleachbit.exe")
  DIA_CMD=(wine "$ALIASES/dialysis.exe")
fi

# ---------------------------------------------------------------------------
# 2. Fixture home
# ---------------------------------------------------------------------------
if [ "$MODE" = "native" ]; then
  HOME_FS="$TMP/home"
  STATE_FS="$TMP/state"
  FIX_FS="$TMP/fixtures"
  TEST_HOME="$HOME_FS"
  STATE_ARG="$STATE_FS"
  TEMP_FS="$HOME_FS/tmp"
  EXPECT_OS="linux"
  [ "$OS" = "macos" ] && EXPECT_OS="macos"
  SEED_CATEGORY="trash"
else
  STATE_FS="$WINEPREFIX/drive_c/dropin/state"
  FIX_FS="$WINEPREFIX/drive_c/dropin/fixtures"
  TEST_HOME="$WINPROFILE"
  STATE_ARG='C:\dropin\state'
  EXPECT_OS="windows"
  SEED_CATEGORY="tmp.user"
fi
mkdir -p "$HOME_FS" "$STATE_FS" "$FIX_FS" "$TEMP_FS"
export DIALYSIS_TEST_ROOT="$TEST_HOME"
export DIALYSIS_STATE_DIR="$STATE_ARG"
export NO_COLOR=1

python3 - "$HOME_FS" "$FIX_FS" "$TEMP_FS" <<'PY'
import os, sys, time, zlib, struct
home, fix, temp = sys.argv[1:4]
old = time.time() - 30 * 86400
def write(base, rel, data, mtime=None):
    p = os.path.join(base, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    if isinstance(data, str):
        data = data.encode()
    with open(p, "wb") as f:
        f.write(data)
    if mtime is not None:
        os.utime(p, (mtime, mtime))
    return p
write(home, ".cache/thumbnails/a.png", b"x" * 4096)
write(home, ".cache/fontconfig/f.cache", b"f" * 2048)
write(home, ".npm/_cacache/blob", b"n" * 512)
write(home, ".config/google-chrome/Default/DawnCache/d.bin", b"b" * 128)
write(home, ".local/share/Trash/files/old.txt", b"t" * 100)
write(home, ".local/share/Trash/info/old.txt.trashinfo", b"[Trash Info]")
write(home, "Downloads/setup.exe", b"MZ" + b"x" * 100)
write(home, "Downloads/keep.txt", b"keep")
write(home, ".local/share/applications/example-app.desktop",
      "[Desktop Entry]\nName=Example App\nExec=/opt/example\n")
write(home, ".local/share/applications/keep.desktop", "[Desktop Entry]\nName=Keep\nExec=/opt/keep\n")
write(home, ".local/share/applications/firefox.desktop",
      "[Desktop Entry]\nName=Firefox\nExec=/usr/bin/firefox\n")
write(home, ".cache/example-app/cache.bin", b"y" * 500)
write(home, ".config/example-app/settings.json", b"{}")
write(home, "Projects/proj/node_modules/pkg/a.js", b"a" * 1000, old)
write(home, "Projects/proj/target/debug/bin", b"b" * 1000, old)
write(home, "Projects/proj/young/node_modules/a.js", b"d" * 100, time.time())
write(home, "Projects/proj2/node_modules/a.js", b"f" * 100, old)
write(home, "Projects/proj2/deploy_key", b"secret", old)
for rel in ["Projects/proj/node_modules/pkg", "Projects/proj/node_modules",
            "Projects/proj/target/debug", "Projects/proj/target", "Projects/proj2/node_modules"]:
    p = os.path.join(home, rel)
    os.utime(p, (old, old))
write(temp, "dropin-old.tmp", b"z" * 256, old)

write(fix, "dup-a.txt", b"same duplicate payload")
write(fix, "sub/dup-b.txt", b"same duplicate payload")
write(fix, "empty.txt", b"")
write(fix, "sub/work.tmp", b"temp")
write(fix, "node_modules/skip.tmp", b"temp")
write(fix, "big.bin", b"z" * (1024 * 1024 + 9))
write(fix, "photo_1.jpg", b"\xff\xd8\xff\xe0aaa\xff\xd9")
write(fix, "photo_2.jpg", b"\xff\xd8\xff\xe0bbb\xff\xd9")
def _png_chunk(t, d):
    return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
def _png(mode):
    w = h = 16
    rows = b""
    for y in range(h):
        row = bytearray()
        for x in range(w):
            base = (x * 25 + y * 50) % 256
            if mode == 1 and x == 3 and y == 4:
                val = (base + 80) % 256
            elif mode == 2:
                val = ((w - 1 - x) * 30 + y * 7) % 256
            else:
                val = base
            row.append(val)
        rows += b"\x00" + bytes(row)
    return (b"\x89PNG\r\n\x1a\n"
            + _png_chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 0, 0, 0, 0))
            + _png_chunk(b"IDAT", zlib.compress(rows))
            + _png_chunk(b"IEND", b""))
write(fix, "percept-a.png", _png(0))
write(fix, "percept-b.png", _png(1))
write(fix, "percept-c.png", _png(2))
write(fix, "truncated.png", _png(0)[:40])
write(fix, "mislabelled.gif", b"\xff\xd8\xff\xe0not-a-gif\xff\xd9")
write(fix, "bad name.txt", b"x")
os.makedirs(os.path.join(fix, "empty-dir"), exist_ok=True)
os.symlink("/nonexistent/target", os.path.join(fix, "broken-link"))
os.symlink(os.path.join(fix, "dup-a.txt"), os.path.join(fix, "good-link"))
PY
HOME_ARG="$(wdir "$HOME_FS")"
FIX_ARG="$(wdir "$FIX_FS")"
PROJ_ARG="$(wdir "$HOME_FS/Projects/proj")"

# ---------------------------------------------------------------------------
# 3. Alias dispatch
# ---------------------------------------------------------------------------
step "alias dispatch"
"${DIA_CMD[@]}" --version > "$TMP/version-dialysis.out" || fail "dialysis --version"
"${MO_CMD[@]}" --version > "$TMP/version-mo.out" || fail "mo --version"
"${MOLE_CMD[@]}" --version > "$TMP/version-mole.out" || fail "mole --version"
"${BB_CMD[@]}" --version > "$TMP/version-bleachbit.out" || fail "bleachbit --version"
grep -q "^dialysis " "$TMP/version-dialysis.out" || fail "dialysis --version output: $(cat "$TMP/version-dialysis.out")"
grep -q "mole " "$TMP/version-mo.out" || fail "mo --version output: $(cat "$TMP/version-mo.out")"
grep -q "mole " "$TMP/version-mole.out" || fail "mole --version output: $(cat "$TMP/version-mole.out")"
grep -q "^bleachbit " "$TMP/version-bleachbit.out" || fail "bleachbit --version output: $(cat "$TMP/version-bleachbit.out")"
[ "$(cat "$TMP/version-mo.out")" != "$(cat "$TMP/version-dialysis.out")" ] || fail "mo did not switch front-end"
"${MO_CMD[@]}" --help | grep "Mole-compatible" >/dev/null || fail "mo --help did not switch front-end"
"${MOLE_CMD[@]}" --help | grep "Mole-compatible" >/dev/null || fail "mole --help did not switch front-end"
"${BB_CMD[@]}" --help | grep "BleachBit-compatible" >/dev/null || fail "bleachbit --help did not switch front-end"
"${DIA_CMD[@]}" --help | grep -i "dialysis" >/dev/null || fail "dialysis --help"
"${MO_CMD[@]}" > "$TMP/mo-noargs.out" || fail "mo with no args should print help"
grep -q "Mole-compatible" "$TMP/mo-noargs.out" || fail "mo with no args did not print help"
DIALYSIS_FRONTEND=bleachbit "${DIA_CMD[@]}" --version | grep "^bleachbit " >/dev/null || fail "DIALYSIS_FRONTEND=bleachbit"
DIALYSIS_FRONTEND=mo "${DIA_CMD[@]}" --version | grep "mole " >/dev/null || fail "DIALYSIS_FRONTEND=mo"

# ---------------------------------------------------------------------------
# 4. mole command surface
# ---------------------------------------------------------------------------
step "mole clean/analyze/status/history"
"${MO_CMD[@]}" clean --dry-run > "$TMP/mo-clean-dry.out" || fail "mo clean --dry-run"
"${MO_CMD[@]}" clean -n > "$TMP/mo-clean-n.out" || fail "mo clean -n"
grep -q "dry run" "$TMP/mo-clean-dry.out" || fail "mo clean --dry-run did not report a dry run"
grep -q "dry run" "$TMP/mo-clean-n.out" || fail "mo clean -n did not report a dry run"
if [ "$MODE" = "native" ]; then
  grep -q "cache.user" "$TMP/mo-clean-dry.out" || fail "mo clean --dry-run listed no categories"
else
  grep -q "tmp.user" "$TMP/mo-clean-dry.out" || fail "mo clean --dry-run listed no categories"
fi
[ -f "$HOME_FS/.cache/thumbnails/a.png" ] || fail "mo clean dry run deleted files"
expect_exit 1 "mo clean without tty/--yes" -- "${MO_CMD[@]}" clean
[ -f "$HOME_FS/.cache/fontconfig/f.cache" ] || fail "mo clean deleted without confirmation"
"${MO_CMD[@]}" analyze "$FIX_ARG" --json > "$TMP/mo-analyze.json" || fail "mo analyze --json"
"${MO_CMD[@]}" analyse "$FIX_ARG" --json > "$TMP/mo-analyse.json" || fail "mo analyse --json"
python3 - "$TMP/mo-analyze.json" "$TMP/mo-analyse.json" <<'PY'
import json, sys
a = json.load(open(sys.argv[1]))
b = json.load(open(sys.argv[2]))
assert a["command"] == "analyze" and b["command"] == "analyze", (a.get("command"), b.get("command"))
assert a["total_bytes"] > 0, a
PY
"${MO_CMD[@]}" status --json > "$TMP/mo-status.json" || fail "mo status --json"
python3 - "$TMP/mo-status.json" "$EXPECT_OS" <<'PY'
import json, sys
s = json.load(open(sys.argv[1]))
assert s["command"] == "status", s.get("command")
assert s["os"] == sys.argv[2], s.get("os")
assert isinstance(s["top_consumers"], list), s
PY
expect_exit 1 "mo history --limit 0" -- "${MO_CMD[@]}" history --limit 0
expect_exit 1 "mo history --limit 201" -- "${MO_CMD[@]}" history --limit 201
expect_exit 1 "mo unknown command" -- "${MO_CMD[@]}" --bogus
"${DIA_CMD[@]}" clean --yes --only "$SEED_CATEGORY" --json > "$TMP/seed.json" || fail "seed history with native clean"
"${MO_CMD[@]}" history --json > "$TMP/mo-history.json" || fail "mo history --json"
"${MO_CMD[@]}" history --limit 1 --json > "$TMP/mo-history-1.json" || fail "mo history --limit 1"
python3 - "$TMP/mo-history.json" "$TMP/mo-history-1.json" <<'PY'
import json, sys
h = json.load(open(sys.argv[1]))
h1 = json.load(open(sys.argv[2]))
assert h["command"] == "history" and h["count"] >= 1, h
assert h1["count"] == 1 and len(h1["entries"]) == 1, h1
PY
"${MO_CMD[@]}" history --limit 1 > "$TMP/mo-history-text.out" || fail "mo history text"
grep -q "entries" "$TMP/mo-history-text.out" || fail "mo history text output"
[ -f "$STATE_FS/history.jsonl" ] || fail "mo history did not read the state dir"

if [ "$MODE" = "native" ]; then
  step "mole whitelist and ops log env"
  mkdir -p "$HOME_FS/.config/mole"
  grep -Eq 'cache\.user +2 items' "$TMP/mo-clean-dry.out" || fail "mo clean --dry-run without whitelist should plan 2 cache.user items"
  printf '# mole whitelist\n# mole_whitelist_format=2\n~/.cache/thumbnails\n' > "$HOME_FS/.config/mole/whitelist"
  "${MO_CMD[@]}" clean --dry-run > "$TMP/mo-clean-wl.out" || fail "mo clean --dry-run with whitelist"
  grep -Eq 'cache\.user +1 items' "$TMP/mo-clean-wl.out" || fail "mole whitelist was not applied"
  "${MO_CMD[@]}" clean --whitelist > "$TMP/mo-whitelist.out" || fail "mo clean --whitelist"
  grep -q "thumbnails" "$TMP/mo-whitelist.out" || fail "mo clean --whitelist did not list the entry"
  MO_DEBUG=1 "${MO_CMD[@]}" clean --dry-run > /dev/null 2> "$TMP/mo-debug.err" || fail "MO_DEBUG run"
  grep -q "mo\[debug\]" "$TMP/mo-debug.err" || fail "MO_DEBUG ignored"
  before="$(wc -l < "$STATE_FS/history.jsonl")"
  MO_NO_OPLOG=1 "${MO_CMD[@]}" clean --dry-run > /dev/null || true
  after="$(wc -l < "$STATE_FS/history.jsonl")"
  [ "$before" = "$after" ] || fail "MO_NO_OPLOG still wrote history"
fi

step "mole optimize/purge/installer/slim/uninstall/completion"
"${MO_CMD[@]}" optimize --dry-run --json > "$TMP/mo-optimize.json" || fail "mo optimize --dry-run --json"
python3 - "$TMP/mo-optimize.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["command"] == "optimize" and d["dry_run"] is True, d.get("command")
assert all(i["status"] in ("planned", "report", "skipped", "done") for i in d["items"]), d["items"]
PY
if [ "$MODE" = "native" ]; then
  mkdir -p "$TMP/fake-mole-bin"
  printf '#!/bin/sh\nexit 0\n' > "$TMP/fake-mole-bin/fc-cache"
  chmod +x "$TMP/fake-mole-bin/fc-cache"
  PATH="$TMP/fake-mole-bin:$PATH" "${MO_CMD[@]}" optimize --json > "$TMP/mo-optimize-real.json" || fail "mo optimize"
  python3 - "$TMP/mo-optimize-real.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["dry_run"] is False, d.get("dry_run")
PY
  printf '~/.cache/fontconfig\n' > "$HOME_FS/.config/mole/whitelist_optimize"
  "${MO_CMD[@]}" optimize --whitelist > "$TMP/mo-opt-whitelist.out" || fail "mo optimize --whitelist"
  grep -q "whitelist_optimize" "$TMP/mo-opt-whitelist.out" || fail "mo optimize --whitelist did not list the optimize whitelist"
  grep -q "fontconfig" "$TMP/mo-opt-whitelist.out" || fail "mo optimize --whitelist did not list the optimize entry"
fi
mkdir -p "$HOME_FS/.config/mole"
printf '~/Projects/proj\n' > "$HOME_FS/.config/mole/purge_paths"
"${MO_CMD[@]}" purge --paths > "$TMP/mo-purge-paths.out" || fail "mo purge --paths"
grep -Eq 'Projects[/\\]proj' "$TMP/mo-purge-paths.out" || fail "mo purge --paths did not list ~/.config/mole/purge_paths"
"${MO_CMD[@]}" purge "$PROJ_ARG" --dry-run --json > "$TMP/mo-purge-dry.json" || fail "mo purge --dry-run --json"
python3 - "$TMP/mo-purge-dry.json" "$HOME_FS" <<'PY'
import json, os, sys
d = json.load(open(sys.argv[1]))
assert d["command"] == "purge" and d["dry_run"] is True, d.get("command")
planned = [i for i in d["items"] if i["status"] == "planned"]
assert planned, d["items"]
assert os.path.exists(os.path.join(sys.argv[2], "Projects/proj/node_modules/pkg/a.js")), "purge dry run deleted files"
PY
"${MO_CMD[@]}" installer --dry-run --json > "$TMP/mo-installer.json" || fail "mo installer --dry-run --json"
python3 - "$TMP/mo-installer.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["command"] == "installer" and d["dry_run"] is True, d.get("command")
planned = [i["path"] for i in d["items"] if i["status"] == "planned"]
assert any(p.endswith("setup.exe") for p in planned), d["items"]
PY
"${MO_CMD[@]}" slim --json > "$TMP/mo-slim.json" || fail "mo slim --json"
python3 - "$TMP/mo-slim.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["dry_run"] is True, d.get("dry_run")
assert all(i["status"] in ("report", "skipped", "done") for i in d["items"]), d["items"]
PY
"${MO_CMD[@]}" uninstall --list > "$TMP/mo-uninstall-list.out" || fail "mo uninstall --list"
grep -q "app(s)" "$TMP/mo-uninstall-list.out" || fail "mo uninstall --list output"
if [ "$MODE" = "native" ]; then
  grep -q "example-app" "$TMP/mo-uninstall-list.out" || fail "mo uninstall --list missing the fixture app"
  UN_DISPLAY="$(sed -n 's/^  example-app\t\([^\t]*\)\t.*/\1/p' "$TMP/mo-uninstall-list.out" | head -1)"
  [ -n "$UN_DISPLAY" ] || fail "uninstall list name parse"
  "${MO_CMD[@]}" uninstall "$UN_DISPLAY" --with-data --dry-run --json > "$TMP/mo-uninstall-dry.json" || fail "mo uninstall --dry-run"
  python3 - "$TMP/mo-uninstall-dry.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["command"] == "uninstall" and d["dry_run"] is True, d.get("command")
assert any(i["path"].endswith("example-app.desktop") for i in d["items"] if i["status"] == "planned"), d["items"]
PY
  [ -d "$HOME_FS/.config/example-app" ] || fail "mo uninstall dry run removed leftovers"
fi
step "uninstall reference-list preview"
"${MO_CMD[@]}" uninstall --references > "$TMP/mo-uninstall-refs.out" || fail "mo uninstall --references"
grep -q "uninstall references (read-only preview)" "$TMP/mo-uninstall-refs.out" || fail "mo uninstall --references text header"
grep -q "nothing is removed" "$TMP/mo-uninstall-refs.out" || fail "mo uninstall --references preview note"
"${MO_CMD[@]}" uninstall --references --json > "$TMP/mo-uninstall-refs.json" || fail "mo uninstall --references --json"
"${DIA_CMD[@]}" uninstall --references --json > "$TMP/dialysis-uninstall-refs.json" || fail "dialysis uninstall --references --json"
python3 - "$TMP/mo-uninstall-refs.json" "$TMP/dialysis-uninstall-refs.json" "$MODE" "$HOME_FS" <<'PY'
import json, sys
for path in sys.argv[1:3]:
    d = json.load(open(path))
    assert d["command"] == "uninstall" and d["mode"] == "references" and d["read_only"] is True, d
    lists = {l["name"]: l for l in d["lists"]}
    assert lists["win11debloat"]["entries"] == 164, lists
    assert lists["winutil"]["entries"] == 242, lists
    assert lists["winutil-appx"]["entries"] == 34, lists
    assert all(l["license"] == "MIT" for l in d["lists"]), d["lists"]
    if sys.argv[3] == "native":
        m = [x for x in d["matches"] if x["installed_name"] == "Firefox" and x["installed_path"].endswith("/firefox.desktop") and x["installed_path"].startswith(sys.argv[4])]
        assert len(m) == 1 and m[0]["id"] == "Mozilla.Firefox" and m[0]["list"] == "winutil", d["matches"]
PY
if [ "$MODE" = "native" ]; then
  grep -q "firefox" "$TMP/mo-uninstall-refs.out" || fail "uninstall --references did not report the installed fixture app"
  [ -f "$HOME_FS/.local/share/applications/firefox.desktop" ] || fail "uninstall --references mutated fixture apps"
fi
expect_exit 1 "mo uninstall --references with app" -- "${MO_CMD[@]}" uninstall --references firefox
"${MO_CMD[@]}" completion bash | grep "mo mole" >/dev/null || fail "mo completion bash"
"${MO_CMD[@]}" completion zsh | grep "mo mole" >/dev/null || fail "mo completion zsh"
"${MO_CMD[@]}" completion fish | grep "mole" >/dev/null || fail "mo completion fish"
expect_exit 1 "mo completion unknown shell" -- "${MO_CMD[@]}" completion powershell

step "mole honest refusals"
for refusal in touchid update remove; do
  expect_exit 1 "mo $refusal refusal" -- "${MO_CMD[@]}" "$refusal"
  grep -q "not implemented" "$TMP/last.err" || fail "mo $refusal refusal message"
  grep -q "nothing was changed" "$TMP/last.err" || fail "mo $refusal refusal did not say nothing changed"
done
expect_exit 1 "mo clean --external refusal" -- "${MO_CMD[@]}" clean --external "$FIX_ARG"
grep -q "not implemented" "$TMP/last.err" || fail "mo clean --external refusal message"
[ -f "$HOME_FS/.cache/thumbnails/a.png" ] || fail "refusals changed files"

# ---------------------------------------------------------------------------
# 5. BleachBit flag surface
# ---------------------------------------------------------------------------
step "bleachbit list/preview/clean/preset/except/sysinfo"
"${BB_CMD[@]}" --list-cleaners > "$TMP/bb-list.out" || fail "bleachbit --list-cleaners"
grep -qx "firefox.cache" "$TMP/bb-list.out" || fail "bleachbit --list-cleaners missing firefox.cache"
grep -qx "system.tmp" "$TMP/bb-list.out" || fail "bleachbit --list-cleaners missing system.tmp"
"${BB_CMD[@]}" -l > "$TMP/bb-list-short.out" || fail "bleachbit -l"
diff -q "$TMP/bb-list.out" "$TMP/bb-list-short.out" >/dev/null || fail "bleachbit -l differs from --list-cleaners"
"${BB_CMD[@]}" --list-cleaners --json > "$TMP/bb-list.json" || fail "bleachbit --list-cleaners --json"
python3 - "$TMP/bb-list.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
names = [c["name"] for c in d["cleaners"]]
assert "firefox.cache" in names and "system.tmp" in names, names
PY
"${BB_CMD[@]}" --preview firefox.cache > "$TMP/bb-preview.out" || fail "bleachbit --preview firefox.cache"
grep -qi "dry run" "$TMP/bb-preview.out" || fail "bleachbit --preview did not report a dry run"
"${BB_CMD[@]}" -p firefox.cache > /dev/null || fail "bleachbit -p"
[ -f "$HOME_FS/.config/google-chrome/Default/DawnCache/d.bin" ] || fail "bleachbit --preview deleted files"
if [ "$MODE" = "native" ]; then
  "${BB_CMD[@]}" --clean google_chrome.cache --no-delete-confirmation > /dev/null || fail "bleachbit --clean"
  [ ! -f "$HOME_FS/.config/google-chrome/Default/DawnCache/d.bin" ] || fail "bleachbit --clean did not remove the Chrome cache"
  [ -f "$HOME_FS/.npm/_cacache/blob" ] || fail "google_chrome.cache removed unrelated caches"
  "${BB_CMD[@]}" --preview npm.cache --json > "$TMP/bb-npm.json" || fail "bleachbit --preview npm.cache"
  python3 - "$TMP/bb-npm.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
planned = [i for i in d["items"] if i["status"] == "dry-run"]
assert planned and all("_cacache" in i["path"] for i in planned), planned
assert [c["id"] for c in d["categories"]] == ["cache.devtools"], d["categories"]
PY
fi
"${BB_CMD[@]}" -c firefox.cache > /dev/null || fail "bleachbit -c"
"${BB_CMD[@]}" --preset --preview --json > "$TMP/bb-preset.json" || fail "bleachbit --preset --preview --json"
python3 - "$TMP/bb-preset.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["command"] == "clean" and d["dry_run"] is True, d.get("command")
assert len(d["categories"]) >= 4, d["categories"]
PY
EXCEPT_NAME="system.trash"
EXCEPT_ID="trash"
if [ "$MODE" = "wine" ]; then EXCEPT_NAME="tmp.user"; EXCEPT_ID="tmp.user"; fi
"${BB_CMD[@]}" --preview --exclude "$EXCEPT_NAME" --preset --json > "$TMP/bb-except.json" || fail "bleachbit --exclude"
"${BB_CMD[@]}" --preview --except "$EXCEPT_NAME" --preset --json > "$TMP/bb-except2.json" || fail "bleachbit --except"
python3 - "$TMP/bb-except.json" "$TMP/bb-except2.json" "$EXCEPT_ID" <<'PY'
import json, sys
for p in sys.argv[1:3]:
    d = json.load(open(p))
    ids = [c["id"] for c in d["categories"]]
    assert sys.argv[3] not in ids, ids
PY
"${BB_CMD[@]}" --all-but-warning --preview --json > "$TMP/bb-allbut.json" || fail "bleachbit --all-but-warning"
"${BB_CMD[@]}" --sysinfo --json > "$TMP/bb-sysinfo.json" || fail "bleachbit --sysinfo --json"
python3 - "$TMP/bb-sysinfo.json" "$EXPECT_OS" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["os"] == sys.argv[2], d.get("os")
assert d.get("home"), d
PY
"${BB_CMD[@]}" --sysinfo > "$TMP/bb-sysinfo.txt" || fail "bleachbit --sysinfo"
DBG_LOG="$(wdir "$TMP/bb-debug.log")"
"${BB_CMD[@]}" --debug-log "$DBG_LOG" --preview firefox.cache > /dev/null || fail "bleachbit --debug-log"
[ -f "$TMP/bb-debug.log" ] || fail "bleachbit --debug-log did not write the file"
grep -q "bleachbit-compat" "$TMP/bb-debug.log" || fail "bleachbit --debug-log content"
"${BB_CMD[@]}" -v | grep "^bleachbit " >/dev/null || fail "bleachbit -v"
if [ "$MODE" = "native" ]; then
  "${BB_CMD[@]}" --debug --preview firefox.cache > /dev/null 2> "$TMP/bb-debug.err" || fail "bleachbit --debug"
  [ -s "$TMP/bb-debug.err" ] || fail "bleachbit --debug printed nothing"
fi

step "bleachbit honest refusals and usage errors"
expect_exit 1 "bleachbit no command" -- "${BB_CMD[@]}"
grep -q "no command" "$TMP/last.err" || fail "bleachbit no-command message"
expect_exit 1 "bleachbit conflicting commands" -- "${BB_CMD[@]}" --clean --preview firefox.cache
expect_exit 1 "bleachbit unknown cleaner" -- "${BB_CMD[@]}" --clean nosuch.cleaner
expect_exit 1 "bleachbit --shred" -- "${BB_CMD[@]}" --shred firefox.cache
grep -q "not supported" "$TMP/last.err" || fail "bleachbit --shred message"
expect_exit 1 "bleachbit --overwrite" -- "${BB_CMD[@]}" --overwrite --clean firefox.cache
grep -q "not supported" "$TMP/last.err" || fail "bleachbit --overwrite message"
expect_exit 1 "bleachbit --wipe-empty-space" -- "${BB_CMD[@]}" --wipe-empty-space "$TMP"
grep -q "not supported" "$TMP/last.err" || fail "bleachbit --wipe-empty-space message"
for flag in --gui --update-winapp2 --comms-check --context-menu; do
  expect_exit 1 "bleachbit $flag" -- "${BB_CMD[@]}" "$flag"
  grep -q "not supported" "$TMP/last.err" || fail "bleachbit $flag message"
  grep -q "nothing was changed" "$TMP/last.err" || fail "bleachbit $flag did not say nothing changed"
done
[ -f "$HOME_FS/.config/google-chrome/Default/DawnCache/d.bin" ] || [ "$MODE" = "native" ] || fail "refusals changed files"
[ -f "$HOME_FS/.npm/_cacache/blob" ] || fail "refusals removed unrelated caches"
[ -f "$FIX_FS/dup-a.txt" ] || fail "BleachBit surface touched the find fixture"

# ---------------------------------------------------------------------------
# 6. Czkawka-compatible find family
# ---------------------------------------------------------------------------
step "find subcommands and flags"
"${DIA_CMD[@]}" find temp -d "$FIX_ARG" -E DEFAULT --json > "$TMP/find-temp-default.json" || fail "find temp -E DEFAULT"
for tool in dup empty-folders big disk-usage empty-files temp symlinks broken ext bad-names similar recent similar-images similar-videos same-music bad-extensions video-optimizer exif-remover; do
  "${DIA_CMD[@]}" find "$tool" -d "$FIX_ARG" --json > "$TMP/find-$tool.json" || fail "find $tool --json"
  python3 - "$TMP/find-$tool.json" "$tool" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["command"] == "find" and d["tool"] == sys.argv[2], (d.get("command"), d.get("tool"))
assert d["scan_status"] == "complete", d
PY
done
python3 - "$TMP" "$MODE" <<'PY'
import json, os, sys
tmp, mode = sys.argv[1], sys.argv[2]
def load(name):
    return json.load(open(os.path.join(tmp, name)))
def norm(p):
    return p.replace("\\", "/")
dup = load("find-dup.json")
group = [g for g in dup["groups"] if any(norm(f["path"]).endswith("/dup-a.txt") for f in g["files"])]
assert len(group) == 1 and len(group[0]["files"]) == 2, dup["groups"]
assert len(group[0]["hash"]) == 64
assert any(norm(i["path"]).endswith("/empty.txt") for i in load("find-empty-files.json")["items"])
assert any(norm(i["path"]).endswith("/empty-dir") for i in load("find-empty-folders.json")["items"])
if mode == "native":
    assert load("find-symlinks.json")["total_files"] == 2, load("find-symlinks.json")
broken = load("find-broken.json")
bpaths = [norm(i["path"]) for i in broken["items"]]
if mode == "native":
    assert any(p.endswith("/broken-link") for p in bpaths), broken
assert any(p.endswith("/truncated.png") for p in bpaths), broken
assert any(p.endswith("/mislabelled.gif") for p in bpaths), broken
assert not any(p.endswith("/percept-a.png") or p.endswith("/percept-b.png") or p.endswith("/percept-c.png") for p in bpaths), broken
simimg = load("find-similar-images.json")
pgroups = [g for g in simimg["groups"] if g["key"] == "perceptual image hash"]
assert len(pgroups) == 1, simimg
pnames = sorted(norm(i["path"]).rsplit("/", 1)[-1] for i in pgroups[0]["files"])
assert pnames == ["percept-a.png", "percept-b.png"], pnames
assert any(norm(i["path"]).endswith("/bad name.txt") for i in load("find-bad-names.json")["items"])
assert any(g["key"] == "photo.jpg" for g in load("find-similar.json")["groups"])
TEMP = load("find-temp.json")
paths = [norm(i["path"]) for i in TEMP["items"]]
assert any(p.endswith("/sub/work.tmp") for p in paths), paths
assert not any("node_modules" in norm(i["path"]) for i in load("find-temp-default.json")["items"]), load("find-temp-default.json")
big = load("find-big.json")
assert isinstance(big["items"], list), big
ext = load("find-ext.json")
assert any(g["key"] == "jpg" for g in ext["groups"]), ext
assert any(norm(i["path"]).endswith("/big.bin") for i in load("find-recent.json")["items"])
du = load("find-disk-usage.json")
assert any(i["size"] >= 1024 * 1024 for i in du["items"]), du
PY
"${DIA_CMD[@]}" find dup -d "$FIX_ARG" -s partial --json > "$TMP/find-partial.json" || fail "find dup -s partial"
"${DIA_CMD[@]}" find dup -d "$FIX_ARG" --same-basename --json > "$TMP/find-samebase.json" || fail "find dup --same-basename"
"${DIA_CMD[@]}" find big -d "$FIX_ARG" -m 1M -n 1 --json > "$TMP/find-flags.json" || fail "find big -m -n"
"${DIA_CMD[@]}" find big -d "$FIX_ARG" -m 1 -n 2 -J --json > "$TMP/find-smallest.json" || fail "find big -J"
python3 - "$TMP/find-smallest.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
sizes = [i["size"] for i in d["items"]]
assert len(sizes) == 2 and sizes[0] <= sizes[1], d
PY
"${DIA_CMD[@]}" find dup -d "$FIX_ARG" -A -T 2 --json > "$TMP/find-threads.json" || fail "find dup -A -T"
"${DIA_CMD[@]}" find dup -d "$FIX_ARG" -e "$FIX_ARG/node_modules" -E DEFAULT -E '$TRASH' --json > "$TMP/find-excl.json" || fail "find dup -e -E"
"${DIA_CMD[@]}" find ext -d "$FIX_ARG" -x jpg -P bin --json > "$TMP/find-ext-flags.json" || fail "find ext -x -P"
"${DIA_CMD[@]}" find dup -d "$FIX_ARG" -R --json > "$TMP/find-norec.json" || fail "find dup -R"
"${DIA_CMD[@]}" find temp -d "$FIX_ARG" --days 1 --depth 2 --json > "$TMP/find-temp-flags.json" || fail "find temp --depth"
FIND_OUT="$(wdir "$TMP/find-file.json")"
"${DIA_CMD[@]}" find dup -d "$FIX_ARG" -f "$FIND_OUT" --json > "$TMP/find-stdout.json" || fail "find dup -f"
python3 - "$TMP/find-file.json" "$TMP/find-stdout.json" "$TMP/find-partial.json" "$TMP/find-samebase.json" "$TMP/find-norec.json" "$TMP/find-flags.json" <<'PY'
import json, sys
a = json.load(open(sys.argv[1]))
b = json.load(open(sys.argv[2]))
assert a["tool"] == "dup" and a == b, (a, b)
partial = json.load(open(sys.argv[3]))
assert partial["total_files"] >= 2 and all(g["key"] == "size+partial+hash" for g in partial["groups"]), partial
same = json.load(open(sys.argv[4]))
assert same["total_files"] == 0, same
norec = json.load(open(sys.argv[5]))
assert norec["total_files"] == 0, norec
flags = json.load(open(sys.argv[6]))
assert [i["path"].replace("\\", "/").rsplit("/", 1)[-1] for i in flags["items"]] == ["big.bin"], flags
PY
expect_exit 1 "find -D refused" -- "${DIA_CMD[@]}" find dup -d "$FIX_ARG" -D
grep -q "read-only" "$TMP/last.err" || fail "find -D refusal message"
expect_exit 2 "find missing -d" -- "${DIA_CMD[@]}" find dup --json
expect_exit 2 "find unknown tool" -- "${DIA_CMD[@]}" find nope -d "$FIX_ARG"
grep -q "Supported tools" "$TMP/last.err" || fail "find unknown tool message"
for pair in image:similar-images music:same-music video:similar-videos; do
  alias="${pair%%:*}"; canonical="${pair##*:}"
  "${DIA_CMD[@]}" find "$alias" -d "$FIX_ARG" --json > "$TMP/find-alias-$alias.json" || fail "find czkawka alias $alias"
  python3 - "$TMP/find-alias-$alias.json" "$canonical" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d["command"] == "find" and d["tool"] == sys.argv[2], (d.get("command"), d.get("tool"))
PY
done
[ -f "$FIX_FS/dup-a.txt" ] && [ -f "$FIX_FS/sub/work.tmp" ] || fail "find deleted or mutated fixture files"
if [ "$MODE" = "native" ]; then [ -L "$FIX_FS/broken-link" ] || fail "find removed the fixture symlink"; fi
[ -f "$HOME_FS/.cache/fontconfig/f.cache" ] || fail "dry-run/refusal paths deleted fixture files"

echo "dropin-e2e: PASS"
