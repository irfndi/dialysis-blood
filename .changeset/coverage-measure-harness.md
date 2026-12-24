---
"dialysis": patch
---

Add a deterministic coverage measurement harness (`scripts/measure-coverage.py`): parses the per-corpus coverage matrix, reports Covered/Partial/Missing/Excluded counts and actionable coverage per corpus and overall, refreshes the summary table with `--update`, and fails CI with `--check` when the summary is stale. Refresh `docs/coverage.md` to the measured baseline after PRs #17 and #23, document the matrix row format and update workflow, and add a cheap `coverage-matrix` CI job.
