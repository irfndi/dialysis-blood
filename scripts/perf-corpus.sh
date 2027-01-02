#!/usr/bin/env bash
# Generates the reproducible big-tree corpus used by scripts/perf-bench.py.
#
# Shape: ~200k files across ~10k directories (100 buckets x 100 leaf dirs),
# 20 files per leaf. Sizes mix small (1-4 KiB) with medium (32-96 KiB) and a
# few large (256 KiB) files; a fixed set of payloads is copied into several
# leaves so duplicate detection has real work to do.
#
# Usage: scripts/perf-corpus.sh [DIR] [BUCKETS] [LEAVES] [FILES_PER_LEAF]
# Default DIR: ~/.capy/work/dialysis-perf-corpus (reused when already complete).
# Layout: DIR/home/.cache/bucketNNN/leafNNN/*.bin so the same tree feeds
# analyze/find (<DIR>/home/.cache) and clean --dry-run (HOME=<DIR>/home).
set -euo pipefail

DIR="${1:-$HOME/.capy/work/dialysis-perf-corpus}"
BUCKETS="${2:-100}"
LEAVES="${3:-100}"
FILES="${4:-20}"
MARKER="$DIR/.perf-corpus-ok"

if [ -f "$MARKER" ] && [ "$(cat "$MARKER")" = "$BUCKETS/$LEAVES/$FILES" ]; then
  printf '%s\n' "$DIR"
  exit 0
fi

python3 - "$DIR" "$BUCKETS" "$LEAVES" "$FILES" <<'PY'
import hashlib, os, shutil, sys

base, buckets, leaves, files = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
if os.path.exists(base):
    shutil.rmtree(base)
root = os.path.join(base, "home", ".cache")
os.makedirs(root)

# Deterministic payload boilerplate: a repeated pseudo-random block so file
# content is stable across runs and compressible to exact sizes.
BLOCK = (b"dialysis-perf-corpus-0123456789abcdef" * 2048)  # 64 KiB

def payload(size, seed):
    head = hashlib.sha256(("dialysis-perf-%d" % seed).encode()).digest()
    if size <= len(head):
        return head[:size]
    body = (BLOCK * (size // len(BLOCK) + 1))[:size - len(head)]
    return head + body

# 256 payloads for the duplicate pool: each appears in several leaves.
dup_sizes = [1024, 4096, 16384, 65536]
dups = []
for i in range(256):
    size = dup_sizes[i % len(dup_sizes)]
    dups.append(payload(size, i))

for b in range(buckets):
    bdir = os.path.join(root, "bucket%03d" % b)
    for l in range(leaves):
        leaf = os.path.join(bdir, "leaf%03d" % l)
        os.makedirs(leaf)
        for f in range(files):
            idx = b * leaves * files + l * files + f
            if f == 0 and (l + b) % 2 == 0:
                # duplicate pool: identical content across many leaves
                data = dups[(b * 7 + l) % len(dups)]
                name = "dup%03d.bin" % ((b * 7 + l) % len(dups))
            else:
                r = idx % 100
                if r == 0:
                    size = 262144 + (idx % 5) * 4096      # large
                elif r < 15:
                    size = 32768 + (idx % 7) * 8192       # medium
                else:
                    size = 1024 + (idx * 37) % 3072       # small
                data = payload(size, idx)
                name = "f%04d.bin" % f
            with open(os.path.join(leaf, name), "wb") as fh:
                fh.write(data)

with open(os.path.join(base, ".perf-corpus-ok"), "w") as fh:
    fh.write("%d/%d/%d\n" % (buckets, leaves, files))
PY

printf '%s\n' "$DIR"
