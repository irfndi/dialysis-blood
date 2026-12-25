---
"dialysis": patch
---

Speed up `find similar`, `find same-music`, and image/video fingerprint grouping by replacing linear bucket key scans with map-based lookup, removing the quadratic grouping cost on large libraries. Output is unchanged.
