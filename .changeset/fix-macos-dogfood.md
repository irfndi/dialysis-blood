---
"dialysis": patch
---

Fix the macOS dogfooding findings: deduplicate overlapping macOS category roots (most-specific root owns a path) and enforce running-app guards at candidate level so `cache.user` never double-counts or deletes a running browser's cache; add macOS coverage for `~/.bun/install/cache`, `~/.cache` allow-list, ms-playwright-mcp, deno, T3 Code/LM Studio/Trae/OpenCode Electron caches, and an opt-in `rustup_toolchains` selector; make the TUI default to tier-1 categories only and require typing `delete` then Enter for permanent deletion; report the whole-directory total in `analyze`, scan once instead of twice, and accept `--no-color`.
