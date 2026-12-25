# Changelog

All notable changes to Dialysis are documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
Releases are versioned with [Changesets](https://github.com/changesets/changesets).

## [Unreleased]

## [0.0.2] - 2026-12-25

### Patch Changes

- 8932dd0: Add read-only archive browsing to `dialysis analyze --archives`: walk the scanned tree for zip, tar, tar.gz and tgz archives and report compressed/uncompressed totals and largest members in text, JSON and CSV, with corrupt/truncated notes and member, archive and inflate caps.
- 183b7ac: Analyzer, duplicate-finder and BleachBit parity wave 2:

  - `analyze` now reports apparent, allocated disk-block and hardlink-deduplicated sizes, accepts `--tree`, `--treemap`, `--csv` and an `--interactive` line-driven tree browser, and keeps `--json`.
  - `find dup` gains staged matching (`-s size|partial|hash`, `--partial-bytes`), `--same-basename`, `--max-file-size`, and an optional per-directory scan cache (`--use-cache` / `--cache-file`, `--refresh-cache`, `--no-cache`) with `cache_hits` in JSON.
  - BleachBit parity: desktop-environment caches/logs, Zoom/LibreOffice/VLC, Wine/winetricks temp and installer caches, shell/app history report-only roots, a Linux opt-in `cache.apps` catalog and extra browser roots, with cleaner-name aliases for the new names.
  - Coverage matrix refreshed (overall actionable 67.5%, BleachBit 68.8%) and TODO checkboxes updated; unit, fuzz and e2e coverage extended.

- 4d1395a: BleachBit remaining-cleaner parity:

  - Add a data-driven cleaner spec table mapping BleachBit cleaner ids to Dialysis categories, markers, platforms and roots; catalog roots and the `bleachbit` alias front-end now derive from the same table.
  - Teach the fail-closed scanner glob and single-file roots (for example `~/.adobe/Acrobat/*/Cache`, `~/.xine/catalog.cache`, `%LOCALAPPDATA%\Apple Computer\Safari\Cache.db`) so BleachBit path patterns are honored without broad parent deletes.
  - Cover the remaining actionable BleachBit cleaners: Adobe Reader, aMSN, ChatGPT/Codex, emesene, Flash Player, GL-117, Miro, Screenlets, SmartFTP, TeamViewer, Tremulous, Vuze, Warzone 2100, Windows Media Player and Xine opt-in caches/logs; report-only privacy roots for Gwenview, RealPlayer and Winamp; macOS Safari `Metadata Cache` and a new macOS opt-in `cache.apps` category.
  - Keep privacy-sensitive and registry-only cleaners report-only or excluded with a reason: `deepscan`, Paint, TortoiseSVN, WinRAR, WinZip, WordPad and Yahoo! Messenger are excluded; Windows MRU/cookies/history and macOS Safari/ChatGPT conversation data stay out of deletion.
  - Update the coverage matrix and TODO (BleachBit 86 Covered, 0 Missing, 100% actionable) and extend unit and e2e tests; refresh the macOS e2e fixture expectation for the `t3code-v2` Application Support cache (pre-existing red test on main).

- bd9c093: Close the last CLI compatibility coverage rows: read `~/.config/mole/whitelist_optimize` (read-only, merged into `mo optimize`, listed by `mo optimize --whitelist`), implement Czkawka's `-J`/`--smallest` ordering for `find big`, and mark interactive mole whitelist editors and BleachBit's `--update-winapp2` network updater as explicit exclusions in the coverage matrix.
- 91c23dd: Close the coverage TODO gaps on the shared safety model: refresh the coverage matrix now that Windows/macOS catalogs exist; add Linux system command categories (`system.apt`, `system.dnf`, `system.pacman`, `system.yum`, `system.flatpak`, `system.snap`, `system.nix`, `system.docker` report plus `--docker` gated prune) with exact-command previews and no `-y`/`--noconfirm`; add report-only coredump/log/shell-history/Windows admin-cache categories; add WebKitGTK, Telegram, Snap per-app, Wine `.msi`, editor `.obsolete` and Claude Code/Cursor Agent version selectors; add allow-listed `logs.user` and opt-in desktop-environment caches; extend Windows/macOS residuals (WER/Squirrel/updater/DirectX caches, app/game caches, report-only Windows admin caches, Homebrew autoremove, APFS snapshot report); extend fuzz/e2e coverage and protected-store negative tests; update README, `docs/coverage.md` and `docs/TODO.md` with explicit exclusions.
- f35fbc9: Add a deterministic coverage measurement harness (`scripts/measure-coverage.py`): parses the per-corpus coverage matrix, reports Covered/Partial/Missing/Excluded counts and actionable coverage per corpus and overall, refreshes the summary table with `--update`, and fails CI with `--check` when the summary is stale. Refresh `docs/coverage.md` to the measured baseline after PRs #17 and #23, document the matrix row format and update workflow, and add a cheap `coverage-matrix` CI job.
- 8411734: Expand Linux cleaner coverage with more browser/editor/developer tool caches, opt-in desktop/Flatpak/AUR build caches, and GPU shader caches; add the measurable coverage matrix and gap TODO.
- d16c595: Dogfooding fixes on Linux/Arch: the operations log now records only real removals (dry-run previews, refusals and skips no longer grow `history.jsonl`); `status` reports the last clean run's totals (`bytes · items · time`) instead of its final single file; symlinks inside allow-listed caches (Arch's `~/.cache/fontconfig` symlink farm) are skipped as ordinary hygiene rather than refused, so default clean/preview exits 0; BleachBit cleaner aliases are scoped to the cache roots their names imply (`npm.cache` no longer cleans all of `cache.devtools`) and the browser guard is per browser, so a running Brave does not block Firefox/Chrome cleaners; the TUI marks report-only categories as non-selectable `report only` rows and a dry-run confirm no longer exits 4 for them or for in-use browsers; README documents the Blood 0.0.21+ build and the `blood pkg lock` pin refresh.
- c2b983d: Drop-in readiness verification: `scripts/dropin-e2e.sh` installs the built binary through `install.sh` into a temp prefix, asserts the `mo`, `mole` and `bleachbit` aliases and dispatch, and drives the mole command surface (`clean --dry-run`, `analyze`/`analyse`, `status`, `history`, `uninstall --list`, `optimize`, `purge`, `installer`, `slim`, `completion`, honest refusals and exit codes), the BleachBit flags (`--clean`, `--preview`, `--list-cleaners`, `--preset`, `--except`, `--sysinfo`, `--debug-log`, refusals) and the Czkawka-compatible `find` tools and flags against a fixture home; CI runs it on Linux and under Wine (`--wine`). Fixes Windows `mo purge --paths` / `purge DIR` rejecting `~/.config/mole/purge_paths` and absolute roots as non-absolute, `find -E DEFAULT` exclusion globs not matching Windows separators, and `find` usage errors printing to stderr; accepts Czkawka's `image`, `music` and `video` subcommand names as aliases for `similar-images`, `same-music` and `similar-videos`. Adds BleachBit and Czkawka CLI-compatibility rows to `docs/coverage.md`, closes DD-16 and files TODO items DD-17..DD-19 for the remaining honest gaps. README presents Dialysis as a drop-in replacement for mole, BleachBit and Czkawka (what it replaces, install/alias one-liners, covered command surface, honest refusals, coverage numbers).
- ede7611: Drop-in compatibility phase 1: `mo`, `mole` and `bleachbit` alias symlinks created by `install.sh` and the packaging templates that dispatch the same binary by `argv[0]`; mole parity (`clean --dry-run/--debug/--whitelist`, `analyze`, `status`, `history --limit`, `MO_DEBUG`, `MO_NO_OPLOG`, read-only `~/.config/mole/whitelist` protection, honest refusals for unsupported commands, 0/1/124/130/143 exit codes); BleachBit flag parity (`--clean`, `--preview`, `--list-cleaners`, `--exclude`/`--except`, `--preset`, `--all-but-warning`, `--sysinfo`, `--debug-log`, cleaner-name aliases) with secure-erase flags refused; an ingestible rule-corpus loader (mcdu TOML, FreeMyDisk TOML, winapp2.ini) fenced by the existing fail-closed validation funnel, the MIT-licensed mcdu corpus bundled under `corpora/mcdu/`, a `dialysis rules` command, and new fuzz/unit/e2e coverage.
- 3cead13: Read-only Czkawka-compatible `find` family (`dialysis find <tool>`): `dup` (size + BLAKE3), `empty-folders`, `big`, `disk-usage`, `empty-files`, `temp`, `symlinks`, `broken`, `ext`, `bad-names`, `similar`, `recent`, with Czkawka flags `-d/-e/-E/-x/-P/-T/-R/-f`, `-m/-n/-A/--days/--depth`, JSON output to stdout and `-f`, read-only refusal of `-D/--delete-files`, plus unit/fuzz/e2e coverage and docs updates.
- d831abb: Fix the macOS dogfooding findings: deduplicate overlapping macOS category roots (most-specific root owns a path) and enforce running-app guards at candidate level so `cache.user` never double-counts or deletes a running browser's cache; add macOS coverage for `~/.bun/install/cache`, `~/.cache` allow-list, ms-playwright-mcp, deno, T3 Code/LM Studio/Trae/OpenCode Electron caches, and an opt-in `rustup_toolchains` selector; make the TUI default to tier-1 categories only and require typing `delete` then Enter for permanent deletion; report the whole-directory total in `analyze`, scan once instead of twice, and accept `--no-color`.
- 6268655: Fix the scheduled-cleanup test fixture on macOS so `cache.user` candidates
  match the catalog's per-app cache directory semantics, keeping the macOS CI
  suite green.
- 50b16d6: Milestone 1 of Dialysis: Linux-first CLI and TUI disk cleaner with a fail-closed path validator, dry-run previews from the same code path as deletion, JSONL history, seeded fuzz tests, end-to-end tests, a TLA+ safety model, and Lean 4 containment proofs.
- 0c859f7: Close Linux dogfooding coverage gaps: add alternate bun install caches (`~/.cache/.bun/install/cache`, `~/.cache/bun`), `~/.npm/_npx`, ffmpeg-sys/fframes crate caches, `~/.cache/gotmp`, `~/.cache/golangci-lint`, `~/.cache/blood`, `~/.cache/gh` and `~/.cache/omarchy` to `cache.devtools`; add opt-in `cache.headless_chrome` with process guard for headless Chrome and Chrome-for-Testing profile caches; prove hardlink and symlink safety in tests and extend the Linux e2e suite, coverage matrix, TODO and README.
- b24fed0: macOS dogfooding follow-up (#18–#21): the macOS `cache.devtools` catalog now carries the same per-app `~/.cache` allow-list as Linux (vite, bun/npm, compiler, cloud-CLI and language-manager caches); `analyze` reports `total_entries` and labels truncated output `top N of M` while keeping the whole-tree total; `--no-color` is documented and tested on `analyze`; TUI default selection is covered against the CLI tier-1 defaults and the PTY smoke test asserts tier-2 rows start unchecked; unit tests cover macOS root ownership dedupe and per-category running-app guards.
- 1d881d1: Close the macOS catalog residuals and the drop-in gaps that fit the safety model: generic Application Support cache leaves (`cache.app_support`) and sandbox container caches (`cache.containers`) with protected-bundle skips and per-app running guards (MAC-01); `installers` (header-validated `.dmg/.pkg/.mpkg/.iso/.xip`, Trash by default) and guarded project `purge` (MAC-04); `uninstall` with a Pearcleaner-style leftover map, bundle-id resolution from Info.plist, sensitive skip list, running-app guard and system-app refusal (MAC-06); `optimize` with QuickLook cache refresh, report-only DNS flush, explicit validated SQLite VACUUM and an opt-in `/Library/Caches` clean category (MAC-07); and the opt-in `audit gargantua` cross-check with a documented snapshot (DD-12). `mo` routes these commands on macOS.
- d53283d: Milestone 2: cross-platform cleaner catalogs for Windows and macOS on a shared fail-closed safety funnel. Adds compile-time OS detection with per-OS tier-A category sets (Windows `%TEMP%`, INetCache, Explorer, browser/Electron/dev-tool/Scoop/WinGet/Chocolatey caches and Recycle Bin; macOS `~/Library/Caches` allow-list, `~/Library/Logs`, `~/.Trash`, Xcode DerivedData, Homebrew cache, saved state), OS-aware path validation for Windows drive/UNC/verbatim/case-insensitive/junction semantics and macOS system-tree protections, Windows/macOS unit tests, macOS and Wine-based Windows end-to-end fixture tests, and an expanded CI matrix.
- c849675: Implement the remaining mole-compatible commands on the shared fail-closed funnel: `uninstall` (installed-app inventory, user-scoped app removal, validated leftover cleanup, trash routing), `optimize` (bounded user cache refresh plus report-only checks), `purge` (project build artifacts with age, nested-repo and deploy-key guards and `purge_paths` config), `installer` (header-validated `.dmg/.pkg/.exe/.msi/.deb/.rpm` cleanup), report-only `slim`, and `completion bash|zsh|fish` for both `mo`/`mole` and `dialysis`; every removal path validates roots/candidates, measures before deleting, logs to history and supports dry-run. Also adds unit/e2e coverage and refreshes the coverage matrix/TODO.
- e2dd553: Distribution channel hardening: fill the Homebrew formula, Scoop manifest and AUR PKGBUILD with the real v0.0.1 SHA-256 values, add `scripts/update-packaging.sh` (with `--check`) and a release-workflow PR step that regenerates all three manifests from `SHA256SUMS.txt`, add a `Packaging` workflow that verifies `brew install` (macOS), `scoop install` (Windows) and `makepkg` + `pacman -U` (Arch container), add an optional `Publish packaging` workflow for the tap, bucket and AUR, fix the PKGBUILD arch-specific sources/hashes, and document install and maintainer commands in the README.
- 4e35d1e: Make Homebrew, AUR and Scoop package aliases opt-in: the formula, PKGBUILD and Scoop manifest install only `dialysis` by default so linking never fails beside the real `mole` formula or existing `mole`/BleachBit packages. Document the opt-in `mo`/`mole`/`bleachbit` alias commands in Homebrew caveats, Scoop notes, PKGBUILD comments and the README, and extend `packaging.yml` to pre-seed conflicting binaries and assert `dialysis` lands on `PATH`.
- 91b3f23: Close the AN-04 finder gaps:

  - `find similar-images` computes a 64-bit difference hash from decoded grayscale pixels for PNG (std-only inflate), uncompressed 24/32-bit BMP and PPM/PGM, clusters by Hamming distance, and labels each group by method; the sampled-content fingerprint remains as a labelled fallback for formats it cannot decode.
  - `find broken` now validates content headers for dmg/pkg/mpkg/iso/xip, exe/msi, deb/rpm, zip/gz/xz/7z, pdf and png/jpeg/gif (reusing the installer header validators) and reports truncated or mislabelled files alongside dangling symlinks.
  - Unit tests, drop-in/e2e fixtures, TODO AN-04 and the coverage matrix were updated.

- 03641f9: Complete opt-in rule corpus ingestion: add a CleanerML XML loader for BleachBit cleaner files (vars, `delete`/path/search/glob/walk actions, OS filtering, privacy filtering, unsupported command/regex rejection) and harden the winapp2.ini loader (case-insensitive `%LocalAppData%`/`$LOCALAPPDATA`/`$APPDATA`/`%TEMP%`/`~/` macro expansion, `SpecialDetect`/`LangSecRef` handling, private-target filtering, per-target funnel drop counts). Add adversarial symlink/mixed-target/env-root tests, restrict env-derived scope roots to paths under home, document attribution and measured corpus coverage in `corpora/README.md`, `docs/coverage.md` and `docs/TODO.md`.
- 932fe71: Add shared rule selectors (`versions:<symlink>`, `obsolete`, `suffix:.ext`, `except:<name>`, `tool:<uv|go>`) evaluated through the fail-closed funnel, route the built-in AI/rustup version, editor `.obsolete` and Wine `.msi` guards through them, and add a per-OS process registry (`/proc`, `ps`, `tasklist`) where an unreadable process table forces a skip instead of deletion.
- 7665fce: Scheduled cleanup (UX + AX):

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

- f4e5e4a: Wave 3 coverage closure for non-BleachBit corpora:

  - `find` adds `similar-images`, `similar-videos`, `same-music`, `bad-extensions`, `video-optimizer` and `exif-remover` as read-only Czkawka-compatible tools (sampled content fingerprints, ID3 tags, magic-byte checks, MP4 bitrate sizing and EXIF detection).
  - `analyze --interactive` gains dua-style mark/delete (`m N`, `u N`, `d`) routed through the safety validator to Trash.
  - `status` adds read-only startup apps, services and `/proc` processes sections.
  - `uninstall --orphans` adds the Pearcleaner reverse-path lookup, matching leftover-map entries against installed apps and routing removals to Trash.
  - Windows imprint: installer cache and NVIDIA driver installers documented as report-only `report.windows` partials, and BCUninstaller firewall/audio/tracing/heap registry scanners excluded with report-only key coverage under `windows privacy`.
  - Coverage matrix refreshed (overall actionable 87.7%, only BleachBit rows remain missing) and TODO updated.

- 7bc69c0: Windows residuals: expanded app/dev/game-media caches, `--game-media` with a 90-day age guard, a read-only `windows` command for registry/Store/Steam uninstall inventory and vendor uninstaller invocation, backup/undo leftover scanning, and a report-only privacy trace list.
- 37854ea: - Windows release zip now ships `mo.exe`, `mole.exe` and `bleachbit.exe` copies of `dialysis.exe` alongside it (`scripts/package-windows-zip.sh`, used by the release workflow and verified by the Wine drop-in e2e), so a manual unzip gets `argv[0]` dispatch; Homebrew/AUR/Scoop manifests keep installing only `dialysis` with their own symlinks/shims.
  - Bundle the MIT-licensed Win11Debloat and WinUtil reference app/package lists under `corpora/` with license files, provenance headers and attribution, and expose a read-only `uninstall --references [--json]` preview (mo/mole, native and macOS uninstall) that reports installed apps matching those lists on Windows, macOS and Linux without any automatic deletion.

## [0.0.1] - 2026-12-24

### Added

- Blood 0.0.21 package (`package.blood`, `entry: app.main`) producing a single
  native `dialysis` binary.
- CLI subcommands `clean`, `analyze`, `status`, `history`, and `config` with
  derived parsing, global `--dry-run`, `--yes`, `--json`, `--verbose`,
  `--no-color`, plus `--gpu-shaders`, `--system`, `--only`, `--skip`.
- Linux tier-A catalog: allow-listed `~/.cache` directories, dev-tool caches,
  browser and Electron caches, user temp files older than 7 days, and the
  freedesktop trash matched by `.trashinfo`.
- Safety model: fail-closed declared-root allow-list, single path-validation
  funnel (absolute, no `..`/`.` components, control-character rejection,
  symlink and ancestor-symlink rejection, deny-list, mount-point check),
  size measurement before delete, dry-run from the same scan path, permanent
  clean with explicit confirmation, unreadable whitelist refusal, JSONL
  operations log, and no network/telemetry.
- Single-column `pkg/tui` terminal UI with category sizes, selection,
  dry-run toggle, review/confirm, and quit.
- Quality layers: Blood unit/property tests, seeded fuzz sweeps, end-to-end
  tests against the fixture binary, PTY TUI smoke test, a TLA+ safety state
  machine checked by everystate, and Lean 4 containment proofs.
- Distribution: `install.sh`, GitHub release workflow building Linux x64/arm64
  (native), Windows x64 (cross-linked from Linux with `lld` + `xwin`), and
  macOS arm64 (native `macos-latest`), with `SHA256SUMS.txt`; Homebrew formula
  template (Apple Silicon + Linux), Scoop manifest, and an AUR PKGBUILD note.
  Intel macOS (`macos-x64`) is not shipped in v0.0.1.
- Failure reporting: `scripts/report-failure.mjs` files or updates deduplicated
  GitHub issues with reproduction data from CI and scheduled fuzz runs.

[0.0.2]: https://github.com/irfndi/dialysis-blood/releases/tag/v0.0.2
[0.0.1]: https://github.com/irfndi/dialysis-blood/releases/tag/v0.0.1
