#!/usr/bin/env python3
"""Classify a GitHub Actions run as green, capacity-cancel, code-failure, or cancelled.

GitHub-hosted macOS runners are sometimes never acquired: the job sits for
~15 minutes and is cancelled with zero steps run ("not acquired by Runner of
type hosted"). That is infrastructure capacity, not a code failure, and the
right action is to re-run the cancelled job. This script reads a saved run
payload or fetches one with `gh` and separates the two cases.

Usage:
  python3 scripts/classify-run.py --json FILE
  python3 scripts/classify-run.py --json FILE --log FAILED_LOG
  python3 scripts/classify-run.py --fetch RUN_ID [--log FAILED_LOG]
  python3 scripts/classify-run.py --json FILE --print-json
  python3 scripts/classify-run.py --json FILE --json      # bare --json prints JSON

Input payload shape (produced by `gh run view <id> --json ...` plus
`gh api .../actions/runs/<id>/jobs`):

  {"run": {...run metadata...}, "jobs": [{...job...}, ...]}

`--json` takes an optional FILE argument:
  * `--json FILE`  read the saved payload from FILE (human summary on stdout)
  * bare `--json`  emit the machine-readable result object on stdout instead
                   of the human summary (same as `--print-json`)

Output object:
  {"verdict", "reason", "advice", "run", "jobs": [...], "hints": [...]}

Verdicts and exit codes:
  green            0   every non-skipped job succeeded; no action needed
  capacity-cancel  0   runner capacity cancel: a cancelled job ran zero steps
                       (or waited ~15 min) and no job failed; re-run the
                       cancelled job, do not change code
  code-failure     1   at least one job failed; inspect `gh run view <id> --log-failed`
  cancelled        2   run/job was cancelled after steps ran (manual cancel or
                       superseded run), or the payload was inconclusive

Stdlib only.
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from datetime import datetime, timezone

FAILED_CONCLUSIONS = {"failure", "timed_out", "startup_failure", "action_required"}
# A cancelled job that waited this long without steps is the ~15 minute
# "runner not acquired" signature of GitHub-hosted capacity exhaustion.
CAPACITY_WAIT_SECONDS = 600

VERDICT_EXIT = {
    "green": 0,
    "capacity-cancel": 0,
    "code-failure": 1,
    "cancelled": 2,
}


def parse_ts(value):
    if not value:
        return None
    try:
        return datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError:
        return None


def job_duration(job):
    start = parse_ts(job.get("started_at"))
    end = parse_ts(job.get("completed_at"))
    if start is None or end is None:
        return None
    return max(0, int((end - start).total_seconds()))


def first_failing_step(steps):
    for step in steps:
        if step.get("conclusion") in FAILED_CONCLUSIONS:
            return {
                "number": step.get("number"),
                "name": step.get("name"),
                "conclusion": step.get("conclusion"),
            }
    return None


def is_capacity_cancel(job, duration):
    if job.get("conclusion") != "cancelled":
        return False
    steps_run = sum(
        1 for s in job.get("steps") or [] if s.get("conclusion") not in (None, "skipped")
    )
    if steps_run == 0:
        return True
    return duration is not None and duration >= CAPACITY_WAIT_SECONDS


def summarize_job(job):
    steps = job.get("steps") or []
    steps_run = sum(
        1 for s in steps if s.get("conclusion") not in (None, "skipped")
    )
    duration = job_duration(job)
    return {
        "name": job.get("name"),
        "conclusion": job.get("conclusion"),
        "status": job.get("status"),
        "labels": job.get("labels") or [],
        "runner_name": job.get("runner_name") or "",
        "started_at": job.get("started_at"),
        "completed_at": job.get("completed_at"),
        "duration_seconds": duration,
        "steps_total": len(steps),
        "steps_run": steps_run,
        "failing_step": first_failing_step(steps),
        "capacity_cancel": is_capacity_cancel(job, duration),
    }


def extract_hints(log_text):
    """Pull actionable diagnosis lines out of a failed-step log."""
    hints = []
    if not log_text:
        return hints
    for raw in log_text.splitlines():
        line = raw.strip()
        if "package.lock" in line and (
            "exceeds its package.blood edge" in line or "run blood pkg update" in line
        ):
            # gh log lines look like: job\tstep\t<timestamp> <message>
            message = line
            parts = line.split("\t", 2)
            if len(parts) == 3:
                message = parts[2].strip()
            tokens = message.split(None, 1)
            if tokens and tokens[0].endswith("Z") and len(tokens) == 2:
                message = tokens[1].strip()
            hint = f"stale package.lock ref pin: {message}"
            if hint not in hints:
                hints.append(hint)
    return hints


def classify(run, jobs, log_text=None):
    run = run or {}
    jobs = [j for j in (jobs or []) if isinstance(j, dict)]
    active = [j for j in jobs if j.get("conclusion") != "skipped"]
    summaries = [summarize_job(j) for j in jobs]
    hints = extract_hints(log_text)

    failed = [j for j in active if j.get("conclusion") in FAILED_CONCLUSIONS]
    cancelled = [j for j in active if j.get("conclusion") == "cancelled"]
    run_id = run.get("databaseId") or run.get("id") or "<run-id>"

    if failed:
        primary = failed[0]
        step = first_failing_step(primary.get("steps") or [])
        where = f" at step '{step['name']}'" if step else ""
        names = ", ".join(str(j.get("name")) for j in failed)
        reason = f"job(s) failed: {names}; first failure is '{primary.get('name')}'{where}"
        advice = (
            f"Inspect the failing step with `gh run view {run_id} --log-failed` "
            "and fix the code or pin; do not re-run hoping for a runner change."
        )
        if hints:
            advice += " " + hints[0]
        verdict = "code-failure"
    elif cancelled:
        all_capacity = all(
            is_capacity_cancel(j, job_duration(j)) for j in cancelled
        )
        if all_capacity:
            bits = []
            for j in cancelled:
                dur = job_duration(j)
                waited = f", waited {dur}s" if dur is not None else ""
                labels = ",".join(j.get("labels") or []) or "unknown-runner"
                bits.append(f"'{j.get('name')}' ran 0 steps on {labels}{waited}")
            reason = (
                "cancelled job never acquired a runner (no steps executed); "
                "no job failed: " + "; ".join(bits)
            )
            advice = (
                "Re-run only the cancelled job "
                f"(`gh run rerun {run_id} --failed`); do not change code."
            )
            verdict = "capacity-cancel"
        else:
            ran = [
                f"'{j.get('name')}' ({summarize_job(j)['steps_run']} steps run)"
                for j in cancelled
            ]
            reason = "cancelled after steps started: " + ", ".join(ran)
            advice = (
                "Treat as a manual or superseded cancel; confirm intent, then "
                f"re-run with `gh run rerun {run_id} --failed` if needed."
            )
            verdict = "cancelled"
    elif active and all(j.get("conclusion") == "success" for j in active):
        verdict = "green"
        reason = f"all {len(active)} non-skipped job(s) succeeded"
        advice = "No action needed."
    elif not active:
        if run.get("conclusion") == "success":
            verdict = "green"
            reason = "no non-skipped jobs and the run succeeded"
            advice = "No action needed."
        else:
            verdict = "cancelled"
            reason = "no non-skipped jobs and the run did not succeed"
            advice = (
                f"Inspect the run with `gh run view {run_id}`; re-run if it was "
                "cancelled before jobs started."
            )
    else:
        other = ", ".join(
            f"'{j.get('name')}'={j.get('conclusion') or j.get('status')}"
            for j in active
            if j.get("conclusion") != "success"
        )
        verdict = "cancelled"
        reason = f"non-success job state(s) not classifiable as failure: {other}"
        advice = f"Inspect with `gh run view {run_id}` before deciding."

    machine = {
        "verdict": verdict,
        "reason": reason,
        "advice": advice,
        "run": {
            "id": run.get("databaseId") or run.get("id"),
            "workflow": run.get("workflowName") or run.get("name"),
            "event": run.get("event"),
            "branch": run.get("headBranch"),
            "head_sha": run.get("headSha"),
            "conclusion": run.get("conclusion"),
            "status": run.get("status"),
            "url": run.get("url"),
        },
        "jobs": summaries,
        "hints": hints,
    }
    return machine


def render_human(machine):
    lines = []
    run = machine["run"]
    header = f"Run {run['id']}  {run['workflow'] or ''}".rstrip()
    details = []
    if run.get("event"):
        details.append(run["event"])
    if run.get("branch"):
        details.append(f"branch {run['branch']}")
    if run.get("conclusion"):
        details.append(f"run conclusion {run['conclusion']}")
    if details:
        header += f"  ({', '.join(details)})"
    lines.append(header)
    for j in machine["jobs"]:
        tags = []
        dur = j["duration_seconds"]
        dur_s = f"{dur}s" if dur is not None else "?s"
        tags.append(f"{j['steps_run']}/{j['steps_total']} steps, {dur_s}")
        if j["labels"]:
            tags.append(",".join(j["labels"]))
        if j["runner_name"]:
            tags.append(f"runner {j['runner_name']}")
        if j["conclusion"] == "cancelled":
            if j["capacity_cancel"]:
                tags.append("runner never acquired")
            else:
                tags.append("cancelled after steps ran")
        if j["failing_step"]:
            fs = j["failing_step"]
            tags.append(f"failed step #{fs['number']}: {fs['name']}")
        lines.append(f"  {str(j['name']):<16} {str(j['conclusion']):<10} " + " | ".join(tags))
    lines.append(f"Verdict: {machine['verdict']}")
    lines.append(f"Reason: {machine['reason']}")
    lines.append(f"Advice: {machine['advice']}")
    for hint in machine["hints"]:
        lines.append(f"Hint: {hint}")
    return "\n".join(lines)


def gh_json(args):
    proc = subprocess.run(args, capture_output=True, text=True)
    if proc.returncode != 0:
        raise RuntimeError(
            f"command failed ({proc.returncode}): {' '.join(args)}\n{proc.stderr.strip()}"
        )
    return json.loads(proc.stdout or "{}")


def repoSelf():
    proc = subprocess.run(
        ["gh", "repo", "view", "--json", "nameWithOwner", "-q", ".nameWithOwner"],
        capture_output=True,
        text=True,
    )
    if proc.returncode == 0 and proc.stdout.strip():
        return proc.stdout.strip()
    return None


def fetch_run(run_id, want_log):
    fields = (
        "attempt,conclusion,createdAt,databaseId,displayTitle,event,headBranch,"
        "headSha,name,startedAt,status,updatedAt,url,workflowName"
    )
    run = gh_json(["gh", "run", "view", str(run_id), "--json", fields])
    repo = None
    url = run.get("url") or ""
    if "/actions/runs/" in url:
        bits = url.split("/")
        if len(bits) >= 5 and bits[3] and bits[4]:
            repo = f"{bits[3]}/{bits[4]}"
    if repo is None:
        repo = repoSelf()
    if repo is None:
        raise RuntimeError("could not determine the repository for the run; run gh from a repo checkout")
    jobs_payload = gh_json(
        ["gh", "api", f"repos/{repo}/actions/runs/{run_id}/jobs?per_page=100"]
    )
    jobs = jobs_payload.get("jobs") or []
    log_text = None
    if want_log:
        proc = subprocess.run(
            ["gh", "run", "view", str(run_id), "-R", repo, "--log-failed"],
            capture_output=True,
            text=True,
        )
        if proc.returncode == 0:
            log_text = proc.stdout
    return run, jobs, log_text


def normalise_payload(payload):
    if not isinstance(payload, dict):
        raise ValueError("payload must be a JSON object with 'run' and 'jobs'")
    if "run" in payload:
        run = payload.get("run") or {}
        jobs = payload.get("jobs")
        if jobs is None:
            jobs = run.get("jobs") or []
        return run, jobs
    if "jobs" in payload:
        # raw `gh run view ... --json jobs` output
        return {k: v for k, v in payload.items() if k != "jobs"}, payload["jobs"]
    raise ValueError("payload has neither 'run' nor 'jobs'")


def main(argv=None):
    parser = argparse.ArgumentParser(
        description=(
            "Classify a GitHub Actions run payload as green, capacity-cancel, "
            "code-failure, or cancelled."
        ),
        epilog=(
            "Input: --json FILE reads a saved {run, jobs} payload; --fetch RUN_ID "
            "reads it from GitHub via gh. A bare --json flag (or --print-json) "
            "emits the machine object instead of the human summary. "
            "Exit codes: 0 = green or capacity-cancel (safe to re-run; no code "
            "change expected), 1 = code-failure, 2 = other cancelled or "
            "inconclusive."
        ),
    )
    parser.add_argument(
        "--print-json",
        action="store_true",
        help=(
            "Emit the machine-readable result object on stdout instead of the "
            "human summary (same as a bare --json flag)."
        ),
    )
    parser.add_argument(
        "--fetch",
        metavar="RUN_ID",
        help="Fetch the run payload with `gh run view` and `gh api .../jobs`.",
    )
    parser.add_argument(
        "--log",
        metavar="FILE",
        help="Failed-step log text (e.g. `gh run view <id> --log-failed`) for diagnosis hints.",
    )
    raw_argv = list(sys.argv[1:] if argv is None else argv)
    input_file = None
    emit_json = False
    rest = []
    i = 0
    while i < len(raw_argv):
        arg = raw_argv[i]
        if arg == "--json" or arg.startswith("--json="):
            if arg.startswith("--json="):
                input_file = arg.split("=", 1)[1]
                i += 1
                continue
            nxt = raw_argv[i + 1] if i + 1 < len(raw_argv) else None
            if nxt is not None and not nxt.startswith("-"):
                input_file = nxt
                i += 2
            else:
                emit_json = True
                i += 1
            continue
        rest.append(arg)
        i += 1
    args = parser.parse_args(rest)
    emit_json = emit_json or args.print_json
    if input_file and args.fetch:
        parser.error("use either --json FILE or --fetch RUN_ID, not both")
    if not input_file and not args.fetch:
        parser.error("one of --json FILE or --fetch RUN_ID is required")

    log_text = None
    if args.log:
        try:
            log_text = open(args.log, encoding="utf-8", errors="replace").read()
        except OSError as exc:
            print(f"classify-run: cannot read log {args.log}: {exc}", file=sys.stderr)
            return 2

    try:
        if input_file:
            try:
                with open(input_file, encoding="utf-8") as fh:
                    payload = json.load(fh)
            except (OSError, json.JSONDecodeError) as exc:
                print(f"classify-run: cannot read payload {input_file}: {exc}", file=sys.stderr)
                return 2
            run, jobs = normalise_payload(payload)
        else:
            run, jobs, fetched_log = fetch_run(args.fetch, want_log=True)
            if log_text is None:
                log_text = fetched_log
    except (ValueError, RuntimeError) as exc:
        print(f"classify-run: {exc}", file=sys.stderr)
        return 2

    machine = classify(run, jobs, log_text)
    if emit_json:
        print(json.dumps(machine, indent=2))
    else:
        print(render_human(machine))
    return VERDICT_EXIT.get(machine["verdict"], 2)


if __name__ == "__main__":
    sys.exit(main())
