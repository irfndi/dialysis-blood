---
"dialysis": patch
---

`scripts/measure-coverage.py --update --check` now re-reads the updated coverage doc and validates it, so combining the flags reports success on a freshly fixed summary instead of checking stale text.
