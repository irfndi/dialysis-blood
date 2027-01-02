---
"dialysis": patch
---

Install the drop-in aliases as copies of the binary instead of symlinks on every channel: `install.sh` copies the installed binary to `mo`, `mole` and `bleachbit` and its new `--uninstall` removes only alias files byte-identical to the installed binary, the Homebrew formula uses `bin.install "dialysis" => a`, and the AUR PKGBUILD installs the binary again under each alias path. The Scoop manifest's shims keep pointing at the `mo.exe`/`mole.exe`/`bleachbit.exe` copies in the Windows release zip. `scripts/check-packaging-aliases.sh` now rejects symlink-based aliases and requires the copy-based install, and the packaging workflow and e2e tests assert the aliases are regular files byte-identical to `dialysis`.
