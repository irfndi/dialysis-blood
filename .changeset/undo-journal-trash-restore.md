---
"dialysis": patch
---

Trash-routed removals (`uninstall`, `purge`, `installers`, `--orphans` and TUI deletes) now append a schema-versioned entry to `undo.jsonl` in the state dir recording the original path, Trash copy and timestamp; the move is rolled back when the journal cannot be written. New `dialysis undo` lists the journal and `dialysis undo --id ID [--dry-run] [--json]` restores from the Trash back to the original path, refusing (exit 3) when the destination exists or the entry was already restored.
