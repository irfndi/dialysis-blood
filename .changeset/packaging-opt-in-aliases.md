---
"dialysis": patch
---

Make Homebrew, AUR and Scoop package aliases opt-in: the formula, PKGBUILD and Scoop manifest install only `dialysis` by default so linking never fails beside the real `mole` formula or existing `mole`/BleachBit packages. Document the opt-in `mo`/`mole`/`bleachbit` alias commands in Homebrew caveats, Scoop notes, PKGBUILD comments and the README, and extend `packaging.yml` to pre-seed conflicting binaries and assert `dialysis` lands on `PATH`.
