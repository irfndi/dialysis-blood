---
"dialysis": patch
---

Speed up `find` image signature and EXIF reads by moving the prefix/tail byte buffer directly into the result instead of copying file bytes one at a time.
