---
"dialysis": minor
---

Analyzer, duplicate-finder and BleachBit parity wave 2:

- `analyze` now reports apparent, allocated disk-block and hardlink-deduplicated sizes, accepts `--tree`, `--treemap`, `--csv` and an `--interactive` line-driven tree browser, and keeps `--json`.
- `find dup` gains staged matching (`-s size|partial|hash`, `--partial-bytes`), `--same-basename`, `--max-file-size`, and an optional per-directory scan cache (`--use-cache` / `--cache-file`, `--refresh-cache`, `--no-cache`) with `cache_hits` in JSON.
- BleachBit parity: desktop-environment caches/logs, Zoom/LibreOffice/VLC, Wine/winetricks temp and installer caches, shell/app history report-only roots, a Linux opt-in `cache.apps` catalog and extra browser roots, with cleaner-name aliases for the new names.
- Coverage matrix refreshed (overall actionable 67.5%, BleachBit 68.8%) and TODO checkboxes updated; unit, fuzz and e2e coverage extended.
