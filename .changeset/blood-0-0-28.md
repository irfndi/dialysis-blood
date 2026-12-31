---
"dialysis": patch
---

Move the Blood toolchain pin from 0.0.25 to 0.0.28: `package.lock` now pins the v0.0.28 refs, commits and blake3 hashes for every Blood package; `package.blood` lists the directly referenced `terminal` and `ui.tokens` packages as deps (0.0.26+ rejects direct references to undeclared packages) and drops the now-invalid root `Grant` (direct deps cannot carry one); the README build-from-source notes and lock-pin eval cases reference the new toolchain.
