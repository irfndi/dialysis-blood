---
"dialysis": minor
---

Milestone 2: cross-platform cleaner catalogs for Windows and macOS on a shared fail-closed safety funnel. Adds compile-time OS detection with per-OS tier-A category sets (Windows `%TEMP%`, INetCache, Explorer, browser/Electron/dev-tool/Scoop/WinGet/Chocolatey caches and Recycle Bin; macOS `~/Library/Caches` allow-list, `~/Library/Logs`, `~/.Trash`, Xcode DerivedData, Homebrew cache, saved state), OS-aware path validation for Windows drive/UNC/verbatim/case-insensitive/junction semantics and macOS system-tree protections, Windows/macOS unit tests, macOS and Wine-based Windows end-to-end fixture tests, and an expanded CI matrix.
