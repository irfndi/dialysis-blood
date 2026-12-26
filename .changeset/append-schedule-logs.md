---
"dialysis": patch
---

Append schedule run logs in place instead of reading and rewriting the whole `schedule-logs.jsonl` for every run. Appending is now constant-time rather than growing with existing log size.
