---
"dialysis": patch
---

Windows app inventory now runs one PowerShell invocation instead of three, using section markers with per-section try/catch so one failing source (registry, Store, Steam) still reports its "inventory unavailable" error without dropping the others. This saves roughly 0.4–1s per inventory/uninstall/leftovers call on Windows.
