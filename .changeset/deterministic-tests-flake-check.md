---
"dialysis": patch
---

Test determinism: the alias-name fuzz test now enumerates every base×suffix combination exactly once against a catalog built once per test instead of rebuilding the full alias and category tables 500 times (which timed out at 30 s under load), the alias resolver looks up native category ids without constructing the root tables, and the catalog merge no longer clones every cleaner spec per category. A path that vanishes between directory listing and validation (a concurrent `clean`) is classified as a benign lost race during the scan phase too, so two racing `clean` runs no longer exit 3. Added `scripts/flake-check.sh` to run the unit and e2e suites N times and fail on any failure.
