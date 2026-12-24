---
"dialysis": minor
---

Scheduled cleanup (UX + AX):

- New `dialysis schedule` family (`list`, `add`, `edit`, `remove`, `enable`,
  `disable`, `run-now`, `install`, `uninstall`, `logs`, `status`, `emit`,
  `plan`, `apply`) backed by one portable `~/.config/dialysis/schedule.toml`
  with cron or friendly `when` expressions, preset/category selection,
  per-rule `dry_run`, `max_bytes`, `min_age_days` and `notify` settings.
- Rules are wired to OS-native schedulers (systemd user timers with
  `Persistent=true` and `RandomizedDelaySec`, launchd LaunchAgents, Windows
  Task Scheduler) with `emit --cron` as a plain-cron fallback, and schedules
  survive reboot.
- Safety defaults: tier-A categories, dry-run first run, `--yes` required to
  create a live rule, per-run byte budget, explicit `allow_system` opt-in,
  whitelist/protected-path guards and schedule run-id logging.
- TUI Automation screen (press `s`) lists rules with next run and last result,
  toggles with `e`, and runs now in dry-run with `r`.
- Agent interface: stable `--json` schemas and exit codes on every
  subcommand, no-write `schedule plan --from FILE --json` + `schedule apply
  --yes`, structured run results, and `dialysis agent-doc` /
  `docs/agent-usage.md`.
