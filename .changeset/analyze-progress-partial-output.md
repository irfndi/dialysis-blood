---
"dialysis": patch
---

`dialysis analyze` reports walk progress on stderr (throttled entry count and elapsed time; TTY-only unless `--progress`, suppressed by `--quiet`), streams the text report sections (scan summary, top entries, largest files) as they are computed, and on SIGINT/SIGTERM prints the partial report with `scan_status: "interrupted"` and exits non-zero instead of producing no output. `--json` remains byte-identical for the same tree and never receives progress on stdout.
