---
"dialysis": patch
---

Fix the remaining high and medium findings from the DIAL-48 audit: scheduled jobs accept `--no-color`, systemd/launchd/schtasks generators honour month/day-of-month fields, `schedule edit`/`enable` report install failures, `schedule uninstall --purge` reports config write failures, invalid `--limit` is an error, `**/*` and `**/<glob>` rule patterns recurse, a lone `$` stays literal, disk-usage sizes include nested descendants, reserved `COM1..COM9`/`LPT1..LPT9` names are detected, `find -f` write failures exit 1, directory result reasons are printed in text output, `$$HOME/` exclusions expand without a double slash, glob `~/.cache`-style Gargantua paths classify as partial, and `q` quits from the TUI automation screen.
