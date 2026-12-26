---
"dialysis": patch
---

Skip the process-registry snapshot in `scan_rule` when a rule's `locking_processes` list is empty, so scanning a rule corpus no longer reads `/proc` once per rule.
