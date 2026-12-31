---
"dialysis": patch
---

Complete the two system-tool coverage partials. macOS adds `system.brew.cleanup` running the exact `brew cleanup --prune=all` next to `system.brew` (`brew autoremove`), both opt-in with `--system`, previewing the exact command and never passing `-y`. Docker's opt-in prune path now previews `docker system df` followed by `docker system prune`, requires `--docker --yes` before it executes, reports what `docker system df` said before pruning, and records that output on the prune category; it still never passes `-y` or `-f`.
