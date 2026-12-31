---
"dialysis": patch
---

Add Czkawka-compatible `-Z FILE` / `--prehash-cache FILE` for `find dup`: a JSON partial-hash cache keyed by path, size and mtime that lets warm runs reuse unchanged prefix hashes while rebuilding stale or corrupt entries, with output identical to a cold run.
