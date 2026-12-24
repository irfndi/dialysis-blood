---
"dialysis": minor
---

Drop-in compatibility phase 1: `mo`, `mole` and `bleachbit` alias symlinks created by `install.sh` and the packaging templates that dispatch the same binary by `argv[0]`; mole parity (`clean --dry-run/--debug/--whitelist`, `analyze`, `status`, `history --limit`, `MO_DEBUG`, `MO_NO_OPLOG`, read-only `~/.config/mole/whitelist` protection, honest refusals for unsupported commands, 0/1/124/130/143 exit codes); BleachBit flag parity (`--clean`, `--preview`, `--list-cleaners`, `--exclude`/`--except`, `--preset`, `--all-but-warning`, `--sysinfo`, `--debug-log`, cleaner-name aliases) with secure-erase flags refused; an ingestible rule-corpus loader (mcdu TOML, FreeMyDisk TOML, winapp2.ini) fenced by the existing fail-closed validation funnel, the MIT-licensed mcdu corpus bundled under `corpora/mcdu/`, a `dialysis rules` command, and new fuzz/unit/e2e coverage.
