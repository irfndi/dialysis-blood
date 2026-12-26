---
"dialysis": patch
---

Consolidate the duplicated DEFLATE/Huffman decoder into one shared `app.deflate` module used by archive/gzip inspection and PNG perceptual hashing, with direct coverage for raw and zlib streams.
