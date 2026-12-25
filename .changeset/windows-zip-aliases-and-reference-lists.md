---
"dialysis": patch
---

- Windows release zip now ships `mo.exe`, `mole.exe` and `bleachbit.exe` copies of `dialysis.exe` alongside it (`scripts/package-windows-zip.sh`, used by the release workflow and verified by the Wine drop-in e2e), so a manual unzip gets `argv[0]` dispatch; Homebrew/AUR/Scoop manifests keep installing only `dialysis` with their own symlinks/shims.
- Bundle the MIT-licensed Win11Debloat and WinUtil reference app/package lists under `corpora/` with license files, provenance headers and attribution, and expose a read-only `uninstall --references [--json]` preview (mo/mole, native and macOS uninstall) that reports installed apps matching those lists on Windows, macOS and Linux without any automatic deletion.
