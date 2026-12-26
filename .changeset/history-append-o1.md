---
"dialysis": patch
---

Speed up clean history logging: append JSONL entries in place with `OpenHow.Append` instead of reading and rewriting the whole history file per entry, and batch all removed entries from a clean run into a single append.
