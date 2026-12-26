---
"dialysis": patch
---

Speed up `find similar`, `find ext` and `find same-music` group assembly by resolving existing keys through a map instead of scanning the key list per file, removing the quadratic cost on large inputs. Group order and output are unchanged.
