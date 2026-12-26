---
"dialysis": patch
---

Speed up `find dup` hashing by streaming files in 64KiB chunks and reading only the requested prefix for partial hashes, avoiding whole-file reads and clones.
