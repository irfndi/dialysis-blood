---
"dialysis": patch
---

Dogfooding fixes on Linux/Arch: the operations log now records only real removals (dry-run previews, refusals and skips no longer grow `history.jsonl`); `status` reports the last clean run's totals (`bytes · items · time`) instead of its final single file; symlinks inside allow-listed caches (Arch's `~/.cache/fontconfig` symlink farm) are skipped as ordinary hygiene rather than refused, so default clean/preview exits 0; BleachBit cleaner aliases are scoped to the cache roots their names imply (`npm.cache` no longer cleans all of `cache.devtools`) and the browser guard is per browser, so a running Brave does not block Firefox/Chrome cleaners; the TUI marks report-only categories as non-selectable `report only` rows and a dry-run confirm no longer exits 4 for them or for in-use browsers; README documents the Blood 0.0.21+ build and the `blood pkg lock` pin refresh.
