---
"dialysis": patch
---

Distribution channel hardening: fill the Homebrew formula, Scoop manifest and AUR PKGBUILD with the real v0.0.1 SHA-256 values, add `scripts/update-packaging.sh` (with `--check`) and a release-workflow PR step that regenerates all three manifests from `SHA256SUMS.txt`, add a `Packaging` workflow that verifies `brew install` (macOS), `scoop install` (Windows) and `makepkg` + `pacman -U` (Arch container), add an optional `Publish packaging` workflow for the tap, bucket and AUR, fix the PKGBUILD arch-specific sources/hashes, and document install and maintainer commands in the README.
