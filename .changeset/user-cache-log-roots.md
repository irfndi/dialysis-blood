---
"dialysis": patch
---

Complete user cache and log root coverage behind explicit opt-in gates: `cache.user_all` (Linux, `--all-cache`) covers the whole validated `~/.cache` root through the fail-closed funnel while keeping the curated categories unchanged, skipping symlinks, report-only reserved roots and any path the validator refuses; `logs.user_all` (Linux, `--all-logs`) covers the standard user log roots (`~/.local/state`, `~/.local/share/*/logs`, `~/.local/share/*/*/logs`, `~/.config/*/logs`) through the same funnel. `/var/log` stays report-only. Refused and skipped items are reported in the clean output.
