---
"dialysis": patch
---

Add a failure-history eval suite under `evals/` and the pre-push guards it measures: `scripts/check-workflows.sh`, `scripts/check-lock.sh`, `scripts/test-unit.sh`, `scripts/check-packaging-aliases.sh`, `scripts/preflight.sh`, plus a macOS-runner-capacity classifier (`scripts/classify-run.py`) and a generated-file merge resolver (`scripts/resolve-merge.sh`).
