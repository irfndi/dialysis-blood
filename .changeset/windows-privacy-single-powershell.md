---
"dialysis": patch
---

Speed up `windows privacy` by querying all privacy and BCU registry keys in a single PowerShell invocation instead of one process per key (20 launches to 1), with per-key error isolation so a failing key does not drop the others. Output and entry ordering are unchanged.
