---
"dialysis": patch
---

`clean` and live `schedule run` now fail closed (exit 1) before deleting anything when the state directory cannot be written, and history rows are appended as items are removed so a crash mid-run cannot lose the record. `windows leftovers` writes its manifest entry before moving files, `windows undo` reconciles orphan backups and malformed manifest lines, and exits non-zero when restores fail. Two concurrent `clean` runs now classify a vanished file as a benign lost race (`skipped`, already gone) instead of a safety refusal (exit 3).
