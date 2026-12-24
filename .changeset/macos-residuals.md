---
"dialysis": minor
---

Close the macOS catalog residuals and the drop-in gaps that fit the safety model: generic Application Support cache leaves (`cache.app_support`) and sandbox container caches (`cache.containers`) with protected-bundle skips and per-app running guards (MAC-01); `installers` (header-validated `.dmg/.pkg/.mpkg/.iso/.xip`, Trash by default) and guarded project `purge` (MAC-04); `uninstall` with a Pearcleaner-style leftover map, bundle-id resolution from Info.plist, sensitive skip list, running-app guard and system-app refusal (MAC-06); `optimize` with QuickLook cache refresh, report-only DNS flush, explicit validated SQLite VACUUM and an opt-in `/Library/Caches` clean category (MAC-07); and the opt-in `audit gargantua` cross-check with a documented snapshot (DD-12). `mo` routes these commands on macOS.
