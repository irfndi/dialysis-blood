---
"dialysis": patch
---

Speed up `find similar-images` on non-decodable images (JPEG, GIF, WebP, TIFF) by reading only the first 64 KiB before deciding whether to decode; files whose magic is not PNG, BMP, or PPM are no longer read whole. Perceptual grouping for PNG/BMP/PPM and the 64 KiB sampled-fingerprint fallback are unchanged.
