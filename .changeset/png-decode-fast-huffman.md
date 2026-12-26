---
"dialysis": patch
---

Speed up PNG decoding for perceptual image hashes and the shared DEFLATE decoder: `app.deflate` now uses an 11-bit reversed-code Huffman lookup table with a canonical fallback and a faster LZ copy, and `app.imagehash` decodes PNG rows with one loop per filter type (filter 0 slice-copies the row). `find similar-images` outputs are unchanged.
