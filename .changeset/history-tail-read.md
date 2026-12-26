---
"dialysis": patch
---

Read only the tail of `history.jsonl` for `history --limit N` (64 KiB window expanding backwards, full-read fallback when the tail is insufficient), keeping full-history output and counts byte-identical while cutting a 100k-line `history --limit 20` from ~179ms wall / ~158ms CPU / ~76MB RSS to single-digit milliseconds and ~14MB.
