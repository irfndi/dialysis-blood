#!/usr/bin/env bash
# Measures the analyze walker on a generated tree: serial (--threads 1) versus
# the bounded parallel pool (default/--threads N). Fails if the JSON differs.
#
# Usage: DIALYSIS_BIN=./dialysis scripts/bench-analyze.sh [DIRS] [FILES_PER_DIR]
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BIN="${DIALYSIS_BIN:-$ROOT/dialysis}"
if [ ! -x "$BIN" ]; then
  echo "bench-analyze: missing binary at $BIN (build with blood build -o dialysis)" >&2
  exit 2
fi
DIRS="${1:-160}"
FILES="${2:-60}"
python3 - "$BIN" "$DIRS" "$FILES" <<'PY'
import json, os, statistics, subprocess, sys, tempfile, time

binary, dirs, files = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
with tempfile.TemporaryDirectory(prefix="dialysis-bench-analyze-") as root:
    for d in range(dirs):
        sub = os.path.join(root, "d%04d" % d, "nested")
        os.makedirs(sub)
        for f in range(files):
            with open(os.path.join(sub, "f%04d.bin" % f), "w") as fh:
                fh.write("x" * (256 + (d * 7 + f * 13) % 4096))

    def run(threads):
        start = time.perf_counter()
        out = subprocess.check_output([binary, "analyze", root, "--json", "--largest", "10", "--threads", str(threads)])
        return time.perf_counter() - start, out

    run(0)
    run(1)
    serial = []
    parallel = []
    serial_out = b""
    parallel_out = b""
    for _ in range(3):
        t, serial_out = run(1)
        serial.append(t)
        t, parallel_out = run(0)
        parallel.append(t)
    if serial_out != parallel_out:
        print("bench-analyze: parallel JSON differs from serial", file=sys.stderr)
        sys.exit(1)
    a = json.loads(serial_out)
    s = statistics.median(serial)
    p = statistics.median(parallel)
    print("files=%d bytes=%d serial=%.3fs parallel=%.3fs speedup=%.2fx" % (dirs * files, a["total_bytes"], s, p, s / p if p > 0 else 0.0))
PY
