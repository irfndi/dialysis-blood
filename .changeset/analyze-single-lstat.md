---
"dialysis": patch
---

Make `analyze` perform a single `lstat` per entry instead of two: the walk now reads allocated blocks from the same host `struct stat` that supplies file metadata, halving stat syscalls on Linux and macOS.
