# Coverage matrix — prior-art corpora vs Dialysis

Snapshot date: 2026-12-24. Sources were cloned and inspected directly (not just
from docs); commit-level details are in §7. Companion checklist:
[`coverage-todo.md`](coverage-todo.md).

## How to read this

- **Dialysis status** uses three values: **M1** = shipped in
  `src/catalog.blood` (Linux milestone 1), **Spec** = designed in the
  `cleaner-spec.md` handoff but not coded, **Gap** = not covered anywhere yet.
- A `✓` in a corpus column means the corpus handles the category (whole or in
  part). `~` means partial, report-only, or behind an opt-in flag. Blank means
  absent.
- Paths shown are examples, not an exhaustive list. Concrete path-level
  pull-through lives in [`coverage-todo.md`](coverage-todo.md).
- Dialysis is Linux-only at runtime today. Windows and macOS rows describe the
  spec target, not shipped behavior.

## 1. Corpus inventory

| # | Corpus | Platforms | License | What was inspected | Usability for Dialysis |
|---|---|---|---|---|---|
| C1 | [tw93/Mole](https://github.com/tw93/Mole) — `main`, `linux`, `windows` branches | macOS, Linux, Windows | GPL-3.0 | `lib/clean/*`, `bin/clean.*`, `lib/purge`, `lib/optimize`, `lib/uninstall`, `docs/SECURITY_DESIGN.md` | **Behavior only.** Reference for categories, safety vocabulary, selectors, per-app process guards. No code or lists copied verbatim. |
| C2 | [BleachBit](https://github.com/bleachbit/bleachbit) | Linux, Windows | GPL-3.0-or-later | `cleaners/*.xml` (109 files incl. 18 Windows-oriented), `Winapp.py`, `Cleaner.py`, CLI | **Behavior only** for code; CleanerML XML is also GPL. CleanerML's declarative `Delete`/`Shred`/`Truncate`/`Vacuum`/`SQLite3`/`JSON`/`Regex` action model is a good rule-engine design reference. |
| C3 | [BCUninstaller](https://github.com/Klocman/Bulk-Crap-Uninstaller) | Windows | Apache-2.0 | `UninstallTools/Junk/Finders/*` (22 finders), registry inventory, leftover matching | **Behavior + data categories** (Apache-2.0). Model for uninstall/leftover scanning and registry junk. |
| C4 | Revo Uninstaller | Windows | Proprietary | Published leftover-scan model | **Behavior only.** Leftover scan after the vendor uninstaller + restore point/undo log. Do not copy its registry cleaning. |
| C5 | CCleaner + [winapp2.ini](https://github.com/MoscaDotTo/Winapp2) community corpus | Windows (CCleaner also macOS) | winapp2: CC-BY-SA-4.0; CCleaner proprietary | `Winapp2.ini`: 4,068 sections, 14,121 `FileKey*`, 3,677 `RegKey*`, 3,322 `DetectFile`, 86 `ExcludeKey`; CCleaner category model | **Data corpus, opt-in only.** Runtime-consumable like BleachBit's `--update-winapp2`, with attribution + share-alike on the data; do not paste entries into MIT-licensed source. |
| C6 | Windows `cleanmgr` + Storage Sense | Windows | Microsoft docs | Documented cleanup categories and cleanup recommendations | **Behavior/categories.** Authoritative names for the built-in Windows cleanup surface. |
| C7 | [Czkawka / Krokiet](https://github.com/qarmin/czkawka) | Linux, Windows, macOS | MIT (core; some app libs separate) | `czkawka_cli/src/commands.rs` (15 tools), core scan ideas | **Behavior + data model** usable. Model for `find` subcommands and scan-result caching. |
| C8 | [Stacer](https://github.com/oguzhaninan/Stacer) | Linux | GPL-3.0 | `Pages/SystemCleaner`, `stacer-core/Info`, `Managers/tool_manager.cpp` | **Behavior only.** Dashboard sections; cleaner has 5 coarse buckets. |
| C9 | [gdu](https://github.com/dundee/gdu), [dust](https://github.com/bootandy/dust), [dua-cli](https://github.com/Byron/dua-cli) | Linux, macOS, Windows (gdu: Unix) | MIT / Apache-2.0 / MIT | READMEs + flags | **Analyzer reference.** Parallel walking, tree TUI, mark-then-delete, apparent vs disk size. |
| C10 | Scoop, Winget, Chocolatey, Homebrew + OS package managers | Windows, macOS, Linux | Various OSS | `scoop cleanup`/`cache`, `brew cleanup`, package manager primitives | **Commands we shell out to**, never reimplement. |
| C11 | [Pearcleaner](https://github.com/alienator88/Pearcleaner), AppCleaner | macOS | Source-available (Commons Clause) / freeware | `Logic/Locations.swift`, `AppPathsFetch.swift`, reverse-path and pkg-receipt logic | **Behavior only.** Best open reference for macOS app-leftover locations. |
| C12 | WinDirStat, WizTree, ncdu, baobab, Filelight; rmlint, dupeGuru, fclones, jdupes | Cross-platform | GPL/proprietary/MIT mix | Feature sets | **Analyzer/duplicate-finder references.** Treemap, MFT speed idea, duplicate algorithms. |

### 1.1 What the expanded corpus adds that the first spec missed

- **Linux** — mole's `linux` branch has a 72-rule allow-list with per-app
  process guards and selectors (`versions:`, `obsolete`, `suffix:`,
  `except:`, `tool:uv`, `tool:go`) covering 62 developer-tool caches, 7 browser
  families, WebKitGTK, Flatpak/Snap per-app caches, Steam/Lutris shader caches,
  Wine installers, yay/paru build caches, and AI CLI old versions. Stacer adds
  `/var/crash` and `/var/log` (root-owned). BleachBit adds per-app cleaners
  (Zoom, Slack, VS Code, Claude, ChatGPT, LibreOffice, VLC, etc.) and Flatpak
  data-aware cleaners.
- **Windows** — winapp2.ini is a 4,068-section community rule corpus covering
  thousands of apps; cleanmgr/Storage Sense define the native categories; mole
  Windows adds app-specific caches (Office, OneDrive, Google Drive, Adobe,
  Autodesk), Squirrel/Electron updater staging, NVIDIA driver installers,
  game-media aging, and the `--system` / `--game-media` / `--gpu-shaders`
  opt-in split. BCUninstaller and Revo define the leftover-scan surface.
- **macOS** — Pearcleaner adds the leftover-location map (Application Support,
  Containers, Group Containers, HTTPStorages, LaunchAgents/Daemons, WebKit,
  Preferences, pkg receipts, Spotlight-supplemental search). Mole `main` stays
  the primary category reference.
- **Cross-cutting** — Czkawka's 15 analysis tools (duplicates, empty files and
  folders, big/temp files, similar images/videos, same music, invalid symlinks,
  broken files, bad extensions/names, EXIF remover, video optimizer) and
  gdu/dust/dua's analyzer ergonomics are the model for a `find` command family.

## 2. Linux clean coverage

Columns: **Dia** = Dialysis status; **MoleL** = mole `linux` branch;
**BB** = BleachBit; **St** = Stacer; **Other** = package managers / Czkawka /
gdu.

| Category | Dia | MoleL | BB | St | Other |
|---|---|---|---|---|---|
| User `~/.cache` allow-list | M1 (thumbnails, fontconfig only) | ✓ (named roots only) | ~ (all pickers) | ~ (whole `~/.cache`) | |
| Thumbnails / fontconfig | M1 | ✓ | ✓ | ~ | |
| Browser caches (Chromium family) | M1 (Chrome, Chromium, Brave, Edge) | ✓ (+Vivaldi, beta/dev/nightly channels) | ✓ | | |
| Browser profile caches (ShaderCache, GrShaderCache, GraphiteDawnCache, component_crx_cache, crashpad completed, Dawn* caches) | Gap | ✓ | ~ | | |
| Firefox profile `cache2` | M1 | ✓ (+Zen, ESR process names) | ✓ | | |
| WebKitGTK shared cache | Gap | ✓ | | | |
| Electron app caches | M1 (Slack, Code, Cursor, Discord, Obsidian) | ✓ (+Signal, Typora, Heroic, VSCodium, Code-OSS/Insiders) | ✓ | | |
| Editor obsolete extensions (`.obsolete`), CachedData, VSIX cache, editor logs | Gap | ✓ | ~ | | |
| Thunderbird network cache | Gap | ✓ | ✓ (thunderbird cleaner) | | |
| Telegram cache / GNOME Software cache | Gap | ✓ | ~ | | |
| Per-app Flatpak caches (`~/.var/app/*/cache`) | Gap | ✓ | ~ | | |
| Snap user caches (`~/snap/*/{common,rev}/.cache`) | Gap | ✓ | ~ | | |
| GPU shader caches | M1 opt-in (Mesa, NVIDIA only) | ✓ opt-in (+Steam, Lutris) | ~ | | |
| Game caches (Lutris installer, Wine `.msi`) | Gap | ✓ | ~ | | |
| Developer tool caches | M1 (12 roots) | ✓ (62 rules: npm, yarn, pnpm, bun, deno, node-gyp, electron, eslint, prettier, vite, expo, webpack, turbo, parcel, typescript, prisma, sccache, pip, uv, poetry, pyenv, rbenv, pre-commit, ruff, mypy, go, cargo, rustup, zig, composer, bundler, rubygems, cpan, hex, opam, gradle, terraform, kubectl, docker buildx, gcloud, azure, gitlab-runner, gh actions, circleci, sonarqube, opencode, oh-my-zsh, android, mise, bazel, claude/cursor-agent old versions, JetBrains logs) | ✓ (many per-app XMLs) | ~ (package cache) | |
| Package build caches (yay, paru) | Gap | ✓ | | | |
| User temp `/tmp`, `/var/tmp` (own, >7d) | M1 | ✓ | ✓ | | |
| Trash (freedesktop `.trashinfo`) | M1 | ✓ | ✓ | ✓ | |
| User logs / app logs | Spec | ✓ | ✓ | ~ (`/var/log`, root) | journald |
| Crash reports / core dumps | Spec (report-only) | ✓ | ~ | ✓ (`/var/crash`) | systemd-coredump |
| APT / DNF / Pacman / YUM caches | Spec | ~ (never auto-cleans) | ✓ (`apt`, `dnf`, `pacman`, `yum`) | ✓ | `apt-get autoclean`, `dnf clean all`, `paccache -r` |
| Flatpak unused runtimes | Spec | | ~ (per-app) | | `flatpak uninstall --unused` |
| Snap old revisions | Spec | | ✓ | ✓ | `snap remove --revision` |
| Journald vacuum | M1 opt-in | ✓ opt-in | ✓ (`journald`) | | `journalctl --vacuum-size` |
| Nix garbage collection | Spec | | | | `nix-collect-garbage` |
| Docker / Podman prune | Spec | | ✓ (docker) | | `docker system prune` |
| System temp/logs (`/var/log`, `/var/cache`) | Spec | ~ (reported) | ✓ (`system.*`) | ~ | |
| Localizations / locale archives | Gap | | ✓ (`localizations`) | | |
| Shell history / caches (bash, zsh, fish) | Gap | | ✓ (`bash`, `zsh`, `fish`) | | |
| Desktop-environment caches (GNOME, KDE, X11, Nautilus) | Gap | | ✓ | | |
| WINE / winetricks caches | Gap | | ✓ | | |
| Model stores (`~/.ollama`, `huggingface`, `lm-studio`) | **Never** | explicitly excluded | | | |

## 3. Windows clean coverage

Columns: **Dia** = Dialysis status; **MoleW** = mole `windows` branch;
**BBW** = BleachBit Windows cleaners; **CM** = cleanmgr / Storage Sense;
**W2** = winapp2.ini / CCleaner rules; **BCU** = BCUninstaller / Revo;
**Pkg** = Scoop / Winget / Chocolatey.

| Category | Dia | MoleW | BBW | CM | W2 | BCU | Pkg |
|---|---|---|---|---|---|---|---|
| `%TEMP%` / `%LOCALAPPDATA%\Temp` (own files, skip locked) | Spec | ✓ | ✓ | ✓ | ✓ | | |
| Windows `C:\Windows\Temp` | Spec | ~ (system, admin) | ✓ | ✓ | ✓ | | |
| User logs | Spec | ✓ | ✓ | | ✓ | | |
| Windows Error Reporting archives | Spec | ✓ | | ✓ | ✓ | ✓ (`WerScanner`) | |
| Squirrel installer staging (`%LOCALAPPDATA%\SquirrelTemp`) | Gap | ✓ | | | ✓ | | |
| Electron updater caches (`%LOCALAPPDATA%\<app>-updater`) | Gap | ✓ | | | ✓ | | |
| Browser caches | Spec | ✓ | ✓ | ~ (IE/Edge temp) | ✓ (22 Chrome + 23 Edge + Vivaldi + Brave + Opera + Firefox + Thunderbird sections) | | |
| App/Electron caches | Spec | ✓ | ✓ | | ✓ (thousands of app sections) | | |
| Office / OneDrive / Google Drive / Adobe / Autodesk caches | Gap | ✓ | ~ (office, adobe_reader) | | ✓ | | |
| GPU shader caches | Gap | ✓ opt-in | | ✓ (DirectX shader cache) | ✓ | | |
| Game platform caches / game media (replays, screenshots, recordings) | Gap | ✓ opt-in (`--game-media`) | ~ (Steam cleaner in winapp2) | | ✓ | | |
| INetCache | Spec | ✓ | ✓ | ✓ | ✓ | | |
| Explorer thumbnails / icon cache | Spec | ✓ | ✓ (`windows_explorer: thumbnails`) | ✓ (thumbnails) | ✓ | | |
| Recent / MRU / jump lists / shellbags | Spec (report-only) | ~ | ✓ (`windows_explorer`: mru, recent_documents, run, search_history, shellbags) | | ✓ | ✓ (`UserAssistScanner`) | |
| Recycle Bin (size query first) | Spec | ✓ | ✓ (`windows_explorer: recycle_bin`) | ✓ | ✓ | | |
| Windows Update cache / Delivery Optimization / ESD | Spec (opt-in / report) | ~ | ✓ | ✓ | ✓ | | |
| Windows logs | Spec (admin) | ✓ | ✓ | ✓ | ✓ | | |
| Installer cache / NVIDIA driver installers | Gap | ✓ | ✓ (installer cleanup) | ✓ (device driver packages) | ✓ | | |
| Prefetch | Spec (report-only) | ~ | ✓? | ✓ | ✓ | ✓ (`PrefetchScanner`, reports suspicious) | |
| Windows.old / previous installation | Spec (report-only) | ~ | | ✓ | | | |
| Upgrade logs / temp setup files / Feedback Hub / Security Intelligence | Gap | ~ | ~ | ✓ | ✓ | | |
| Dev tool caches (npm, pip, uv, yarn, pnpm, bun, deno, dotnet/NuGet, go, cargo, gradle, mise, …) | Spec (partial) | ✓ | ~ | | ~ | | |
| Scoop cache + old versions | Spec | | | | | | ✓ `scoop cache rm *`, `scoop cleanup *` |
| Winget temp/downloads | Spec | | | | | | ~ (`%TEMP%\WinGet`) |
| Chocolatey cache | Spec | | | | | | ✓ cache dir |
| Startup entries | Gap | | | | ~ | ✓ (`StartupJunk`) | |
| Uninstall inventory (registry + Store + Steam) | Spec | | | | | ✓ | ✓ (winget list) |
| Uninstall leftovers (files + registry) | Gap | ✓ verified leftovers to Recycle Bin | | | ✓ | ✓ (22 junk finders: install location, Program Files orphans, uninstaller keys, shortcuts, firewall rules, COM, AppCompat flags, event log, tracing, etc.) | |
| Registry junk cleanup | **Not doing** (BCU/Revo/CCleaner do; Dialysis reports only) | | ✓ | | ✓ | ✓ | |
| Private browser data (cookies, sessions, autofill, saved passwords) | **Not doing** | | ~ (cookies optional) | | ✓ (deletes by default) | | |

## 4. macOS clean coverage

Columns: **Dia** = Dialysis status; **MoleM** = mole `main`;
**BB** = BleachBit (Safari/Firefox/Chrome/etc.); **Pear** = Pearcleaner
(leftover/uninstall) / AppCleaner; **Dev** = Homebrew + dev tooling.

| Category | Dia | MoleM | BB | Pear | Dev |
|---|---|---|---|---|---|
| `~/Library/Caches` user caches (protected bundle IDs skipped) | Spec | ✓ | ✓ | ✓ | |
| `~/Library/Logs` + DiagnosticReports | Spec | ✓ | ✓ | ✓ | |
| `~/Library/Application Support/<app>/Cache` | Spec | ✓ | ✓ | ✓ | |
| Containers / Group Containers caches | Gap | ✓ | ~ | ✓ | |
| Saved Application State | Spec | ✓ | ✓ | ✓ | |
| Browser caches (Safari, Chrome, Firefox, Brave, Edge, Arc…) | Spec | ✓ | ✓ | ✓ | |
| Electron app caches | Spec | ✓ | ✓ | ✓ | |
| Homebrew cache/downloads | Spec | ✓ | | | ✓ `brew cleanup --prune=all` |
| npm / pnpm / yarn / pip / uv / Go / Rust caches | Spec | ✓ | ~ | | ✓ |
| Xcode DerivedData / Archives / DeviceSupport / simulator caches | Spec (DeviceSupport opt-in) | ✓ | | | |
| AI coding CLI old versions / self-update history | Gap | ✓ | | | |
| Trash (`~/.Trash`, never volume trashes) | Spec | ✓ | ✓ | ✓ | |
| User temp (`/private/tmp`, per-user temp dir) | Spec | ✓ | ✓ | | |
| GPU shader caches | Gap | ~ | | | |
| Installers (`.dmg`, `.pkg`, `.mpkg`, `.iso`, `.xip`) | Spec | ✓ (`installer`) | | ✓ (pkg receipts) | |
| Local APFS/TM snapshots | Gap (advisory) | ✓ (`tmutil` awareness) | | | |
| App uninstall + leftovers | Spec | ✓ | | ✓ (Application Support, Containers, Group Containers, HTTPStorages, LaunchAgents/Daemons, Preferences, PreferencePanes, PrivilegedHelperTools, WebKit, Frameworks, Extensions, `/private/var/db/receipts`, Spotlight supplement, reverse paths, undo history) | |
| Privileged `/Library/Caches`, `/Library/Logs` | Spec (opt-in) | ~ | | ~ | |
| System DNS flush / SQLite vacuum / QuickLook cache | Spec (diagnostics) | ✓ (`optimize`) | ~ (`sqlite3` vacuum) | | |
| Universal-app Intel slice strip (`slim`) | **Not planned** | ✓ | | | |
| `brew autoremove` | Gap | | | | ✓ |

## 5. Analysis, find, purge and uninstall command parity

| Capability | Dia | Mole | Czkawka | gdu/dust/dua | BCU/Revo | Pear/AppCleaner | Other |
|---|---|---|---|---|---|---|---|
| Interactive directory tree + largest files | M1 (non-interactive depth/top/JSON) | ✓ `analyze` | ✓ `diskusage`, `biggest-files` | ✓ | | | ncdu, baobab, Filelight, WizTree |
| Parallel directory walk / apparent vs disk size / cross-fs guard | M1 (bounded walk, same-fs) | ✓ | ✓ | ✓ | | | WinDirStat |
| Treemap | Gap | | | | | | baobab, Filelight, WinDirStat, WizTree |
| Scan-result cache for fast rescans | Gap | | ✓ | | | | |
| Duplicate files | Gap | | ✓ `duplicates` | | | | rmlint, dupeGuru, fclones, jdupes |
| Empty folders / empty files | Gap | | ✓ | | | | |
| Big files / temporary-file finder | Gap | ~ (`analyze --largest`) | ✓ | ✓ big files | | | |
| Similar images / videos / same music | Gap | | ✓ | | | | |
| Invalid symlinks / broken files / bad extensions / bad names | Gap | | ✓ | | | | |
| EXIF remover / video optimizer | Gap | | ✓ | | | | |
| Project artifact purge (`node_modules`, `target`, `build`, `dist`, `.venv`, …) | Spec | ✓ (`purge`) | | | | | |
| Installer finder by file header | Spec | ✓ (`installer`) | | | | | |
| Uninstall with vendor uninstaller + leftovers | Spec | ✓ | | | ✓ | ✓ | |
| Bounded maintenance (`optimize`) | Spec | ✓ | | | | | |
| Live status dashboard | Spec | ✓ | | | | | Stacer dashboard |
| History log / JSON output | M1 | ✓ | ✓ CLI JSON | ~ | ✓ CLI | | BleachBit logs |
| Whitelist / protected paths | M1 | ✓ | ~ config | | | ✓ skip paths | |
| Data-driven cleaner rules | Gap (catalog is hard-coded Blood) | rules file in shell | ✓ CleanerML + winapp2 | | | | CCleaner/winapp2 |

## 6. Package-manager cleanup matrix

| Manager | Cleanup primitive | Target paths | Safe default | Notes |
|---|---|---|---|---|
| APT | `apt-get autoclean` (never `clean` unless full cache purge consented) | `/var/cache/apt/archives` | opt-in, system | keeps installed archives with autoclean |
| DNF | `dnf clean all` | `/var/cache/dnf` | opt-in, system | |
| Pacman | `paccache -r` (keep 3), `pacman -Qdtq` report | `/var/cache/pacman/pkg` | opt-in, system | never `pacman -Scc` |
| Flatpak | `flatpak uninstall --unused`; per-app `~/.var/app/*/cache` | `~/.var/app` | per-app cache user-level; unused runtimes opt-in | never touch app data |
| Snap | `snap list --all` report; `snap remove --revision` opt-in; per-snap `~/snap/*/*/.cache` | `~/snap`, `/var/lib/snapd` | report / opt-in | |
| Nix | `nix-collect-garbage --delete-older-than 30d` | `/nix/store` | opt-in | |
| Docker/Podman | `docker system df` report; `docker system prune` explicit opt-in | Docker root | opt-in | |
| Homebrew | `brew cleanup --prune=all`, `brew autoremove` | `~/Library/Caches/Homebrew`, `~/.cache/Homebrew` | user-level cache ok; autoremove opt-in | |
| Scoop | `scoop cache rm *`, `scoop cleanup *` | `%USERPROFILE%\scoop\cache`, old app versions | user-level | `scoop cleanup -k` removes outdated cache entries |
| Winget | no clean command; `%TEMP%\WinGet`, `%LOCALAPPDATA%\Packages\Microsoft.DesktopAppInstaller_*` | temp only | user-level | inventory via `winget list` |
| Chocolatey | cache dir; `choco list` | `%LOCALAPPDATA%\Chocolatey\cache` (or `$ChocolateyInstall\cache`) | user-level | |
| JS (npm/pnpm/yarn/bun/corepack) | `npm cache verify`, `pnpm store prune`, `yarn cache clean`, `bun pm cache rm` | see TODO LX-03 | user-level | process-guarded |
| Python (pip/uv/poetry) | `pip cache purge`, `uv cache prune` (prefer tool), poetry cache | see TODO LX-03 | user-level | |
| Rust/Go | `cargo` registry cache; `go clean -modcache` via exact Go tool | `~/.cargo/registry/cache`, `go/pkg/mod` | user-level | use the tool for module cache |
| Ruby/PHP/Perl/Elixir/OCaml | bundler, RubyGems `.gem`, composer, CPAN build, hex, opam download cache | see TODO LX-03 | user-level | |

## 7. Source snapshots

| Source | Snapshot inspected |
|---|---|
| tw93/Mole `main` | `1ca807b364cc733ec9f5527fb0c0f36a58d024fc` |
| tw93/Mole `linux` | `72ccfa2ccab1636099e6b9391718051bd05c7899` |
| tw93/Mole `windows` | `0f9b11134eb14f8a1305a6e1bc9271ef886f5215` |
| BleachBit | `cleaners/*.xml` = 109 cleaners, incl. `windows_explorer` (mru, recent_documents, run, search_history, shellbags, thumbnails), `windows_defender`, `windows_media_player`, `internet_explorer`, `winrar`, `winzip`, `microsoft_edge`, `safari_windows`, `thunderbird`, `zoom`, `slack`, `vscode`, `claude`, `chatgpt`, `docker`, `journald`, `snap`, `pacman`, `dnf`, `apt`, `x11`, `gnome`, `kde`, `localizations`, `bash`, `zsh`, `fish`, `wine`, `winetricks`; `--update-winapp2` supported |
| BCUninstaller | 22 junk finders under `source/UninstallTools/Junk/Finders`, plus `RegistryKeyJunk`/`RegistryValueJunk`/`FileSystemJunk`/`StartupJunkNode` containers |
| winapp2.ini | Version 261121; 4,068 sections; 14,121 FileKey, 3,677 RegKey, 3,322 DetectFile, 86 ExcludeKey; CC-BY-SA-4.0 |
| Czkawka CLI | 15 tools: Duplicates, EmptyFolders, BiggestFiles, DiskUsage, EmptyFiles, Temporary, SimilarImages, SameMusic, InvalidSymlinks, BrokenFiles, SimilarVideos, BadExtensions, BadNames, VideoOptimizer, ExifRemover |
| Stacer | System cleaner: package cache, crash reports (`/var/crash`), app logs (`/var/log`), app cache (`~/.cache`), trash |
| Pearcleaner | `Locations.swift` standard Library subdirectories, app scan roots, skip paths; reverse-path and pkg-receipt lookup; Spotlight supplemental search |
| Mole Windows clean sections | User essentials (temp, error reports, SquirrelTemp, Electron updaters, user logs), Browser caches, Application caches, GPU shader caches, Applications (Office, OneDrive, Google Drive, Adobe, Autodesk, gaming platforms, game media), Developer tools, System cleanup (Windows logs, installer cache, NVIDIA driver installers) |

## 8. Cross-corpus notes and non-goals

- **Do not copy private-data deletion behavior.** winapp2 and BleachBit delete
  cookies, sessions, autofill, saved passwords, MRU lists and shellbags.
  Dialysis treats those as user data: report at most, never default-delete.
- **Registry cleaning is out of scope** for Dialysis clean. Leftover reporting
  (BCU-style) is in scope only under `uninstall`, with backup/undo.
- **Model stores are not caches.** `~/.ollama`, `~/.cache/huggingface`,
  `~/.cache/lm-studio` (and equivalents on other OSes) are explicitly excluded
  by mole Linux; Dialysis should carry the same exclusion and test it.
- **Opt-in classes** stay opt-in: GPU shaders, Wine/Lutris shaders, system
  package caches, Windows Update/Delivery Optimization, browser-profile
  caches that force recompilation or re-download, device support files.
- **Process/ownership guards** are mandatory before deleting: browser/Electron
  app caches while running, package-manager locks, and locked files on Windows.
- **Age guards** for temp/installers/game media (7d temp, 14d installers, 7d
  project artifacts, user-configured game media).
- **Licensing hygiene.** mole, BleachBit and Stacer are GPL — behavior and
  category research only. winapp2 data is CC-BY-SA-4.0 — consume at runtime as
  an opt-in user-supplied corpus with attribution, do not embed. Pearcleaner
  is source-available with a Commons Clause — ideas only. BCU (Apache-2.0) and
  Czkawka (MIT) are the most reusable permissively.
