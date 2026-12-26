#!/usr/bin/env python3
"""Deterministic measurement of the dialysis corpus coverage matrix.

Parses docs/coverage.md section tables (columns: Upstream item | Our status |
Our category / path | Milestone / note), counts statuses per corpus, and
reports actionable coverage = Covered / (Covered + Missing) % plus the legacy
weighted coverage = (Covered + 0.5 * Partial) / (Rows - Excluded) %.

Usage:
  python3 scripts/measure-coverage.py            # print per-corpus and overall
  python3 scripts/measure-coverage.py --json     # machine-readable output
  python3 scripts/measure-coverage.py --check    # fail if summary table is stale
  python3 scripts/measure-coverage.py --update   # rewrite summary table + headline
  python3 scripts/measure-coverage.py --update --check  # update, then validate the written file
  python3 scripts/measure-coverage.py --merge FILE  # union matrix rows from FILE, then update
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

DOC_PATH = Path(__file__).resolve().parent.parent / "docs" / "coverage.md"
STATUSES = ("Covered", "Partial", "Missing", "Excluded")
SUMMARY_HEADER = "| Upstream corpus |"
MATRIX_HEADER = "| Upstream item | Our status |"


def split_row(line: str) -> list[str]:
    return [cell.strip() for cell in line.strip().strip("|").split("|")]


def is_separator(cells: list[str]) -> bool:
    return all(cell and set(cell) <= set("-: ") for cell in cells)


def is_matrix_table(cells: list[str]) -> bool:
    return len(cells) >= 4 and cells[0] == "Upstream item" and cells[1] == "Our status"


def is_summary_table(cells: list[str]) -> bool:
    return len(cells) >= 2 and cells[0].rstrip("* ") == "Upstream corpus"


def parse_matrix(text: str) -> list[dict]:
    corpora: list[dict] = []
    current: dict | None = None
    in_matrix = False
    in_fence = False
    row_count = 0

    for lineno, line in enumerate(text.splitlines(), start=1):
        stripped = line.strip()
        if stripped.startswith("```"):
            in_fence = not in_fence
            in_matrix = False
            continue
        if in_fence:
            continue
        if stripped.startswith("## "):
            current = {"name": stripped[3:].strip(), "counts": {}, "rows": [], "line": lineno}
            in_matrix = False
            continue
        if current is None or not stripped.startswith("|"):
            if stripped:
                in_matrix = False
            continue
        cells = split_row(stripped)
        if is_matrix_table(cells):
            in_matrix = True
            continue
        if not in_matrix:
            continue
        if is_separator(cells):
            continue
        if len(cells) < 4:
            raise ValueError(f"line {lineno}: matrix row needs 4 columns, got {len(cells)}")
        status = cells[1]
        if status not in STATUSES:
            raise ValueError(
                f"line {lineno}: unknown status {status!r} under {current['name']!r}; "
                f"expected one of {', '.join(STATUSES)}"
            )
        if not current["rows"]:
            corpora.append(current)
        current["counts"][status] = current["counts"].get(status, 0) + 1
        current["rows"].append(lineno)
        row_count += 1
    if row_count == 0:
        raise ValueError("no coverage matrix tables found in docs/coverage.md")
    return corpora


def summarize(counts: dict[str, int]) -> dict:
    rows = sum(counts.get(s, 0) for s in STATUSES)
    covered = counts.get("Covered", 0)
    partial = counts.get("Partial", 0)
    missing = counts.get("Missing", 0)
    excluded = counts.get("Excluded", 0)
    actionable_denom = covered + missing
    weighted_denom = rows - excluded
    return {
        "rows": rows,
        "covered": covered,
        "partial": partial,
        "missing": missing,
        "excluded": excluded,
        "actionable_pct": round(100.0 * covered / actionable_denom, 1) if actionable_denom else 100.0,
        "weighted_pct": round(100.0 * (covered + 0.5 * partial) / weighted_denom, 1) if weighted_denom else 100.0,
    }


def build_report(corpora: list[dict]) -> dict:
    entries = [{"corpus": c["name"], **summarize(c["counts"])} for c in corpora]
    totals = {s: sum(c["counts"].get(s, 0) for c in corpora) for s in STATUSES}
    return {"corpora": entries, "overall": summarize(totals), "totals": totals}


def format_pct(value: float) -> str:
    return f"{value:.1f}%"


def render_summary_table(report: dict) -> list[str]:
    lines = [
        "| Upstream corpus | Rows | Covered | Partial | Missing | Excluded | Actionable % | Weighted % |",
        "|---|---:|---:|---:|---:|---:|---:|---:|",
    ]
    for e in report["corpora"]:
        lines.append(
            f"| {e['corpus']} | {e['rows']} | {e['covered']} | {e['partial']} | "
            f"{e['missing']} | {e['excluded']} | {format_pct(e['actionable_pct'])} | "
            f"{format_pct(e['weighted_pct'])} |"
        )
    o = report["overall"]
    lines.append(
        f"| **Overall** | **{o['rows']}** | **{o['covered']}** | **{o['partial']}** | "
        f"**{o['missing']}** | **{o['excluded']}** | **{format_pct(o['actionable_pct'])}** | "
        f"**{format_pct(o['weighted_pct'])}** |"
    )
    return lines


def render_headline(report: dict) -> str:
    parts = [f"overall **{format_pct(report['overall']['actionable_pct'])}**"]
    for e in report["corpora"]:
        parts.append(f"{e['corpus'].split(' (')[0]} **{format_pct(e['actionable_pct'])}**")
    return "Headline actionable coverage: " + "; ".join(parts) + "."


def parse_summary(text: str) -> dict:
    saved: dict[str, dict] = {}
    in_summary = False
    in_table = False
    for lineno, line in enumerate(text.splitlines(), start=1):
        stripped = line.strip()
        if stripped.startswith("## "):
            in_summary = stripped[3:].strip() == "Summary coverage"
            in_table = False
            continue
        if not in_summary or not stripped.startswith("|"):
            continue
        cells = split_row(stripped)
        if is_summary_table(cells):
            in_table = True
            continue
        if not in_table or is_separator(cells):
            continue
        name = cells[0].strip("* ")
        if len(cells) < 6:
            raise ValueError(f"line {lineno}: summary row needs at least 6 columns")
        try:
            values = [int(c.replace("*", "")) for c in cells[1:6]]
        except ValueError as exc:
            raise ValueError(f"line {lineno}: non-integer count in summary row: {cells}") from exc
        saved[name] = {
            "rows": values[0],
            "covered": values[1],
            "partial": values[2],
            "missing": values[3],
            "excluded": values[4],
            "actionable_pct": cells[6].strip("* ") if len(cells) > 6 else None,
            "weighted_pct": cells[7].strip("* ") if len(cells) > 7 else None,
        }
    return saved


def check_summary(text: str, report: dict) -> list[str]:
    saved = parse_summary(text)
    problems: list[str] = []
    expected = {e["corpus"]: e for e in report["corpora"]}
    expected["Overall"] = report["overall"]
    for name, exp in expected.items():
        if name not in saved:
            problems.append(f"summary table is missing row for {name!r}")
            continue
        got = saved[name]
        for field in ("rows", "covered", "partial", "missing", "excluded"):
            if got[field] != exp[field]:
                problems.append(
                    f"{name}: summary {field}={got[field]} does not match matrix {exp[field]}"
                )
        if got["actionable_pct"] is not None and got["actionable_pct"] != format_pct(exp["actionable_pct"]):
            problems.append(
                f"{name}: summary actionable %={got['actionable_pct']} does not match matrix "
                f"{format_pct(exp['actionable_pct'])}"
            )
        if got["weighted_pct"] is not None and got["weighted_pct"] != format_pct(exp["weighted_pct"]):
            problems.append(
                f"{name}: summary weighted %={got['weighted_pct']} does not match matrix "
                f"{format_pct(exp['weighted_pct'])}"
            )
    for name in saved:
        if name not in expected:
            problems.append(f"summary row {name!r} has no matching matrix section")
    return problems


def update_doc(text: str, report: dict) -> str:
    lines = text.splitlines()
    out: list[str] = []
    i = 0
    replaced_table = False
    replaced_headline = False
    while i < len(lines):
        line = lines[i]
        stripped = line.strip()
        if stripped.startswith("## "):
            out.append(line)
            if stripped[3:].strip() == "Summary coverage":
                i += 1
                while i < len(lines) and not lines[i].strip().startswith("## "):
                    candidate = lines[i].strip()
                    if candidate.startswith(SUMMARY_HEADER):
                        out.extend(render_summary_table(report))
                        replaced_table = True
                        i += 1
                        while i < len(lines) and lines[i].strip().startswith("|"):
                            i += 1
                        continue
                    if candidate.startswith("Headline actionable coverage:") or candidate.startswith("Headline coverage:"):
                        out.append(render_headline(report))
                        replaced_headline = True
                        i += 1
                        continue
                    out.append(lines[i])
                    i += 1
                continue
            i += 1
            continue
        if stripped.startswith("Headline actionable coverage:") or stripped.startswith("Headline coverage:"):
            out.append(render_headline(report))
            replaced_headline = True
            i += 1
            continue
        out.append(line)
        i += 1
    if not replaced_table:
        raise ValueError("summary coverage table not found in docs/coverage.md")
    if not replaced_headline:
        out.insert(0, render_headline(report))
    return "\n".join(out) + ("\n" if text.endswith("\n") else "")


def section_blocks(text: str) -> tuple[list[str], list[dict]]:
    """Return lines plus every "## " section with its matrix rows and last row index."""
    lines = text.splitlines()
    sections: list[dict] = []
    current: dict | None = None
    in_matrix = False
    in_fence = False
    for idx, line in enumerate(lines):
        stripped = line.strip()
        if stripped.startswith("```"):
            in_fence = not in_fence
            in_matrix = False
            continue
        if in_fence:
            continue
        if stripped.startswith("## "):
            if current is not None:
                current["end"] = idx
            current = {
                "name": stripped[3:].strip(),
                "start": idx,
                "end": len(lines),
                "rows": [],
                "keys": set(),
                "last_row": None,
            }
            sections.append(current)
            in_matrix = False
            continue
        if current is None or not stripped.startswith("|"):
            if stripped:
                in_matrix = False
            continue
        cells = split_row(stripped)
        if is_matrix_table(cells):
            in_matrix = True
            continue
        if not in_matrix or is_separator(cells):
            continue
        if len(cells) < 4:
            raise ValueError(f"line {idx + 1}: matrix row needs 4 columns, got {len(cells)}")
        if cells[1] not in STATUSES:
            raise ValueError(
                f"line {idx + 1}: unknown status {cells[1]!r} under {current['name']!r}; "
                f"expected one of {', '.join(STATUSES)}"
            )
        current["last_row"] = idx
        if cells[0] not in current["keys"]:
            current["keys"].add(cells[0])
            current["rows"].append((cells[0], line))
    return lines, sections


def merge_coverage(current_text: str, merge_text: str) -> str:
    """Union matrix rows by (section heading, first cell); the current file wins duplicates."""
    current_lines, current_sections = section_blocks(current_text)
    merge_lines, merge_sections = section_blocks(merge_text)
    if not any(sec["rows"] for sec in merge_sections):
        raise ValueError("merge file has no coverage matrix rows")

    by_name = {sec["name"]: sec for sec in current_sections}
    insert_at = len(current_lines)
    for sec in current_sections:
        if sec["name"].startswith("CLI compatibility") or sec["name"].startswith("Cross-corpus"):
            insert_at = sec["start"]
            break

    row_inserts: dict[int, list[str]] = {}
    new_sections: list[str] = []
    for sec in merge_sections:
        target = by_name.get(sec["name"])
        if target is not None:
            missing = [line for key, line in sec["rows"] if key not in target["keys"]]
            if missing:
                if target["last_row"] is None:
                    raise ValueError(f"section {sec['name']!r} has no matrix table to merge into")
                row_inserts.setdefault(target["last_row"], []).extend(missing)
            continue
        if not sec["rows"]:
            continue
        block = merge_lines[sec["start"]:sec["end"]]
        while block and not block[-1].strip():
            block.pop()
        if new_sections:
            new_sections.append("")
        new_sections.extend(block)
    if new_sections:
        new_sections.append("")

    out: list[str] = []
    for idx, line in enumerate(current_lines):
        if idx == insert_at and new_sections:
            out.extend(new_sections)
        out.append(line)
        extra = row_inserts.get(idx)
        if extra:
            out.extend(extra)
    if insert_at >= len(current_lines) and new_sections:
        if out and out[-1].strip():
            out.append("")
        out.extend(new_sections)

    merged = "\n".join(out) + ("\n" if current_text.endswith("\n") else "")
    return update_doc(merged, build_report(parse_matrix(merged)))


def print_human(report: dict) -> None:
    print(f"{'Corpus':<58} {'Rows':>5} {'Cov':>4} {'Part':>5} {'Miss':>5} {'Excl':>5} {'Actionable':>11} {'Weighted':>9}")
    for e in report["corpora"]:
        print(
            f"{e['corpus'][:57]:<58} {e['rows']:>5} {e['covered']:>4} {e['partial']:>5} "
            f"{e['missing']:>5} {e['excluded']:>5} {format_pct(e['actionable_pct']):>11} "
            f"{format_pct(e['weighted_pct']):>9}"
        )
    o = report["overall"]
    print("-" * 111)
    print(
        f"{'OVERALL':<58} {o['rows']:>5} {o['covered']:>4} {o['partial']:>5} "
        f"{o['missing']:>5} {o['excluded']:>5} {format_pct(o['actionable_pct']):>11} "
        f"{format_pct(o['weighted_pct']):>9}"
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--doc", type=Path, default=DOC_PATH, help="coverage matrix path")
    parser.add_argument("--json", action="store_true", help="emit JSON")
    parser.add_argument("--check", action="store_true", help="fail on stale summary table")
    parser.add_argument("--update", action="store_true", help="rewrite summary table + headline")
    parser.add_argument(
        "--merge",
        type=Path,
        metavar="FILE",
        help="union matrix rows from another coverage.md (current file wins duplicates), then update",
    )
    args = parser.parse_args()

    text = args.doc.read_text(encoding="utf-8")
    if args.merge:
        try:
            text = merge_coverage(text, args.merge.read_text(encoding="utf-8"))
        except ValueError as exc:
            print(f"coverage merge error: {exc}", file=sys.stderr)
            return 1
        args.doc.write_text(text, encoding="utf-8")
        print(f"merged {args.merge} into {args.doc}")
    try:
        report = build_report(parse_matrix(text))
    except ValueError as exc:
        print(f"coverage parse error: {exc}", file=sys.stderr)
        return 1

    if args.update:
        args.doc.write_text(update_doc(text, report), encoding="utf-8")
        print(f"updated {args.doc}")
        text = args.doc.read_text(encoding="utf-8")
        try:
            report = build_report(parse_matrix(text))
        except ValueError as exc:
            print(f"coverage parse error after update: {exc}", file=sys.stderr)
            return 1

    if args.check:
        problems = check_summary(text, report)
        if problems:
            for p in problems:
                print(f"coverage check failed: {p}", file=sys.stderr)
            return 1
        print("coverage summary matches matrix")

    if args.json:
        print(json.dumps(report, indent=2, sort_keys=False))
    elif not args.check or args.update:
        print_human(report)
    return 0


if __name__ == "__main__":
    sys.exit(main())
