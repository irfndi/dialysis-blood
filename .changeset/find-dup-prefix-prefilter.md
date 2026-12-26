---
"dialysis": patch
---

Speed up default `find dup` (hash mode) by pre-hashing only the first `partial_bytes` (default 4096) of same-size files and running full BLAKE3 hashing only for files whose partial prefix collides. Files at or below `partial_bytes` reuse the partial hash as their full hash. Output is unchanged: groups, hashes, keys and ordering are byte-identical.
