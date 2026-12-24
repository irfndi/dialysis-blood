---
"dialysis": patch
---

Fix the scheduled-cleanup test fixture on macOS so `cache.user` candidates
match the catalog's per-app cache directory semantics, keeping the macOS CI
suite green.
