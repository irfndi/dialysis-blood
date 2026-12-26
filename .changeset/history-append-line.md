---
"dialysis": patch
---

Append history records with a single append-mode write instead of reading and rewriting `history.jsonl` for every entry, cutting per-item history cost during cleans with a large log.
