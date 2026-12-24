# Changelog

All notable changes to Dialysis are documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
Releases are versioned with [Changesets](https://github.com/changesets/changesets).

## [Unreleased]

### Fixed
- Operations log (`history.jsonl`) records only real removals; `--dry-run`
  previews, refused and skipped items no longer append entries (#10).
- `status` "Last cleanup" reports the last run's total bytes and item count,
  not its final single file (#11).
- Symlinks inside allow-listed caches (Arch's `~/.cache/fontconfig`) are
  skipped as ordinary hygiene instead of safety refusals, so clean and
  `--dry-run` exit 0 (#12).
- BleachBit cleaner aliases are scoped to the cache roots their names imply
  (`npm.cache` → `~/.npm/_cacache`; `firefox.cache` → Firefox only) and the
  browser process guard is per browser, so a running Brave no longer blocks
  other browsers' cleaners (#13).
- TUI marks report-only categories as non-selectable `report only` rows and a
  dry-run confirm exits 0 instead of 4 for report-only or in-use categories
  (#14).
- README states Blood 0.0.21+ builds the tree and documents that
  `blood pkg lock` refreshes the pin commits in `package.lock` (#16).

### Changed
- Relicensed from MIT to the PolyForm Noncommercial License 1.0.0
  (`PolyForm-Noncommercial-1.0.0`): personal and other noncommercial use stays
  free, while commercial use, resale, or monetized distribution requires a
  paid commercial license (see `LICENSE-COMMERCIAL.md`, contact Irfandi M
  <join.mantap@gmail.com>). Updated package metadata, Homebrew, Scoop, and AUR
  manifests to match.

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

[0.0.1]: https://github.com/irfndi/dialysis-blood/releases/tag/v0.0.1
