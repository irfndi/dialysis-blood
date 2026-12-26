---
"dialysis": patch
---

Skip re-encoding and rewriting the `find` scan cache on runs where every scanned directory was a cache hit and nothing changed, instead of writing the entire cache JSON on every `--use-cache` run.
