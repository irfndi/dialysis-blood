# Dialysis scheduled cleanup — agent usage

Every schedule command accepts `--json` and prints one stable JSON object.
Exit codes: 0 ok, 1 runtime error, 2 usage/config error, 3 safety refusal,
4 partial (some items skipped or failed), 124 timeout.

## Propose, then apply

1. Read the current rules:

   ```sh
   dialysis schedule list --json
   ```

2. Build a candidate `schedule.toml` (same format as `~/.config/dialysis/schedule.toml`):

   ```toml
   [[rule]]
   name = "nightly"
   when = "daily 03:30"
   categories = ["tier-a"]
   exclude = []
   dry_run = true
   max_bytes = 1073741824
   min_age_days = 0
   notify = "error"
   enabled = true
   allow_system = false
   ```

3. Ask Dialysis for a no-write plan (diff, next runs, commands that would run):

   ```sh
   dialysis schedule plan --from candidate.toml --json
   ```

4. After the user approves, apply it and wire the OS scheduler entries:

   ```sh
   dialysis schedule apply --from candidate.toml --yes --json
   ```

The plan never writes files. `apply` writes the config atomically and installs
systemd user timers (Linux), launchd LaunchAgents (macOS) or Task Scheduler
entries (Windows). A cron line is available for plain cron via:

```sh
dialysis schedule emit --cron
```

## Running a rule

```sh
dialysis schedule run <name> --json          # dry-run by default
dialysis schedule run <name> --live --json   # honours the rule, deletes
```

The JSON result includes `rule`, `schedule_run_id`, `dry_run`, `status`,
`exit_code`, `freed_bytes`, `planned_bytes`, `max_bytes`, `budget_skipped`,
`items`, `categories` and `errors`. A scheduled invocation passes
`--scheduled` and uses the rule's `dry_run` flag.

## Safety caps

- New rules default to tier-A categories only; tier-B and tier-C categories
  must be named explicitly. System command categories additionally require
  `allow_system = true`.
- New rules default to `dry_run = true`. Creating a live rule (`--live`)
  requires `--yes`, and `run-now` is a dry-run unless `--live` (or
  `--scheduled`) is passed.
- Every run is capped by `max_bytes` (default 1 GiB; candidates that do not fit
  are reported in `budget_skipped`) and optional `min_age_days`.
- The safety whitelist (`~/.config/dialysis/whitelist`), the mole whitelist
  (`~/.config/mole/whitelist`) and protected paths are always honoured.
- Removal goes through the same fail-closed validator as `dialysis clean`;
  history is logged with the schedule run id.
- Removing or uninstalling a schedule leaves `~/.config/dialysis/schedule.toml`
  intact unless `--purge` is passed.

## Other commands

`list`, `add`, `edit`, `remove`, `enable`, `disable`, `install`, `uninstall`,
`logs`, `status`, `emit`. The TUI exposes the same rules on the Automation
screen (press `s`): next run, last result, `e` toggles and `r` runs now in
dry-run mode.
