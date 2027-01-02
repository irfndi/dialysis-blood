---
"dialysis": patch
---

Broaden `optimize` and close the drive-junk scanner gap: `mo optimize` refreshes the user MIME database and hicolor icon cache on Linux and the Explorer icon cache on Windows, while `dialysis optimize` also refreshes Finder icon services and enables `.DS_Store` prevention on network/USB volumes; privileged mole tasks stay report-only. Add `windows leftovers <app> --drive-junk` (CommonDriveJunkScanner): bounded two-level scan of user-writable AppData/LocalLow/VirtualStore roots for app-named folders, with blacklisted/questionable names skipped and every candidate validated by the fail-closed funnel before backup or removal.
