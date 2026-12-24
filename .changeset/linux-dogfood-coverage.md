---
"dialysis": minor
---

Close Linux dogfooding coverage gaps: add alternate bun install caches (`~/.cache/.bun/install/cache`, `~/.cache/bun`), `~/.npm/_npx`, ffmpeg-sys/fframes crate caches, `~/.cache/gotmp`, `~/.cache/golangci-lint`, `~/.cache/blood`, `~/.cache/gh` and `~/.cache/omarchy` to `cache.devtools`; add opt-in `cache.headless_chrome` with process guard for headless Chrome and Chrome-for-Testing profile caches; prove hardlink and symlink safety in tests and extend the Linux e2e suite, coverage matrix, TODO and README.
