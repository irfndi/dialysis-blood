---
"dialysis": patch
---

Speed up PNG decoding for perceptual image hashes: the deflate decoder now uses a bit-buffered reader, a reversed-code Huffman lookup table with a paired-symbol fast path, and per-filter PNG row loops with a slice copy for filter 0. `find similar-images` outputs are unchanged.
