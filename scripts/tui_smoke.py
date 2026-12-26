#!/usr/bin/env python3
"""Drive the dialysis TUI under a real PTY: render, toggle selection, review,
confirm a dry run, and verify the dry run deleted nothing."""
import os, pty, select, sys, time

bin_path, home, state = sys.argv[1], sys.argv[2], sys.argv[3]
env = dict(os.environ)
env.update({"DIALYSIS_TEST_ROOT": home, "DIALYSIS_STATE_DIR": state, "NO_COLOR": "1", "TERM": "xterm-256color"})
pid, fd = pty.fork()
if pid == 0:
    os.execve(bin_path, [bin_path], env)

out = b""
def pump(duration):
    global out
    end = time.time() + duration
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.1)
        if r:
            try:
                chunk = os.read(fd, 65536)
            except OSError:
                break
            if not chunk:
                break
            out += chunk

def wait_for(marker, timeout):
    deadline = time.time() + timeout
    while marker not in out and time.time() < deadline:
        pump(0.2)
    return marker in out

if not wait_for(b"Dialysis", 10.0):
    os.kill(pid, 9)
    print("tui_smoke: no TUI frame rendered", file=sys.stderr)
    sys.exit(1)
if b"\x1b[?1049h" not in out:
    os.kill(pid, 9)
    print("tui_smoke: alternate screen not entered", file=sys.stderr)
    sys.exit(1)
import re
plain = re.sub(rb"\x1b\[[0-9;?]*[ -/]*[@-~]", b"", out).decode("utf-8", "ignore")
if "[✓] cache.user" not in plain:
    os.kill(pid, 9)
    print("tui_smoke: tier-1 cache.user is not preselected", file=sys.stderr)
    sys.exit(1)
if "[ ] cache.ai_versions" not in plain or "opt-in (tier B)" not in plain:
    os.kill(pid, 9)
    print("tui_smoke: tier-2 cache.ai_versions must start unchecked and be labelled opt-in", file=sys.stderr)
    sys.exit(1)

# a = clear selection, space = select cache.user, enter = review, y = confirm dry run
for key in [b"a", b" ", b"\r", b"y"]:
    os.write(fd, key)
    pump(0.4)

deadline = time.time() + 5
status = None
while time.time() < deadline:
    pump(0.2)
    done, st = os.waitpid(pid, os.WNOHANG)
    if done == pid:
        status = st
        break
if status is None:
    os.kill(pid, 9)
    print("tui_smoke: TUI did not exit after confirm", file=sys.stderr)
    sys.exit(1)
code = os.waitstatus_to_exitcode(status)
if code != 0:
    print(f"tui_smoke: exit {code}", file=sys.stderr)
    sys.exit(1)
if b"dry run" not in out:
    print("tui_smoke: expected clean dry-run report after confirm", file=sys.stderr)
    sys.exit(1)
if not os.path.exists(os.path.join(home, ".cache/thumbnails/a.png")):
    print("tui_smoke: dry run deleted a file", file=sys.stderr)
    sys.exit(1)
print("tui_smoke: PASS")
