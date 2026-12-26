---
"dialysis": patch
---

Check temp-file ownership in-process instead of spawning `id -u` and `stat -c %u` for every old entry: `tmp.user` now reads the effective uid via `std.os.current_euid()` and the file owner from a single `lstat`, and `is_root()` uses `current_euid()` rather than running `id -u`. Scans of 200 old temp files drop from ~400–700 ms to ~65–80 ms.
