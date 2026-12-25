---
"dialysis": patch
---

Speed up `find dup` duplicate-group assembly by tracking kept hardlink inodes in a map instead of scanning the kept list per file, removing the quadratic cost on large duplicate groups. Output is unchanged.
