---
"dialysis": patch
---

Document the pinned Blood toolchain (v0.0.29, read from the first `refs/tags/vX.Y.Z` in `package.lock` and installed in CI by `.github/actions/blood-setup`) and add `scripts/with-pinned-blood.sh`, which runs that exact binary from `~/.blood/toolchains/vX.Y.Z/blood` or prints the install command. `scripts/test-unit.sh`, `scripts/fuzz.sh` and `scripts/check-lock.sh` now resolve the pinned toolchain instead of whichever `blood` is on `PATH`, `scripts/preflight.sh` fails when the pinned toolchain is missing and warns when the local `blood` differs from the pin, and `scripts/sync-version.mjs` keeps the documented Blood version in README in sync with `package.lock`.
