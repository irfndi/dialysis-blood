---
"dialysis": patch
---

perf: speed up `analyze`, `find dup`, `find big` and `clean --dry-run` on large trees. Adds a reproducible 200k-file corpus (`scripts/perf-corpus.sh`) and benchmark harness (`scripts/perf-bench.py`). `find dup` now hashes duplicate candidates in parallel (`-T N`, auto by default, `-T 1` serial), reuses its read buffer, skips redundant stat calls and per-entry option clones, and `analyze` keeps a bounded top-N largest-file list instead of sorting every file. Output stays byte-identical.
