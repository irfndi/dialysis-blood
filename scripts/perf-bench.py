#!/usr/bin/env python3
"""Reproducible performance harness for the large-tree perf corpus.

The corpus layout created by scripts/perf-corpus.sh is a fake HOME with the
scanned tree at <home>/.cache (100 bucket dirs x 100 leaf dirs x 20 files), so
the same tree drives analyze, find dup, find big and clean --dry-run.

Usage:
    DIALYSIS_BIN=./dialysis python3 scripts/perf-bench.py \
        [--corpus DIR] [--runs N] [--json-out FILE]

Each scenario reports median wall time across runs, peak RSS (KiB, max across
runs) and a sha256 prefix of stdout so two builds can be compared for
byte-identical output.
"""
import argparse
import hashlib
import json
import os
import shutil
import statistics
import subprocess
import sys
import tempfile
import time


def run_once(cmd, env, stdout_path):
    with open(stdout_path, "wb") as out:
        start = time.perf_counter()
        proc = subprocess.Popen(cmd, stdout=out, stderr=subprocess.DEVNULL, env=env)
        _, status, ru = os.wait4(proc.pid, 0)
        elapsed = time.perf_counter() - start
    code = os.waitstatus_to_exitcode(status)
    with open(stdout_path, "rb") as fh:
        digest = hashlib.sha256(fh.read()).hexdigest()[:16]
    return elapsed, ru.ru_utime + ru.ru_stime, ru.ru_maxrss, code, digest


def measure(cmd, env, runs, setup=None, warm=False):
    tmp = tempfile.NamedTemporaryFile(prefix="perf-out-", delete=False)
    tmp.close()
    try:
        times, cpus, rss, codes, digest = [], [], [], [], ""
        for i in range(runs):
            if setup:
                setup()
            elapsed, cpu, peak, code, sha = run_once(cmd, env, tmp.name)
            if warm:
                elapsed, cpu, peak, code, sha = run_once(cmd, env, tmp.name)
            times.append(elapsed)
            cpus.append(cpu)
            rss.append(peak)
            codes.append(code)
            digest = sha
        return {
            "wall_s": statistics.median(times),
            "cpu_s": statistics.median(cpus),
            "rss_kib": max(rss),
            "exit": codes[-1],
            "sha": digest,
            "runs": runs,
        }
    finally:
        os.unlink(tmp.name)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--corpus", default=os.path.expanduser("~/.capy/work/dialysis-perf-corpus"))
    ap.add_argument("--bin", default=os.environ.get("DIALYSIS_BIN", "./dialysis"))
    ap.add_argument("--runs", type=int, default=3)
    ap.add_argument("--json-out", default="")
    ap.add_argument("--only", default="", help="comma-separated scenario names")
    args = ap.parse_args()

    binary = os.path.abspath(args.bin)
    if not os.path.isfile(binary):
        print("perf-bench: missing binary at %s" % binary, file=sys.stderr)
        return 2
    home = os.path.join(os.path.abspath(args.corpus), "home")
    tree = os.path.join(home, ".cache")
    if not os.path.isdir(tree):
        print("perf-bench: corpus tree missing at %s (run scripts/perf-corpus.sh)" % tree, file=sys.stderr)
        return 2

    scratch = tempfile.mkdtemp(prefix="dialysis-perf-")
    env = dict(os.environ)
    env["HOME"] = home
    env["XDG_STATE_HOME"] = os.path.join(scratch, "xdg-state")
    env["DIALYSIS_STATE_DIR"] = os.path.join(scratch, "state")
    os.makedirs(env["XDG_STATE_HOME"], exist_ok=True)
    os.makedirs(env["DIALYSIS_STATE_DIR"], exist_ok=True)

    cache_path = os.path.join(scratch, "prehash.json")

    def clear_cache():
        if os.path.exists(cache_path):
            os.unlink(cache_path)

    scenarios = [
        ("analyze", [binary, "analyze", tree, "--json", "--largest", "10", "--quiet"], False, None),
        ("analyze-threads1", [binary, "analyze", tree, "--json", "--largest", "10", "--quiet", "--threads", "1"], False, None),
        ("analyze-threads4", [binary, "analyze", tree, "--json", "--largest", "10", "--quiet", "--threads", "4"], False, None),
        ("find-big", [binary, "find", "big", "-d", tree, "--json", "-m", "64K"], False, None),
        ("find-dup-hash", [binary, "find", "dup", "-d", tree, "--json", "--search-method", "hash"], False, None),
        ("find-dup-partial", [binary, "find", "dup", "-d", tree, "--json", "--search-method", "partial"], False, None),
        ("find-dup-cache-cold", [binary, "find", "dup", "-d", tree, "--json", "--search-method", "hash", "-Z", cache_path], False, clear_cache),
        ("find-dup-cache-warm", [binary, "find", "dup", "-d", tree, "--json", "--search-method", "hash", "-Z", cache_path], True, None),
        ("clean-dry-run", [binary, "clean", "--dry-run", "--json", "--all-cache"], False, None),
    ]
    only = set(x for x in args.only.split(",") if x)
    results = {}
    print("%-22s %10s %10s %12s %6s %-16s" % ("scenario", "wall_s", "cpu_s", "rss_kib", "exit", "sha"))
    for name, cmd, warm, setup in scenarios:
        if only and name not in only:
            continue
        res = measure(cmd, env, args.runs, setup=setup, warm=warm)
        results[name] = res
        print("%-22s %10.3f %10.3f %12d %6d %-16s" % (name, res["wall_s"], res["cpu_s"], res["rss_kib"], res["exit"], res["sha"]))
    if args.json_out:
        with open(args.json_out, "w") as fh:
            json.dump(results, fh, indent=2, sort_keys=True)
    shutil.rmtree(scratch, ignore_errors=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
