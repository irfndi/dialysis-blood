---
"dialysis": patch
---

Scheduled cleanup is now truthful: `schedule run --scheduled` refuses a disabled rule, the TUI `e` toggle installs/uninstalls the timer like `schedule enable`/`disable`, concurrent `schedule.toml` edits are serialized with a lockfile, `schedule add`/`install`/`apply` exit non-zero (and report `ok:false`) when the scheduler unit cannot be written, and `schedule.toml`, `schedule-logs.jsonl` and `history.jsonl` carry a `schema_version` with forward-tolerant parsing of unknown keys and missing fields.
