---
"dialysis": patch
---

macOS dogfooding follow-up (#18–#21): the macOS `cache.devtools` catalog now carries the same per-app `~/.cache` allow-list as Linux (vite, bun/npm, compiler, cloud-CLI and language-manager caches); `analyze` reports `total_entries` and labels truncated output `top N of M` while keeping the whole-tree total; `--no-color` is documented and tested on `analyze`; TUI default selection is covered against the CLI tier-1 defaults and the PTY smoke test asserts tier-2 rows start unchecked; unit tests cover macOS root ownership dedupe and per-category running-app guards.
