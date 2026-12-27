---
"dialysis": patch
---

Isolate the cleaner's process-state check per scan: `perform_clean` now delegates to `perform_clean_with_ctx`, so callers and tests can pass an explicit process snapshot instead of depending on a leaked global process table. The Linux dogfood clean test uses a known per-test snapshot and a regression test covers a blocked-to-known snapshot transition.
