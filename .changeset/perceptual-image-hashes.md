---
"dialysis": patch
---

Close the AN-04 finder gaps:

- `find similar-images` computes a 64-bit difference hash from decoded grayscale pixels for PNG (std-only inflate), uncompressed 24/32-bit BMP and PPM/PGM, clusters by Hamming distance, and labels each group by method; the sampled-content fingerprint remains as a labelled fallback for formats it cannot decode.
- `find broken` now validates content headers for dmg/pkg/mpkg/iso/xip, exe/msi, deb/rpm, zip/gz/xz/7z, pdf and png/jpeg/gif (reusing the installer header validators) and reports truncated or mislabelled files alongside dangling symlinks.
- Unit tests, drop-in/e2e fixtures, TODO AN-04 and the coverage matrix were updated.
