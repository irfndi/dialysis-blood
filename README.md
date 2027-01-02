<p align="center">
  <img src="assets/banner.svg" alt="Dialysis banner" width="100%">
</p>

<p align="center">
  <a href="https://github.com/irfndi/dialysis-blood/actions/workflows/ci.yml"><img src="https://github.com/irfndi/dialysis-blood/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/version-v0.0.5-38bdf8" alt="Version v0.0.5">
  <img src="https://img.shields.io/badge/license-PolyForm--Noncommercial--1.0.0-green" alt="License PolyForm Noncommercial 1.0.0">
  <img src="https://img.shields.io/badge/written%20in-Blood-7dd3fc" alt="Written in Blood">
</p>

<p align="center">
  <strong>A fast, safe, source-available disk cleaner with a CLI and TUI.</strong><br>
  Written in <a href="https://blood-lang.org">Blood</a> — one native executable, no runtime, no telemetry.
</p>

Dialysis measures first and deletes only what it can prove is safe: every
removal passes one fail-closed path validator that checks a declared allow-list
root, rejects `..` and relative components, rejects symlinks and symlinked
ancestors, and re-validates at the deletion boundary. Dry-run previews come
from the exact same scan that performs real deletion.

> **Milestone 2** covers Linux, Windows, and macOS tier-A catalogs with one
> shared fail-closed safety funnel: allow-listed user caches, dev-tool caches,
> browser/Electron caches, user temp files older than 7 days, and OS trash
> (freedesktop Trash, macOS `~/.Trash`, Windows Recycle Bin). Commands stay the
> same on every OS. The mole-compatible front-end also ships `uninstall`,
> `optimize`, `purge`, `installer`, report-only `slim`, and shell `completion`
> on top of the same validation funnel, dry-run preview, size-before-delete
> measurement and operations log. On macOS these commands add native
> `installers`, `uninstall` (Pearcleaner-style leftover map), `optimize` and
> `purge` entry points over the same funnel.

---

## Hero

### Interactive TUI

![Dialysis TUI](assets/tui.svg)

Single-column category list with live sizes, selection, dry-run toggle
(default **on**), review/confirm, and quit. Built on Blood's `pkg/tui`.
The TUI preselects only tier-1 default-on categories, marks tier-2 opt-in
categories as opt-in (unchecked), and a permanent-delete confirmation requires
typing `delete` then Enter (dry-run confirmation stays a single key).
Report-only (`report.*`) rows are labelled `report only` and cannot be
selected, matching the CLI's `✗ report only`; a dry-run confirm exits `0`.

### `dialysis clean --dry-run`

![dialysis clean --dry-run](assets/clean-dry-run.svg)

### ASCII demo

```text
$ dialysis clean --dry-run
Dialysis clean · Linux · dry run
  ✓ cache.user              5 items  3.5 MB
  ✓ cache.devtools          2 items 15.2 MB
  ✓ cache.browsers          2 items  5.5 MB
  ✓ cache.electron          1 items  1.2 MB
  ✓ trash                   2 items  3.6 MB
Next: 29.0 MB across 5 categories. Re-run without --dry-run to remove.

$ dialysis clean --yes
Dialysis clean · Linux
  ✓ cache.user              5 items  3.5 MB
  ✓ cache.devtools          2 items 15.2 MB
  ...
Total: 29.0 MB freed across 5 categories.

$ dialysis analyze ~ --json | jq '.scan_status, .total_bytes'
"complete"
123456789
```

---

## Install

Binaries are the primary channel: Blood compiles to a single native executable.

Supported release assets for **v0.0.5**: `linux-x64`, `linux-arm64`,
`windows-x64`, and `macos-arm64` (Apple Silicon). Linux assets are built on
Ubuntu 22.04 runners and require at most glibc 2.35 (Ubuntu 22.04 LTS and
newer). Intel macOS (`macos-x64`) is not built: `macos-13` runners are retired,
Blood cannot link `macos-x64` from Linux, and it is deferred to a later release.

### One-line script (Linux & macOS arm64)

```sh
curl -fsSL https://raw.githubusercontent.com/irfndi/dialysis-blood/main/install.sh | sh
```

The script detects your OS/arch, downloads `dialysis-<os>-<arch>.tar.gz` from
GitHub Releases, verifies it against `SHA256SUMS.txt`, and installs to
`~/.local/bin/dialysis`. If `SHA256SUMS.txt` cannot be downloaded or lacks the
asset, it aborts instead of installing unverified (pass `--no-verify` to skip
verification explicitly). It refuses unsupported combinations such as Intel
macOS. Options:

```sh
# Pin a version and a prefix
curl -fsSL https://raw.githubusercontent.com/irfndi/dialysis-blood/main/install.sh | sh -s -- --version v0.0.5 --prefix /usr/local/bin
```

### Homebrew (macOS arm64 & Linux x64/arm64)

Once the tap is published (`irfndi/homebrew-tap`, see maintainer steps below):

```sh
brew install irfndi/tap/dialysis
```

Install the checked-in formula from a checkout without publishing the tap by
creating it locally:

```sh
tap_dir="$(brew --repository)/Library/Taps/irfndi/homebrew-tap"
mkdir -p "$tap_dir/Formula"
cp packaging/homebrew/dialysis.rb "$tap_dir/Formula/dialysis.rb"
brew install --formula irfndi/tap/dialysis
```

Both install only the `dialysis` binary so `brew install` and linking never
collide with an existing `mole` or BleachBit installation. Intel macOS is not
supported by v0.0.5.

To opt into the `mo`, `mole`, and `bleachbit` drop-in aliases (the formula
prints this in its caveats), symlink them to the installed binary:

```sh
brew_prefix="$(brew --prefix)"
ln -sf "$brew_prefix/bin/dialysis" "$brew_prefix/bin/mo"
ln -sf "$brew_prefix/bin/dialysis" "$brew_prefix/bin/mole"
ln -sf "$brew_prefix/bin/dialysis" "$brew_prefix/bin/bleachbit"
```

Remove those symlinks before installing the official `mole` or `bleachbit`
formula. Alternatively, call `dialysis` with `DIALYSIS_FRONTEND=mo` (or
`bleachbit`) to select a front-end without creating an alias.

### Scoop (Windows)

Once the bucket is published (`irfndi/scoop-bucket`, see maintainer steps below):

```powershell
scoop bucket add irfndi https://github.com/irfndi/scoop-bucket
scoop install dialysis
```

Or install the checked-in manifest from a checkout:

```powershell
scoop install .\packaging\scoop\dialysis.json
```

The manifest installs only the `dialysis` command by default (`scoop` shows
opt-in alias steps in the package notes) so it never overwrites an existing
`mo`, `mole`, or `bleachbit` shim. To opt in, copy the binary under the alias
name into Scoop's shims directory:

```powershell
$src = Join-Path (scoop prefix dialysis) "dialysis.exe"
"mo", "mole", "bleachbit" | ForEach-Object {
  Copy-Item -Force $src (Join-Path "$env:USERPROFILE\scoop\shims" "$_.exe")
}
```

Remove the copied aliases before installing the official mole or BleachBit.

The Windows binary ships the same CLI, TUI, and tier-A Windows catalog
(`clean`, `analyze`, `find`, `schedule`, `windows`, `status`, `history`,
`config`), with admin-only system categories intentionally out of scope.
`dialysis windows` adds a read-only registry/Store/Steam app inventory,
vendor uninstaller invocation, guarded leftover scan with backup/undo, and a
report-only privacy view.

For a manual install without Scoop, download `dialysis-windows-x64.zip`,
unzip it anywhere and run `dialysis.exe`. The archive ships `mo.exe`, `mole.exe`
and `bleachbit.exe` as copies of `dialysis.exe` next to it, so `argv[0]`
dispatch works from the unzipped folder too. Package managers (Homebrew, AUR,
Scoop) keep installing only `dialysis` and create their own symlinks/shims;
they do not install the copies.

### AUR (Arch Linux)

Once the AUR package is published (maintainer step below):

```sh
yay -S dialysis      # or: paru -S dialysis
```

The PKGBUILD in [`packaging/aur/PKGBUILD`](packaging/aur/PKGBUILD) supports
`x86_64` and `aarch64`. It installs only `/usr/bin/dialysis` so it never
conflicts with an existing `mole` or `bleachbit` package. Opt into the
`mo`/`mole`/`bleachbit` aliases by symlinking them yourself:

```sh
sudo ln -sf /usr/bin/dialysis /usr/local/bin/mo
sudo ln -sf /usr/bin/dialysis /usr/local/bin/mole
sudo ln -sf /usr/bin/dialysis /usr/local/bin/bleachbit
```

### Maintainer steps: updating and publishing channels

All three manifests are generated from the release's `SHA256SUMS.txt`:

```sh
scripts/update-packaging.sh v0.0.5                      # fetch from GitHub Releases
scripts/update-packaging.sh v0.0.5 path/to/SHA256SUMS.txt
scripts/update-packaging.sh --check v0.0.5 path/to/SHA256SUMS.txt
```

The release workflow runs the script after publishing the GitHub Release and
opens a PR with any manifest changes. The `.github/workflows/packaging.yml`
workflow verifies every channel in CI: `brew install` on macOS, `scoop install`
on Windows, and a full `makepkg` build + `pacman -U` install in an
`archlinux:base-devel` container. Use its **Run workflow** dispatch with a tag
input to re-verify a published release.

Publishing is optional and driven by **Actions → Publish packaging**:

1. Create the tap and bucket repositories once (public):
   ```sh
   gh repo create irfndi/homebrew-tap --public --description "Homebrew tap for Dialysis"
   gh repo create irfndi/scoop-bucket --public --description "Scoop bucket for Dialysis"
   ```
2. Run the **Publish packaging** workflow with the release tag and
   `homebrew,scoop` channels. Add a `PACKAGING_PUSH_TOKEN` repository secret
   (PAT with `contents:write` on those two repos) unless the default
   `GITHUB_TOKEN` has access to them. It copies
   `packaging/homebrew/dialysis.rb` → `Formula/dialysis.rb` in `homebrew-tap`
   and `packaging/scoop/dialysis.json` → `bucket/dialysis.json` in
   `scoop-bucket`.
3. AUR requires an AUR account and SSH key registered at
   <https://aur.archlinux.org>. Add the private key as the
   `AUR_SSH_PRIVATE_KEY` repository secret and dispatch **Publish packaging**
   with `aur` in the channels. It pushes `PKGBUILD` and `.SRCINFO` to
   `ssh://aur@aur.archlinux.org/dialysis.git`. Manual equivalent:
   ```sh
   git clone ssh://aur@aur.archlinux.org/dialysis.git
   cp packaging/aur/PKGBUILD dialysis/ && cd dialysis
   makepkg --printsrcinfo > .SRCINFO
   git add PKGBUILD .SRCINFO && git commit -m "dialysis 0.0.5" && git push
   ```

### winget

A winget manifest can wrap the same `dialysis-windows-x64.zip` release asset
(`ManifestVersion: 1.6.0`, `InstallerType: zip`, `NestedInstallerType: portable`).
Publishing to `microsoft/winget-pkgs` is a manual step requiring a fork and PR.

### Build from source

Requires the pinned Blood toolchain, **v0.0.29** (the first `refs/tags/vX.Y.Z`
in `package.lock`; CI installs the same version through
`.github/actions/blood-setup`), and Clang 16+. Install that exact version:

```sh
curl -fsSLO https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh && sh install.sh --version 0.0.29
export PATH="$HOME/.blood/bin:$PATH"
blood pkg fetch
blood build -o dialysis
./dialysis --version
```

`scripts/with-pinned-blood.sh` runs the pinned binary from
`~/.blood/toolchains/vX.Y.Z/blood` directly (and prints the install command
when it is missing), so local builds and tests do not depend on whichever
Blood release `blood` on `PATH` points at:

```sh
./scripts/with-pinned-blood.sh pkg fetch
./scripts/with-pinned-blood.sh build -o dialysis
```

The checked-in `package.lock` is current for Blood 0.0.29, and
`node scripts/sync-version.mjs` keeps the version documented here in sync with
that pin. `blood pkg lock` resolves the `tui`/`terminal` packages against the
Blood repo and rewrites the pinned commits there when your Blood version
points at different package revisions; that is a local lock refresh, not a
repository change — revert `package.lock` unless you intend to update the pin.

---

## Drop-in replacement

Dialysis replaces three popular cleaner CLIs with one signed-flag safety funnel
and one binary. `install.sh` (Linux/macOS) installs `mo`, `mole` and
`bleachbit` next to `dialysis`; the Homebrew formula, AUR PKGBUILD and Scoop
manifest install only `dialysis` by default so they never collide with an
existing `mole` or BleachBit, and document how to opt into the aliases. The
binary checks `argv[0]` (or `DIALYSIS_FRONTEND`) and switches front-end, so
existing scripts keep working unchanged. Version probes stay compatible too:
`mo --version` and `mole --version` print `mole 0.0.5 (Dialysis compatibility
front-end)`, and `bleachbit --version` prints `bleachbit 0.0.5 (Dialysis
compatibility front-end)`.

| Replaces | Invoke as | Installed by | Notes |
|---|---|---|---|
| mole (`mo` / `mole`) | `mo clean --dry-run`, `mole status` | `install.sh` symlinks; Windows zip copies; opt-in alias elsewhere | reads `~/.config/mole/whitelist` and `purge_paths` read-only; honours `MO_DEBUG` and `MO_NO_OPLOG` |
| BleachBit CLI (`bleachbit`) | `bleachbit --preview firefox.cache` | `install.sh` symlink; Windows zip copy; opt-in alias elsewhere | accepts BleachBit cleaner names (`firefox.cache`, `system.tmp`, ...) and native category ids |
| Czkawka CLI (`czkawka_cli`) | `dialysis find dup -d ~/Downloads` | `dialysis find` subcommand | Czkawka flag names (`-d`, `-e`, `-E`, `-x`, `-P`, `-T`, `-R`, `-f`, `-m`, `-n`, `-A`, `-s`); `find image`/`music`/`video` map to the media finders |

```sh
curl -fsSL https://raw.githubusercontent.com/irfndi/dialysis-blood/main/install.sh | sh   # dialysis + mo, mole, bleachbit
brew install irfndi/tap/dialysis                                                          # Homebrew/AUR/Scoop: dialysis only; opt in to aliases
ln -sf "$(command -v dialysis)" ~/.local/bin/mo                                          # existing binary? alias it yourself
```

**mole command surface**: `clean [--dry-run|-n] [--whitelist] [--debug]`,
`uninstall --list|<app> [--dry-run] [--with-data|--keep-data] [--permanent]`,
`optimize [--dry-run] [--whitelist]`, `purge [DIR ...] [--paths] [--dry-run]
[--include-empty] [--permanent]`, `installer [--dry-run]`, report-only `slim`,
`analyze`/`analyse [PATH] [--json]`, `status [--json]`, `history [--json]
[--limit 1..200]`, `completion bash|zsh|fish`.

**BleachBit flag surface**: `--clean`/`-c`, `--preview`/`-p`, `--list-cleaners`/`-l`
(+ `--json`), `--preset`, `--all-but-warning`, `--except`/`--exclude NAME`,
`--sysinfo`, `--debug`, `--debug-log FILE`, `--no-delete-confirmation`,
`--version`/`-v`, plus harmless no-ops (`--no-uac`, `--no-first-start`, ...).

**Czkawka-compatible finders**: `find dup`, `empty-folders`, `big`,
`disk-usage`, `empty-files`, `temp`, `symlinks`, `broken`, `ext`, `bad-names`,
`similar`, `recent`, `similar-images`, `similar-videos`, `same-music`,
`bad-extensions`, `video-optimizer`, `exif-remover` — all read-only.
`similar-images` decodes PNG, uncompressed 24/32-bit BMP and binary PPM/PGM
pixels into a 64-bit perceptual difference hash (dHash) and clusters images
within Hamming distance 4, falling back to a sampled content fingerprint for
other formats. `broken` reports dangling symlinks plus files whose content
header or trailing marker is truncated or contradicts the extension (PNG,
JPEG, GIF, PDF, ZIP, gzip, xz, 7z, DMG, PKG/MPKG, ISO and XIP).

**Honest refusals** exit `1` with a one-line reason and change nothing, instead
of silently succeeding: mole `touchid`, `update`, `remove` and `clean --external
PATH`; BleachBit `--shred`, `--overwrite`, `--wipe-empty-space`/`--wipe-free-space`,
`--gui`, `--update-winapp2`, `--comms-check`, `--context-menu`; Czkawka
`find -D`/`--delete-files` (the finders never delete). Alias exit codes follow
each tool's contract: `0` ok, `1` usage/validation/refusal, `124` child timeout,
`130`/`143` on SIGINT/SIGTERM.

**Coverage**: the corpus matrix in [`docs/coverage.md`](docs/coverage.md) is
**100.0% actionable** across mole (macOS/Linux/Windows), BleachBit,
BCUninstaller, cleanmgr, CCleaner, Czkawka, Stacer, gdu/dust/dua, package
managers, Pearcleaner and the Win11Debloat/WinUtil reference lists. With the
CLI-compatibility rows included the overall matrix is **100.0% actionable**
and **93.2% weighted** (352 rows: 265 covered, 42 partial, 0 missing, 45
excluded); remaining partials and exclusions are tracked in
[`docs/TODO.md`](docs/TODO.md).

---

## Usage

```sh
dialysis                       # interactive TUI (requires a TTY; otherwise help)
dialysis clean [category ...]  # clean selected categories (default: tier A)
dialysis analyze [path]        # read-only disk usage breakdown
dialysis find <tool> -d DIR    # read-only Czkawka-compatible finders (dup, big, temp, ...)
dialysis status                # read-only snapshot (disk, top consumers, last cleanup)
dialysis history               # show the operations log
dialysis config                # show roots, allow-list and whitelist
dialysis installers|purge|uninstall|optimize   # macOS operations (see --help)
dialysis audit gargantua --rules-dir DIR       # Gargantua macOS cross-check
```

### Commands

| Command | Purpose | Key flags | Deletes? |
|---|---|---|---|
| `clean [category ...]` | Remove safe, rebuildable caches/temps/trash | `--dry-run`, `--yes/-y`, `--only <cat>`, `--skip <cat>`, `--gpu-shaders`, `--all-cache`, `--all-logs`, `--system`, `--docker`, `--json`, `--verbose/-v`, `--debug`, `--no-color`, `--mole-whitelist`, `--rules-path FILE` | Yes, permanently, after confirmation |
| `analyze [path]` | Directory tree sizes and largest files with apparent vs allocated disk bytes and hardlink dedupe; bounded parallel walk with deterministic output, dust-style bars, and read-only archive browsing with `--archives` | `--depth N`, `--top N`, `--largest N`, `--threads N`, `--tree`, `--treemap`, `--interactive`, `--csv`, `--json`, `--archives`, `--no-color` | No |
| `find <tool> -d DIR ...` | Czkawka-compatible finders (`dup`, `empty-folders`, `big`, `disk-usage`, `empty-files`, `temp`, `symlinks`, `broken`, `ext`, `bad-names`, `similar`, `recent`, `similar-images`, `similar-videos`, `same-music`, `bad-extensions`, `video-optimizer`, `exif-remover`) | `-d`, `-e`, `-E`, `-x`, `-P`, `-T`, `-R`, `-f`, `-m`, `-n`, `-A`, `-s size/partial/hash`, `--same-basename`, `--max-file-size`, `--partial-bytes`, `-Z`, `--prehash-cache`, `--cache-file`, `--use-cache`, `--refresh-cache`, `--no-cache`, `--days`, `--depth`, `--json` | No (delete flags refused) |
| `status` | Disk free/total, top cache consumers, last cleanup total (`bytes · items · time` of the last run) | `--json`, `--watch`, `--interval 2s` | No |
| `history` | Operations log from `history.jsonl` (real removals only) | `--json`, `--limit N` | No |
| `undo` | List Trash-routed removals from `undo.jsonl` and restore one from the Trash back to its original path | `--id ID`, `--list`, `--dry-run/-n`, `--json` | Moves the Trash copy back to where it came from |
| `config` | Declared roots, allow-list categories, whitelist status | `--json` | No |
| `windows <subcommand>` | Windows app inventory, vendor uninstall, backed-up leftovers with undo (`--drive-junk` adds a bounded user-writable AppData/VirtualStore scan), report-only privacy view | `inventory`, `uninstall`, `leftovers`, `undo`, `privacy`; `--json`, `--dry-run`, `--yes`, `--drive-junk` | `leftovers --yes` only, inside the funnel; `inventory`/`privacy` never delete |
| `rules --rules-path FILE` | Parse and validate a rule corpus (mcdu TOML, FreeMyDisk TOML, winapp2 INI, CleanerML XML) | `--rules-path` (repeatable), `--json` | No |
| `schedule <subcommand>` | Scheduled cleanup rules in `~/.config/dialysis/schedule.toml` wired to systemd user timers, launchd or Task Scheduler | `list`, `add`, `edit`, `remove`, `enable`, `disable`, `run-now`, `install`, `uninstall`, `logs`, `status`, `emit --cron`, `plan`, `apply`; `--when`, `--categories`, `--dry-run`/`--live`, `--max-bytes`, `--min-age-days`, `--notify`, `--json` | Yes when a live rule runs; rules start dry-run |
| `agent-doc` | Print the agent-facing plan/apply flow and safety caps | — | No |
| `installers` | macOS installer files (`.dmg/.pkg/.mpkg/.iso/.xip`) with header validation | `--dry-run/-n`, `--yes/-y`, `--permanent`, `--path DIR`, `--json` | Yes, to Trash by default |
| `purge [DIR ...]` | Project build artifacts with age, nested-repo, empty and deploy-key guards | `--paths`, `--dry-run/-n`, `--yes/-y`, `--include-empty`, `--permanent`, `--min-age-days N`, `--json` | Yes, to Trash by default |
| `uninstall <APP>` | User `.app` bundle plus Pearcleaner-style leftovers (sensitive paths skipped); `--orphans` reverse-path scan; `--references` read-only preview against bundled MIT reference lists | `--list`, `--references`, `--orphans`, `--dry-run/-n`, `--with-data`, `--keep-data`, `--permanent`, `--yes/-y`, `--json` | Yes, to Trash by default (`--references` never removes) |
| `optimize` | QuickLook thumbnail/icon-services refresh and `.DS_Store` prevention, DNS/SQLite/package/admin reports, opt-in `/Library/Caches` (Linux/Windows `mo optimize` refresh their own user caches) | `--dry-run/-n`, `--system`, `--vacuum PATH`, `--whitelist`, `--json` | Only user-level cache refresh/preferences and explicit `--vacuum` |
| `audit gargantua` | Read-only macOS catalog cross-check against user-supplied Gargantua YAML | `--rules-dir DIR`, `--json` | No |

### Archive browsing (`analyze --archives`)

`dialysis analyze PATH --archives` walks `PATH` read-only and inspects the
`.zip`, `.tar`, `.tar.gz` and `.tgz` archives it finds, reporting each
archive's compressed and uncompressed totals and its largest members. The
report is included in the default text output, in `--json` under `archives`,
and in `--csv` as `archive` and `archive-member` rows. Archives are never
extracted or modified. Corrupt or truncated archives are reported with
`status` (`corrupt` or `partial`) and a `note`, and the scan continues. Work is
capped at 32 MiB per archive read, 200 archives per scan, 5000 members per
archive and 64 MiB of decompressed tar data per gzip archive; hitting a cap is
noted on that archive. bzip2 and xz archives are not scanned.

The catalog is selected from Blood's compile-time OS detection (`std.os`), so
the same binary source produces the Linux, Windows, or macOS tier-A set. The
safety funnel, dry-run/confirm flow, JSONL history, and report schema are
identical across all three.

Global behavior: `--dry-run` (or `DIALYSIS_DRY_RUN=1`) prints the plan and
removes nothing. Without `--dry-run`, an interactive TTY shows the plan and
asks `Proceed? [y/N]`; non-interactive use requires `--yes`. `NO_COLOR` is
respected.

### Exit codes

| Code | Meaning |
|---|---|
| `0` | Success |
| `1` | Runtime error |
| `2` | Usage error (unknown command/flag/category) |
| `3` | Refused: validation or safety (root, failed validator, unreadable whitelist, missing `--yes` non-interactively) |
| `4` | Partial: a clean skipped a category or item (an in-use browser, an opt-in command, a rule that refused); a `--dry-run` preview of skipped or report-only categories still exits `0` |
| `124` | A child command timed out (`DIALYSIS_COMMAND_TIMEOUT_SEC` / `MO_COMMAND_TIMEOUT_SEC`) |
| `130` / `143` | Terminated by SIGINT / SIGTERM (default signal disposition) |

`--json` prints a single stable object per command; `items` are arrays of
`{category, path, bytes, status, reason}`.

### Scheduled cleanup (UX + AX)

`dialysis schedule` (also `mo schedule`) stores rules in one portable file,
`~/.config/dialysis/schedule.toml`:

```toml
[[rule]]
name = "nightly"
when = "daily 03:30"           # or "weekly sun 04:00", "hourly", or a 5-field cron
categories = ["tier-a"]        # preset (tier-a, tier-b, tier-c, all) or category ids
exclude = ["cache.browsers"]   # ids or presets to subtract
dry_run = true                 # first run defaults to preview
max_bytes = 1073741824         # per-run budget
min_age_days = 0               # optional age guard
notify = "error"               # none | error | summary
enabled = true
allow_system = false           # tier-C/system commands need explicit opt-in
```

```sh
dialysis schedule add nightly --when "daily 03:30" --categories tier-a
dialysis schedule list
dialysis schedule run-now nightly            # dry-run unless --live
dialysis schedule edit nightly --live        # after reviewing the preview
dialysis schedule emit --cron                # plain-cron fallback line
dialysis schedule logs --json
dialysis schedule status
```

`schedule install` / `add` wire the OS-native scheduler and schedules survive
reboot: **systemd user timers** on Linux (`Persistent=true`,
`RandomizedDelaySec=10m`), **launchd LaunchAgents** on macOS, and **Task
Scheduler** (`schtasks`) on Windows. `emit --cron` prints an equivalent
crontab line for users who prefer plain cron. Removal leaves the config intact
unless `--purge` is passed.

The interactive TUI has an **Automation** screen (press `s`): it lists rules
with next-run time and last result; `e` toggles a rule and `r` runs it now in
dry-run mode.

**Agents (AX):** every subcommand supports `--json` with stable schemas and
exit codes. `dialysis schedule plan --from candidate.toml --json` returns a
no-write diff plus next runs and the commands that would run; after user
approval, `dialysis schedule apply --from candidate.toml --yes --json` applies
it. `dialysis schedule run <name> --json` returns structured results
(`freed_bytes`, `items`, `errors`, `budget_skipped`, `schedule_run_id`). The
full flow and safety caps are in [docs/agent-usage.md](docs/agent-usage.md),
also available from the binary with `dialysis agent-doc`.

New rules default to tier-A categories, a dry-run first run, a per-run
`max_bytes` budget, and full history logging with the schedule run id. The
safety whitelist, mole whitelist and protected paths are always honoured.

### Drop-in aliases (`mo`, `mole`, `bleachbit`)

`install.sh` installs symlinks named `mo`, `mole` and `bleachbit` next to
`dialysis`; the Windows release zip ships `mo.exe`, `mole.exe` and
`bleachbit.exe` copies for manual unzip installs. The Homebrew formula, AUR
PKGBUILD and Scoop manifest install only `dialysis` by default (avoiding
collisions with existing `mole`/BleachBit packages) and document how to opt
into the aliases. The same binary inspects `argv[0]` (or
`DIALYSIS_FRONTEND=mo|bleachbit`) and switches front-end.

**mole (`mo` / `mole`)**: `clean [--dry-run|-n] [--debug] [--whitelist]`,
`uninstall --list|--references|--orphans|<app> [--dry-run] [--with-data|--keep-data] [--permanent]`,
`optimize [--dry-run] [--whitelist]`, `purge [DIR ...] [--paths] [--dry-run]
[--include-empty] [--permanent] [--min-age-days N]`, `installer [--dry-run]
[--permanent]`, report-only `slim`, `analyze`/`analyse [PATH] [--json]`,
`status [--json]`, `history [--json] [--limit 1..200]`, `completion
bash|zsh|fish`, `--help`, `--version`. `~/.config/mole/whitelist` (line
patterns with `*`/`?` globs, `~`/`$HOME` prefixes, `#` comments, format header)
and `~/.config/mole/purge_paths` are read read-only; `mo clean --whitelist`
lists the whitelist. `MO_DEBUG=1` enables debug output and `MO_NO_OPLOG=1`
disables the operations log. `purge` enforces age, nested-repo and deploy-key
guards; `installer` validates file headers before selection; `uninstall`
removes user-scoped app entries plus validated leftover data and honest-refuses
system/vendor uninstallers; all removals go to the trash unless `--permanent`
is given. `uninstall --references [--json]` previews installed apps that match
the bundled MIT Win11Debloat and WinUtil reference lists (Store/WinGet ids,
registry names and, where applicable on macOS/Linux, installed app names) and
never deletes anything. On macOS these four commands route to the macOS implementations
(installer header validation for `.dmg/.pkg/.mpkg/.iso/.xip`, bundle-id
leftover map with sensitive skips, QuickLook/icons/.DS_Store optimize, and the
opt-in `system.caches` category). Unsupported commands (`touchid`, `update`,
`remove`, `clean --external`) exit 1 with a one-line "not implemented" message
and change nothing.

**BleachBit (`bleachbit`)**: `--clean/-c`, `--preview/-p`, `--list-cleaners/-l`,
`--preset`, `--all-but-warning`, `--except`/`--exclude NAME`, `--sysinfo`,
`--version/-v`, `--debug`, `--debug-log FILE`, `--no-delete-confirmation` (plus
harmless no-ops such as `--no-uac`). Cleaner names are BleachBit-style aliases
(`firefox.cache`, `system.tmp`, `thumbnails.cache`, ...) or native category ids
(`cache.browsers`, `tmp.user`); `--list-cleaners` prints both. An alias is
scoped to the cache roots its name implies: `npm.cache` only touches
`~/.npm/_cacache` (not the rest of `cache.devtools`), `firefox.cache` only
Firefox's caches (not Chrome/Brave), `yay.cache` only `~/.cache/yay`, and so on;
naming a native category id cleans that whole category. The browser process
guard is per browser, so a running Brave does not skip Firefox or Chrome
cleaners. `--clean` removes without prompting, like BleachBit's CLI. `--shred`, `--overwrite`,
`--wipe-empty-space`, `--gui`, `--update-winapp2` and `--comms-check` exit 1
with a "not supported" message.

Alias exit codes follow each tool's contract: `0` success; `1`
usage/validation/refusal (Dialysis' 2/3/4 collapse to 1); `124` when a child
command times out; `130`/`143` on SIGINT/SIGTERM. The native `dialysis` CLI
keeps its own codes above.

### Read-only finders (Czkawka-compatible)

`dialysis find <tool> -d DIR [DIR ...] [flags]` provides a read-only subset of
`czkawka_cli`: `dup` (size + BLAKE3 hash), `empty-folders`, `big`, `disk-usage`,
`empty-files`, `temp`, `symlinks`, `broken`, `ext`, `bad-names`, `similar`
(files with digit-insensitive similar names), `recent` (`--days N`),
`similar-images`, `similar-videos`, `same-music`, `bad-extensions`,
`video-optimizer` and `exif-remover`. It
accepts Czkawka's common flags: `-d/--directories`, `-e/--excluded-directories`,
`-E/--excluded-items` (globs; `DEFAULT` and `$TRASH` macros),
`-x/--allowed-extensions`, `-P/--excluded-extensions`, `-T/--thread-number`,
`-R/--not-recursive`, `-f/--file-to-save FILE`, plus `-m/--minimal-file-size`,
`-n/--number-of-files`, `-A/--allow-hardlinks` and `--json`. `dup` stages
candidates with `-s size|partial|hash` (default `hash`), can narrow groups with
`--same-basename` and `--max-file-size`, and uses `--partial-bytes N` for the
prefix digest. `--use-cache` (or `--cache-file FILE`) stores a per-directory
scan cache keyed by directory mtime; a later run reuses unchanged directories
(`cache_hits` in the JSON report) while `--refresh-cache` rebuilds and
`--no-cache` disables it. `-Z FILE` (or `--prehash-cache FILE`) keeps a JSON
partial-hash cache keyed by path, size and mtime so a warm `find dup` run reuses
unchanged prefix hashes; stale entries are rehashed and a corrupt cache is
rebuilt rather than trusted, keeping output identical to a cold run. Nothing is
ever deleted: `-D/--delete-files` exits 1
with a clear message. Exit codes are `0` ok, `1` refused/runtime error, `2`
usage error, `4` partial (some paths could not be scanned).

### Rule corpora

`dialysis rules --rules-path FILE` parses and validates a declarative corpus;
`dialysis clean --rules-path FILE` adds its rules to the plan. Four shapes are
supported: mcdu TOML (`[[rules]]` with `name`/`category`/`pattern`/`path`/
`match_type`/`min_age_hours`), FreeMyDisk TOML (`[rule]` + `[applicability]` +
`[targets]` + `[disposal]` with `protect_subpaths`), winapp2.ini sections
(`FileKeyN=path|pattern|flags`, `RegKeyN`/`ExcludeKeyN` counted never
interpreted) and BleachBit CleanerML XML (`<cleaner>` actions). An MIT-licensed
mcdu corpus is bundled under [`corpora/mcdu/`](corpora/mcdu/defaults.toml);
GPL, CC-BY-SA and CleanerML corpora are only loaded when the user supplies a
path.

Rules can narrow candidates with a `selectors = [...]` list (mcdu and
FreeMyDisk TOML): `versions:<symlink>` keeps the active symlink target and
newest version while matching older ones, `obsolete` matches editor
`.obsolete` markers, `suffix:.ext` matches by extension, `except:<name>`
excludes an exact or glob name, and `tool:uv` / `tool:go` makes the rule apply
only when that tool is installed. Malformed selectors are refused.

Every rule passes the same fail-closed funnel as built-in categories: lexical
shape, user-scope allow-list (home, XDG dirs, temp), deny-list, symlink and
mount checks, whitelist, `protect_subpaths` and a credential-file guard for
directory candidates. Refused rules are reported with a reason and make the run
exit non-zero; only `risk = "safe"` rules are selected for cleaning, and rule
roots are never themselves deletion targets.

### Linux categories (milestone 1)

Tiering: **tier A** (`tier 1`, `default_on`) runs with plain `clean`; **tier B**
(`tier 2`) is opt-in via `--only <category>` or by naming the category. System
command categories are opt-in behind `--system` (or `--docker` for Docker),
show the exact command in the preview, and never pass `-y`, `--yes`,
`--noconfirm` or `--assume-yes`. Report-only categories (`report.*`) show sizes
and never delete.

| Category | Default | Roots / behavior | Priv |
|---|---|---|---|
| `cache.user` | on | `~/.cache/thumbnails`, `~/.cache/fontconfig` (allow-listed subdirectories only) | U |
| `cache.devtools` | on | ~70 allow-listed dev caches: npm (`_cacache`, `_npx`)/yarn/pnpm/bun (including `~/.cache/.bun` and `~/.cache/bun`)/deno/node-gyp/electron, pip/uv/poetry/pyenv/rbenv, Go (`gotmp`, golangci-lint)/Cargo/rustup/zig, ffmpeg-sys/fframes, Blood, GitHub CLI, composer/bundler/rubygems/cpan/hex/opam, Gradle, Terraform, kubectl, Docker Buildx, cloud CLI logs, CI caches, Android, mise, Playwright, puppeteer, JetBrains, Omarchy, plus more | U |
| `cache.headless_chrome` | off (B) | Headless Chrome and Chrome-for-Testing profile caches (`~/.cache/google-chrome-headless`, `~/.cache/google-chrome-for-testing-headless`); skipped while a headless browser runs | U |
| `cache.browsers` | on | Firefox/Chrome/Chromium/Brave/Edge/Vivaldi/Zen/Opera/LibreWolf/Waterfox/Pale Moon/SeaMonkey/Helium caches, profile `Cache`/`Code Cache`/`GPUCache`/`Dawn*`/`GrShaderCache`/`GraphiteDawnCache` leaves, and root shader/component/crash caches; guarded per browser (a running Brave only skips Brave's roots) | U |
| `cache.electron` | on | Slack, VS Code (+Insiders/Code-OSS/VSCodium), Cursor, Discord, Obsidian, Signal, Typora, Heroic caches and editor `CachedData`/`CachedExtensionVSIXs`/`logs`; skipped while running | U |
| `cache.webkitgtk` | on | `~/.cache/webkitgtk/{WebKitCache,MediaCache}`; skipped while a WebKit app runs | U |
| `cache.telegram` | on | Telegram Desktop `tdata/user_data*/{cache,media_cache}`; skipped while Telegram runs | U |
| `cache.editor_obsolete` | on | VS Code/Cursor extension `.obsolete` markers only | U |
| `cache.snap` | off (B) | Per-app Snap caches `~/snap/*/*/.cache` | U |
| `cache.wine` | off (B) | Wine/winetricks `.msi` installers plus `windows/temp`, `winetrickstmp` and `.winetrickscache` temp caches | U |
| `cache.ai_versions` | off (B) | Claude Code / Cursor Agent old version dirs, keeping the active symlink target and newest version; skipped while running | U |
| `cache.desktop` | off (B) | Thunderbird profile `cache2` and GNOME Software cache; skipped while running | U |
| `cache.desktop_env` | off (B) | Opt-in GNOME/KDE/X11/Nautilus session logs, and Zoom/LibreOffice/VLC caches; skipped while those apps run | U |
| `cache.apps` | off (B) | Opt-in caches for Linux desktop apps (audacious, beagle, easytag, epiphany, evolution, exaile, geary, gedit, gftp, gimp, google-earth, gpodder, hippo, java/icedtea, liferea, nexuiz, openoffice, pidgin icons, profanity, recoll, rhythmbox, secondlife) | U |
| `logs.user` | off (B) | Allow-listed app log directories only; unknown logs are left alone | U |
| `logs.user_all` | off (B) | Whole user log roots (`~/.local/state`, `~/.local/share/*/logs`, `~/.local/share/*/*/logs`, `~/.config/*/logs`) behind `--all-logs`; symlinks refused/skipped, `/var/log` stays report-only | U |
| `cache.flatpak` | off (B) | Per-app `~/.var/app/*/cache`; app data is never touched | U |
| `cache.package` | off (B) | yay/paru build caches; skipped while a package manager runs | U |
| `tmp.user` | on | Own files in `/tmp` and `/var/tmp` older than 7 days | U |
| `trash` | on | `~/.local/share/Trash/{files,info}` entries matched by `.trashinfo` | U |
| `gpu_shaders` | off (B) | Mesa/NVIDIA/Steam/Lutris shader caches behind `--gpu-shaders` | U |
| `cache.user_all` | off (B) | Every validated entry under `~/.cache` behind `--all-cache`; curated categories unchanged, report-only roots reserved, symlinks never followed | U |
| `report.coredumps` | off (B) | Report-only sizes of `~/.cache/systemd-coredump`, `/var/lib/systemd/coredump`, `/var/crash` | R |
| `report.logs` | off (B) | Report-only size of `/var/log` | R |
| `report.privacy` | off (B) | Report-only shell/app history and recent-item files (bash, zsh, fish, sqlite3, vim, octave, GNOME/KDE/Nautilus/VLC/LibreOffice, filezilla, mc, links, elinks); never deleted | R |
| `system.journal` | off (B) | `journalctl --vacuum-size=100M` behind `--system` | S |
| `system.apt` | off (B) | `sudo -n apt-get autoclean` behind `--system` | S |
| `system.dnf` | off (B) | `sudo -n dnf clean all` behind `--system` | S |
| `system.pacman` | off (B) | `sudo -n paccache -r` behind `--system` | S |
| `system.yum` | off (B) | `sudo -n yum clean all` behind `--system` | S |
| `system.flatpak` | off (B) | `flatpak uninstall --unused` behind `--system` | S |
| `system.snap` | off (B) | Reports disabled revisions; `--system` removes each with `sudo -n snap remove <name> --revision <rev>` | S |
| `system.nix` | off (B) | `sudo -n nix-collect-garbage --delete-older-than 30d` behind `--system` | S |
| `system.docker` | off (B) | Report-only `docker system df` behind `--docker` | R |
| `system.docker.prune` | off (B) | `docker system prune` behind `--docker --yes` (reports `docker system df` first; never passes `-y`/`-f`) | S |

Unknown `~/.cache` directories and everything outside the declared roots are
reported under "not cleaned" and left untouched.

### Windows categories (milestone 2)

| Category | Default | Roots / behavior | Priv |
|---|---|---|---|
| `tmp.user` | on | `%TEMP%`, `%LOCALAPPDATA%\Temp` entries older than 7 days; locked files skipped | U |
| `cache.inet` | on | `%LOCALAPPDATA%\Microsoft\Windows\INetCache` | U |
| `cache.explorer` | on | `%LOCALAPPDATA%\Microsoft\Windows\Explorer` (thumbcache/icon cache) | U |
| `cache.browsers` | on | Chrome, Edge, Brave, Opera and Firefox profile `Cache`/`Code Cache`/`GPUCache` dirs; skipped while running | U |
| `cache.electron` | on | VS Code, Cursor, Slack, Discord, Teams caches/updaters under `%APPDATA%` and `%LOCALAPPDATA%` | U |
| `cache.windows` | on | User WER reports, Squirrel staging, DirectX/NVIDIA/AMD/Intel shader caches | U |
| `cache.apps` | off (B) | Office, OneDrive, Google Drive, Adobe, Autodesk, Feishu and Zoom caches | U |
| `cache.games` | off (B) | Steam/Epic/Lutris launcher caches and logs | U |
| `logs.user` | off (B) | Allow-listed app log directories only | U |
| `downloads` | off (B) | User Downloads folder (opt-in; review the dry-run first) | U |
| `report.windows` | off (B) | Report-only Windows Update, Delivery Optimization, WER, Prefetch, Windows.old, installer/NVIDIA cache and Defender scan sizes | R |
| `cache.devtools` | on | `%LOCALAPPDATA%\{pip\cache,npm-cache,Yarn\Cache,uv\cache,go-build}`, `~\.cargo\registry\cache`, `~\.gradle\caches` | U |
| `cache.scoop` | on | `%USERPROFILE%\scoop\cache` (user-level Scoop download cache) | U |
| `cache.winget` | on | `%TEMP%\WinGet` downloads (Store package cache is report-only) | U |
| `cache.choco` | on | `%LOCALAPPDATA%\Chocolatey\cache` | U |
| `recycle_bin` | on | Empties the Recycle Bin after confirmation via PowerShell `Clear-RecycleBin` fallback | U |

Admin-required categories from the spec (Windows Update cache, Delivery
Optimization, `C:\Windows\Installer`, Prefetch, `Windows.old`, NVIDIA driver
installers) are **report-only** or out of scope: Dialysis refuses to elevate
and never deletes outside the user profile. Run Windows' own Storage
Sense/`cleanmgr` for those. Windows path validation handles drive letters, backslashes,
case-insensitive roots, `\\?\` verbatim prefixes, UNC paths, and rejects
reparse points/junctions, alternate data streams, device paths, and reserved
device names.

### macOS categories (milestone 2)

| Category | Default | Roots / behavior | Priv |
|---|---|---|---|
| `cache.user` | on | `~/Library/Caches` allow-list by immediate child (protected bundle IDs skipped; paths owned by other macOS categories are excluded), `~/Library/Logs` | U |
| `cache.browsers` | on | Safari, Chrome, Firefox, Brave (including `BraveSoftware` and `com.brave.Browser`), Edge caches and app-support `Cache`/`Code Cache`/`GPUCache` dirs; skipped while running | U |
| `cache.electron` | on | Known Electron app caches under `~/Library/Application Support`, including T3 Code (`t3code-v2`), LM Studio, Trae, OpenCode; skipped while running | U |
| `cache.devtools` | on | Homebrew cache, `~/.npm`, pnpm store, `~/.bun/install/cache`, `~/.cache` allow-list (opencode/pip/uv/yarn/pnpm/Playwright/deno/…), Yarn/uv/bun, pip/Go/Playwright/puppeteer/JetBrains/deno caches, Cargo/Gradle, Xcode `DerivedData`, CoreSimulator caches | U |
| `cache.ai_versions` | off (B) | Claude Code / Cursor Agent old version dirs, keeping active symlink target and newest | U |
| `logs.user` | off (B) | Allow-listed app log directories only | U |
| `xcode_archives` | off (B) | `~/Library/Developer/Xcode/Archives` (opt-in; may hold release builds) | U |
| `system.brew.cleanup` | off (B) | `brew cleanup --prune=all` behind `--system` (no `-y`) | S |
| `system.brew` | off (B) | `brew autoremove` behind `--system` (no `-y`) | S |
| `report.snapshots` | off (B) | Report-only APFS/Time Machine local snapshot list (`tmutil listlocalsnapshots /`) | R |
| `tmp.user` | on | Own files older than 7 days in `/private/tmp` and `DARWIN_USER_CACHE_DIR` | U |
| `trash` | on | `~/.Trash` (volume trashes under `/Volumes/*/.Trashes` are never touched) | U |
| `saved_state` | on | `~/Library/Saved Application State` | U |
| `device_support` | off | `~/Library/Developer/Xcode/iOS DeviceSupport` and `CoreSimulator/Devices` behind tier-B opt-in | U |
| `rustup_toolchains` | off (B) | Old `~/.rustup/toolchains` directories, keeping the active `rustup` default and newest | U |

`/System`, `/Applications`, `/Library`, `/private/etc`, and `/private/var`
(except `/private/var/folders`) are protected by the deny-list. Symlinks and
symlinked ancestors are rejected exactly as on Linux.

### Coverage parity

The measurable matrix against mole (macOS/Linux/Windows branches), BleachBit's
109 cleaner definitions, BCUninstaller leftover rules, winapp2.ini,
cleanmgr/Storage Sense, Czkawka, Stacer, gdu/dust/dua, package managers,
Pearcleaner and the Win11Debloat/WinUtil reference lists lives in
[`docs/coverage.md`](docs/coverage.md) (with per-corpus and overall coverage
percentages). The prioritized path-level checklist is
[`docs/TODO.md`](docs/TODO.md). The matrix currently reports 100.0% actionable
overall; Windows and macOS catalogs, Linux package-manager commands and
report-only caches/logs are included, with explicit exclusions for admin-only
and privacy-sensitive cleaners.

### Config and whitelist

Dialysis keeps a whitelist at `<home>/.config/dialysis/whitelist` (one
absolute path per line, `#` comments allowed; `*`/`?` glob patterns also work).
Whitelisted paths and their children are skipped. With `--mole-whitelist` (or
in the `mo`/`mole` front-end) `<home>/.config/mole/whitelist` is read too and
never written. If a whitelist file exists but cannot be read, `clean` aborts
with exit code `3` (fail closed). The operations log is JSON Lines at
`~/.local/state/dialysis/history.jsonl` on Linux/macOS and
`%LOCALAPPDATA%\dialysis\state\history.jsonl` on Windows (override with
`XDG_STATE_HOME` or `DIALYSIS_STATE_DIR`); disable logging with
`DIALYSIS_NO_OPLOG=1` (or `MO_NO_OPLOG=1`). Only real removals (`result:
"removed"`) are appended: dry-run previews, refused and skipped items stay out
of the log and out of the `status` history counter. `status` reports the last
clean run's total (`Last cleanup: 3.4 GB · 634 items · <time>`).

Trash-routed removals (`uninstall`, `purge`, `installers`, `--orphans` and the
TUI delete action) are recorded in a schema-versioned undo journal at
`undo.jsonl` in the same state directory: the original path, the Trash copy
(freedesktop `~/.local/share/Trash/files` or macOS `~/.Trash`) and the
timestamp. `dialysis undo` lists the entries; `dialysis undo --id ID` moves
the item back to its original path and exits `3` when the destination already
exists or the entry is already restored (`--dry-run` previews, `--json` is
machine-readable). A Trash move is rolled back when the journal entry cannot
be written, so no removal goes unrecorded.

---

## Safety model

1. **Fail closed.** Nothing is deleted unless the target is a strict descendant
   of a declared root after validation. Unknown paths are reported, never
   guessed.
2. **Declared roots.** Every category declares its roots; a root itself is
   never a deletion target.
3. **Single validation funnel** (`app.safety.validate_candidate`), OS-aware and
   identical on every platform:
   - rejects empty, relative, control-character, and `.`/`..` component paths;
   - on Windows: drive letters, backslashes, case-insensitive roots, UNC
     paths, `\\?\` verbatim prefixes; rejects alternate data streams, device
     paths, reserved device names, trailing dots/spaces, and reparse
     points/junctions;
   - rejects candidates that are symlinks and any symlink ancestor under the root;
   - canonicalizes and requires the resolved path to remain strictly under the
     resolved declared root;
   - checks a deny-list first: `/`, system roots (`/bin`, `/sbin`, `/usr`
     except `/usr/local`, `/etc`, `/boot`, `/dev`, `/proc`, `/sys`, `/var/lib`,
     macOS system paths, `/private/var` except `/private/var/folders`, and
     `/Volumes/*/.Trashes`), `C:\Windows`, `C:\Program Files`,
     `C:\Program Files (x86)`, `C:\ProgramData`, drive roots, home itself,
     `~/.ssh`, `~/.gnupg`, `~/.password-store`, `~/.config` and
     `~/.local/share` themselves, browser credential files (`Login Data`,
     `Cookies`, `key4.db`, …), and Windows profile/registry files;
   - rejects mount points (device mismatch with the parent).
4. **Dry-run shows the truth.** The same scan feeds the preview and execution;
   dry-run stops before the deletion funnel.
5. **Size before delete.** Sizes are measured with a bounded recursive walk
   that skips symlinks and other filesystems.
6. **Re-validation at delete time.** `remove_path` runs the validator again
   immediately before `remove`/`remove_tree` (TOCTOU guard). Recoverable flows
   can route through the freedesktop Trash helper; `clean` states "permanent"
   explicitly.
7. **Confirmation.** Interactive `Proceed? [y/N]`; non-interactive requires
   `--yes`; running as root is refused.
8. **Operations log.** JSONL with timestamp, command, category, path, bytes,
   result, reason, and run id. No network, no telemetry, no self-update.
9. **Skips are not refusals.** A symlink inside an allow-listed cache (for
   example Arch's `~/.cache/fontconfig` symlink farm) is skipped and reported,
   not treated as a safety refusal, and does not fail the exit code.
10. **Process guards fail closed.** Locks come from one per-OS process
   snapshot (`/proc` on Linux, `ps` on macOS, `tasklist` on Windows). A
   running process skips only its own roots; if the snapshot cannot be read,
   every guarded category is skipped with `process state unknown (skipping)`.
11. **Test hooks.** `DIALYSIS_TEST_ROOT` points the whole catalog at a sandbox
   home; `DIALYSIS_DRY_RUN=1` forces dry-run.

---

## Testing and formal verification

The weight is on deep and adversarial checks rather than shallow unit coverage.

The toolchain is pinned to Blood **v0.0.29**, read from the first
`refs/tags/vX.Y.Z` in `package.lock`; CI installs the same version through
`.github/actions/blood-setup`. Install it once and run the suite through the
pinned binary:

```sh
curl -fsSLO https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh && sh install.sh --version 0.0.29
./scripts/test-unit.sh
```

`scripts/test-unit.sh` (unit tests), `scripts/fuzz.sh` and
`scripts/check-lock.sh` all resolve the pinned binary through
`scripts/with-pinned-blood.sh`; `scripts/preflight.sh` fails when the pinned
toolchain is missing and warns when `blood` on `PATH` is a different version.

The suite is expected to be deterministic: `scripts/flake-check.sh` runs the
unit suite and the e2e script repeatedly and exits non-zero if any run fails,
so CI or a nightly job can gate on it:

```sh
./scripts/flake-check.sh          # 10x unit + 10x e2e
./scripts/flake-check.sh 5 unit   # 5x unit only
./scripts/flake-check.sh 5 e2e    # 5x e2e only (binary built once)
```

Always run `./scripts/flake-check.sh` after changing tests, fixtures, or
anything that touches shared state directories, temp files, or concurrent
process behavior. It passes `DIALYSIS_BIN` to `scripts/e2e.sh` so the binary is
built once, and every unit run goes through `scripts/test-unit.sh` with its
isolated `DIALYSIS_STATE_DIR`/`XDG_STATE_HOME`.

| Layer | Command | What it checks |
|---|---|---|
| Blood tests | `./scripts/test-unit.sh` (runs `blood test` with the pinned toolchain) | CLI parsing, path validator adversarial cases, symlink attacks, size accounting, dry-run/real clean invariants, whitelist refusal, JSONL history, headless TUI |
| Seeded fuzz | `./scripts/fuzz.sh` | Path-validator property fuzz (1000 cases/seed), category-resolver fuzz (200 cases/seed), rule-path property fuzz (400 cases/seed) and alias-name dispatch fuzz (exhaustive over all 50 base×suffix names, order rotated by seed); override `DIALYSIS_FUZZ_SEEDS=0:64` |
| Flake gate | `./scripts/flake-check.sh [runs] [all\|unit\|e2e]` | Runs `scripts/test-unit.sh` and `scripts/e2e.sh` N times (default 10) back to back and fails if any run fails; use it when touching test harnesses, shared temp/state handling, or concurrent code paths |
| End-to-end (Linux) | `./scripts/e2e.sh` | Builds the real binary and drives it against a temp fixture HOME: dry-run deletes nothing, real clean removes only allow-listed paths, history/analyze/status/config JSON, exit codes, unreadable whitelist, a TUI smoke under a real PTY, symlinked `mo`/`mole`/`bleachbit` alias dispatch with mole whitelist protection and honest refusals, BleachBit cleaner scoping and per-browser guarding, Arch-style fontconfig symlink skips, history/last-cleanup totals, malicious-rule rejection, and the 124/143 exit codes |
| End-to-end (macOS) | `./scripts/e2e-macos.sh` | Runs on the macOS CI runner against a fixture HOME: `~/Library/Caches` allow-list with protected bundle skipping, `~/Library/Logs`, Xcode DerivedData, Homebrew cache, `~/.Trash`, saved state, history/status/config |
| End-to-end (Windows) | `./scripts/e2e-windows.sh` | Cross-builds `dialysis.exe` on Ubuntu and smoke-runs it under Wine against a `C:\fixture` tree: `%TEMP%`, INetCache, dev-tool/Scoop caches, browser/Electron caches, Recycle Bin dry-run, history/status/config |
| Drop-in e2e | `./scripts/dropin-e2e.sh` (and `--wine` for `dialysis.exe`) | Installs the built binary through `install.sh` into a temp prefix (local release tarball, no network), asserts the `mo`/`mole`/`bleachbit` aliases and `argv[0]` dispatch, packages and extracts the Windows release zip to verify the `mo.exe`/`mole.exe`/`bleachbit.exe` copies (and that the Scoop manifest still installs only `dialysis.exe`), and exercises the mole command surface (`clean --dry-run`, `analyze`/`analyse`, `status`, `history`, `uninstall --list`, `uninstall --references`, `optimize`, `purge`, `installer`, `slim`, `completion`, refusals and exit codes), the BleachBit flags (`--clean`, `--preview`, `--list-cleaners`, `--preset`, `--except`, `--sysinfo`, `--debug-log`, refusals) and the Czkawka-compatible `find` tools and flags against a fixture home |
| TLA+ model | `./scripts/check-tla.sh` | `specs/cleaner.tla` state machine (`SCAN → PLAN → CONFIRM → DELETE`, plus dry-run/cancel) checked with [everystate](https://github.com/mattzcarey/everystate); invariants: only allow-listed paths deleted, roots never deleted, dry-run and unconfirmed plans never delete. `cleaner_broken.tla` proves the check can fail |
| Lean 4 proofs | `./scripts/check-lean.sh` | `formal/Cleaner.lean` models root containment and normalization: accepted paths are strictly under a declared root, accepted paths stay under that root after normalization, parent escapes are rejected, and the root itself is never accepted |

CI (`.github/workflows/ci.yml`) runs the Linux layers plus the drop-in install and CLI parity e2e on `ubuntu-latest`, the macOS test + e2e fixture on `macos-latest`, and the Windows cross-build + Wine e2e smoke test and drop-in alias parity (`dropin-e2e.sh --wine`) on `ubuntu-latest` for each PR. The macOS job is skipped on PRs unless the PR carries the `macos` label, because GitHub-hosted macOS runners regularly queue for 5–15 minutes and cancel; `main` pushes and `workflow_dispatch` always run it, and a macOS-affecting PR can request it with `gh pr edit <n> --add-label macos`.

### Failure reports and issues

`scripts/report-failure.mjs` turns a failed subprocess into a GitHub issue (or
comments on the existing open one, deduplicated by fingerprint). The CI and
scheduled fuzz workflows call it automatically on failure, with the exact
command, seed, commit, OS, log tail, and artifact names. See
[`docs/failure-reports.md`](docs/failure-reports.md) for the report format and
how to reproduce from an issue.

---

## Release and versioning

- Current version is **0.0.5** (`package.blood`, `package.json`, `CHANGELOG.md`).
- [Changesets](https://github.com/changesets/changesets) tracks changes in
  `.changeset/`; `.github/workflows/changesets.yml` opens a version PR on
  `main`. Merging it bumps the version and runs `scripts/publish-tag.sh`, which
  creates `vX.Y.Z`, pushes the tag, and dispatches `release.yml` (tag pushes
  made with `GITHUB_TOKEN` do not trigger `on: push` workflows).
- Pushing a `v*` tag (or dispatching `release.yml` with a tag) builds
  `linux-x64`, `linux-arm64`, `windows-x64`, and `macos-arm64`, archives them,
  writes `SHA256SUMS.txt`, and attaches everything to the GitHub Release.
- Manual release: bump `package.json` and `CHANGELOG.md`, run
  `node scripts/sync-version.mjs` to update `package.blood`, the `src/` literal,
  README prose and the banner, then `git tag vX.Y.Z && git push origin vX.Y.Z`.
- Cross-compiling notes: Linux builds natively (arm64 on an arm64 runner);
  `windows-x64` is cross-linked on Ubuntu with `lld`, MSVC/UCRT import libs
  from `xwin`, and a link-only `BLOOD_CC` wrapper; macOS arm64 builds natively
  on `macos-latest` (Apple Silicon). `macos-x64` is not shipped for v0.0.5 —
  `macos-13` is retired and Blood cannot link it from Linux.

---

## Repository layout

```text
package.blood        Blood manifest (entry app.main, tui dependency)
src/
  main.blood         derived CLI subcommands and dispatch
  platform.blood     OS detection, path flavor, separator and verbatim helpers
  safety.blood       OS-aware single path-validation funnel, deny-list, whitelist
  catalog.blood      Linux/Windows/macOS catalogs, scanning, sizing, removal, trash
  cleaner.blood      category selection, plan/execute pipeline, JSON report
  commands.blood     analyze/status/history/config, formatting
  archive.blood      read-only zip/tar/tar.gz browsing for analyze --archives
  find.blood         read-only Czkawka-compatible finders
  imagehash.blood    PNG/BMP/PPM/PGM decoding and perceptual dHash
  history.blood      JSONL operations log
  undo.blood         Trash-routed removal undo journal and `dialysis undo`
  rules.blood        rule-corpus loaders (mcdu/FreeMyDisk TOML, winapp2 INI, CleanerML) + funnel
  selectors.blood    shared candidate selectors (versions, obsolete, suffix, except, tool)
  process_registry.blood  per-OS process snapshot with unknown-state skip
  macos.blood        macOS installers/purge/uninstall/optimize/audit commands
  mole_compat.blood  `mo`/`mole` compatibility front-end and whitelist reader
  mole_ops.blood     mole uninstall/optimize/purge/installer/slim implementations
  bleachbit_compat.blood  `bleachbit` flag surface and cleaner-name aliases
  windows_ops.blood  Windows inventory/uninstall/leftovers/undo/privacy
  reference_lists.blood   uninstall --references preview matching
  reference_data.blood    embedded MIT Win11Debloat/WinUtil reference lists
  schedule.blood     scheduled cleanup rules, OS timers and agent plan/apply
  compat.blood       argv[0] front-end detection and exit-code mapping
  tui_view.blood     pkg/tui interactive category list
tests/
  catalog_tests.blood    catalog, resolver fuzz and validation tests
  cli_tests.blood        CLI parsing and dispatch tests
  safety_tests.blood     path-validator unit/property tests
  platform_tests.blood   Windows/macOS validator cases and per-OS catalog selection
  compat_tests.blood     alias dispatch, rule parsing and malicious-rule rejection
  find_tests.blood       duplicate/similar/image-hash/header-check finder tests
  analyze_tests.blood    analyzer flags and output tests
  archive_tests.blood    archive metadata and cap tests
  undo_tests.blood       undo journal record/restore and fail-closed tests
  schedule_tests.blood   schedule rule, timer and plan/apply tests
  selectors_tests.blood  rule selector parsing and matching tests
  process_registry_tests.blood  process snapshot parsing and skip tests
  mole_ops_tests.blood / macos_tests.blood / windows_ops_tests.blood / reference_tests.blood
corpora/             bundled MIT mcdu corpus, Win11Debloat/WinUtil reference lists, corpus notes
specs/               TLA+ safety model + everystate configs
formal/              Lean 4 containment proofs
scripts/             e2e, drop-in e2e, fuzz, coverage, packaging and failure reporting
packaging/           Homebrew, Scoop, AUR templates
docs/                coverage matrix, TODO, agent usage and failure-reporting guide
assets/              banner/logo and captured screenshots
```

## License

[PolyForm Noncommercial License 1.0.0](LICENSE) (`PolyForm-Noncommercial-1.0.0`)
— free for personal and other noncommercial use. Commercial use, resale, or
monetized distribution requires a paid commercial license; see
[LICENSE-COMMERCIAL.md](LICENSE-COMMERCIAL.md) or contact Irfandi M
<join.mantap@gmail.com>.

Dialysis is a clean-room implementation in Blood; it copies behaviour and
safety posture from prior art (mole, BleachBit, Czkawka, gdu, dust), never GPL
code.
