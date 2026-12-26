---
"dialysis": patch
---

Honor the explicit state directory when recording schedule run logs (`schedule run`/`run-now` now derive it from `schedule_state_dir`, so `DIALYSIS_SCHEDULE_STATE_DIR` applies consistently and tests no longer write into the user's real `~/.local/state/dialysis/schedule-logs.jsonl`).
