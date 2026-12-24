---
"dialysis": minor
---

Close the coverage TODO gaps on the shared safety model: refresh the coverage matrix now that Windows/macOS catalogs exist; add Linux system command categories (`system.apt`, `system.dnf`, `system.pacman`, `system.yum`, `system.flatpak`, `system.snap`, `system.nix`, `system.docker` report plus `--docker` gated prune) with exact-command previews and no `-y`/`--noconfirm`; add report-only coredump/log/shell-history/Windows admin-cache categories; add WebKitGTK, Telegram, Snap per-app, Wine `.msi`, editor `.obsolete` and Claude Code/Cursor Agent version selectors; add allow-listed `logs.user` and opt-in desktop-environment caches; extend Windows/macOS residuals (WER/Squirrel/updater/DirectX caches, app/game caches, report-only Windows admin caches, Homebrew autoremove, APFS snapshot report); extend fuzz/e2e coverage and protected-store negative tests; update README, `docs/coverage.md` and `docs/TODO.md` with explicit exclusions.
