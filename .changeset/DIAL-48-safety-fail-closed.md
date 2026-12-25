---
"dialysis": patch
---

Close fail-open safety gaps found by the DIAL-48 audit: `validate_root` now denies when the root access check errors; `versions:` selectors require a path-separator boundary before treating a symlink target as inside the declared root; `windows leftovers` refuses to run when the whitelist is unreadable, `windows undo` requires a separator boundary under the backup directory and validates `--id`, missing option values are errors, and a failed backup-manifest write no longer leaves an item marked backed-up; `mo purge` matches roots on component boundaries; unknown category ids resolve to an invalid index instead of `cache.user`.
