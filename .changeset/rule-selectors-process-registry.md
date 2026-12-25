---
"dialysis": patch
---

Add shared rule selectors (`versions:<symlink>`, `obsolete`, `suffix:.ext`, `except:<name>`, `tool:<uv|go>`) evaluated through the fail-closed funnel, route the built-in AI/rustup version, editor `.obsolete` and Wine `.msi` guards through them, and add a per-OS process registry (`/proc`, `ps`, `tasklist`) where an unreadable process table forces a skip instead of deletion.
