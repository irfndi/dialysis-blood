#!/usr/bin/env bash
# Re-render README terminal screenshots from the real built binary.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/dialysis-assets.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
BIN="${DIALYSIS_BIN:-$ROOT/dialysis}"
if [ ! -x "$BIN" ]; then
  export PATH="$HOME/.blood/bin:$PATH"
  blood build -o "$BIN" >/dev/null
fi
HOME_DIR="$TMP/home"; STATE_DIR="$TMP/state"
python3 - "$HOME_DIR" <<'PY'
import os, sys
home = sys.argv[1]
def touch(rel, size):
    p = os.path.join(home, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.truncate(size)
for i in range(4): touch(f".cache/thumbnails/thumb-{i}.png", 820_000)
touch(".cache/fontconfig/9b8c.cache-8", 220_000)
touch(".cache/pip/http-v2/blob", 2_400_000)
touch(".npm/_cacache/content-v2/blob", 12_800_000)
touch(".cache/mozilla/firefox/abc123.default/cache2/entries/xyz", 1_400_000)
touch(".cache/google-chrome/Default/Cache/data_1", 4_100_000)
touch(".config/Slack/Cache/data_0", 1_200_000)
touch(".local/share/Trash/files/old-export.zip", 3_600_000)
os.makedirs(os.path.join(home, ".local/share/Trash/info"), exist_ok=True)
open(os.path.join(home, ".local/share/Trash/info/old-export.zip.trashinfo"), "w").write("[Trash Info]\nPath=/home/user/old-export.zip\nDeletionDate=2026-12-20T10:00:00\n")
PY
export DIALYSIS_TEST_ROOT="$HOME_DIR" DIALYSIS_STATE_DIR="$STATE_DIR" NO_COLOR=1
"$BIN" clean --dry-run --only cache.user cache.devtools cache.browsers cache.electron trash > "$TMP/clean.txt"
python3 scripts/render-terminal-svg.py "$TMP/clean.txt" assets/clean-dry-run.svg "dialysis clean --dry-run"
# TUI frame via tmux
TMUX_SOCK="$TMP/tmux.sock"
tmux -S "$TMUX_SOCK" new-session -d -s cap -x 94 -y 24 "env DIALYSIS_TEST_ROOT='$HOME_DIR' DIALYSIS_STATE_DIR='$STATE_DIR' NO_COLOR=1 TERM=xterm-256color '$BIN'"
sleep 1.2
tmux -S "$TMUX_SOCK" capture-pane -p -t cap > "$TMP/tui.txt" || true
tmux -S "$TMUX_SOCK" send-keys -t cap q || true
sleep 0.3
tmux -S "$TMUX_SOCK" kill-server 2>/dev/null || true
python3 scripts/render-terminal-svg.py "$TMP/tui.txt" assets/tui.svg "dialysis — interactive TUI"
