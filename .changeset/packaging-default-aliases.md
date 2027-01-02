---
"dialysis": patch
---

Install the drop-in aliases by default on every packaging channel: the Homebrew formula and AUR PKGBUILD now create `mo`, `mole` and `bleachbit` symlinks to `dialysis` and the Scoop manifest ships alias shims, so `brew install`, `scoop install` and `yay -S dialysis` give working drop-in commands with no manual symlinking. The "installs only dialysis / opt in yourself" caveats and notes are removed; if the official mole or BleachBit is installed too, the package manager reports the file conflict. `scripts/check-packaging-aliases.sh` now enforces the default-alias contract, and the packaging workflow and tests assert the aliases end up on `PATH`.
