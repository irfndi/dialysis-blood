---
"dialysis": patch
---

Speed up image and video fingerprint grouping by indexing representative fingerprints in a banded map instead of scanning every representative per file, removing the quadratic clustering cost on large libraries. Adds many-distinct-stem grouping tests for `find similar` and `find same-music`. Output is unchanged.
