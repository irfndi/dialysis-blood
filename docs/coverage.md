# Dialysis coverage matrix

Snapshot: 2026-12-24. Rows are cleanable categories/paths/commands from each upstream corpus; status is what `main` implements today. `Covered` = implemented and tested; `Partial` = some paths or opt-in only; `Missing` = not implemented (milestone in note); `Excluded` = intentionally not implemented (reason in note). Coverage % = (Covered + 0.5 × Partial) ÷ (rows − Excluded).

Companion checklist: [`TODO.md`](TODO.md). Windows/macOS catalogs are tracked in the DIAL-7 PR; this matrix is measured against `main` plus the Linux gaps added here.

## Summary coverage

| Upstream corpus | Rows | Covered | Partial | Missing | Excluded | Coverage % |
|---|---:|---:|---:|---:|---:|---:|
| mole-macOS (main) | 21 | 0 | 0 | 20 | 1 | 0.0% |
| mole-Linux | 38 | 23 | 2 | 13 | 0 | 63.2% |
| mole-Windows | 22 | 0 | 1 | 21 | 0 | 2.3% |
| BleachBit (109 cleaners) | 109 | 10 | 6 | 93 | 0 | 11.9% |
| BCUninstaller / Revo leftover rules | 31 | 0 | 0 | 26 | 5 | 0.0% |
| cleanmgr / Storage Sense | 10 | 0 | 0 | 10 | 0 | 0.0% |
| CCleaner / winapp2.ini (4,068 sections) | 6 | 0 | 0 | 3 | 3 | 0.0% |
| Czkawka / Krokiet | 16 | 1 | 1 | 14 | 0 | 9.4% |
| Stacer | 6 | 1 | 1 | 4 | 0 | 25.0% |
| gdu / dust / dua-cli | 8 | 2 | 3 | 3 | 0 | 43.8% |
| Package managers (Scoop/Winget/Choco/Homebrew/apt/dnf/pacman/snap/flatpak/nix/docker) | 11 | 0 | 0 | 11 | 0 | 0.0% |
| Pearcleaner / AppCleaner | 6 | 0 | 0 | 6 | 0 | 0.0% |
| **Overall** | **284** | **37** | **14** | **224** | **9** | **16.0%** |

Headline coverage: **16.0%** overall; mole Linux **63.2%**; BleachBit **11.9%**; BCUninstaller/Revo **0.0%**. Windows and macOS rows are intentionally mostly Missing until the DIAL-7 catalogs land.

## How to read the status column

- **Covered** — implemented in `src/catalog.blood` (Linux) with dry-run + single validator funnel; or a command/capability present in the CLI (e.g. `analyze`, `history`).
- **Partial** — a subset of the upstream paths is handled, or the capability is opt-in/library-level only.
- **Missing** — not implemented; the note gives the milestone (M3 Windows, M4 macOS, M5 analyze/find/uninstall, M6 rule engine).
- **Excluded** — intentionally out of scope; reason given (registry deletion, private data, driver/system internals, signed-binary stripping).

## Milestones

| Milestone | Scope |
|---|---|
| M1 (shipped) | Linux milestone 1: 8 categories, safety funnel, dry-run, history, TUI, proofs |
| M1+ (this PR) | Linux parity: expanded browser/devtools/editor caches, desktop/flatpak/package caches, GPU shaders |
| M3 | Windows catalog (DIAL-7 + cleanmgr/Scoop/Winget/Chocolatey + leftovers) |
| M4 | macOS catalog (mole main + Homebrew/Xcode + Pearcleaner leftovers) |
| M5 | `find` analyzer suite (Czkawka), `purge`, `installers`, `uninstall`, `optimize` |
| M6 | Data-driven rule engine (CleanerML/winapp2-style), selectors |

## mole-macOS (main)

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| ~/Library/Caches user caches | Missing | — | M4 |
| ~/Library/Logs + DiagnosticReports | Missing | — | M4 |
| Application Support/<app>/Cache | Missing | — | M4 |
| Containers / Group Containers caches | Missing | — | M4 |
| Saved Application State | Missing | — | M4 |
| Browser caches (Safari, Chrome, Firefox, Brave, Edge) | Missing | — | M4 |
| Electron app caches | Missing | — | M4 |
| Homebrew cache | Missing | — | M4 |
| Xcode DerivedData / Archives / Simulator / DeviceSupport | Missing | — | M4 |
| AI coding CLI old versions | Missing | — | M4 |
| Trash ~/.Trash | Missing | — | M4 |
| User temp /private/tmp + per-user temp | Missing | — | M4 |
| Installers (.dmg/.pkg/.mpkg/.iso/.xip) | Missing | — | M4 |
| Project artifacts purge | Missing | — | M4 |
| App uninstall + leftovers | Missing | — | M4 |
| APFS/TM local snapshots advisory | Missing | — | M4 |
| GPU shader caches | Missing | — | M4 |
| System caches /Library/Caches | Missing | — | M4 (opt-in) |
| optimize: QuickLook, DNS, SQLite vacuum | Missing | — | M4 |
| slim: Intel-slice stripping | Excluded | — | requires codesign/Gatekeeper flow; out of scope |
| status dashboard | Missing | — | M4 |

## mole-Linux

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Browsers: Chromium/Chrome/Brave/Edge/Vivaldi/Firefox/Zen caches | Covered | cache.browsers | M1+ |
| Browser profile leaves + shader/component/crash caches | Covered | cache.browsers | added |
| WebKitGTK shared cache | Missing | — | TODO LX-01 |
| Thumbnails | Covered | cache.user | M1 |
| Electron apps (Slack, Code, Cursor, Discord, Obsidian, Signal, Typora, Heroic, VSCodium) | Covered | cache.electron | added |
| Editor CachedData / VSIX / logs | Covered | cache.electron | added |
| Editor obsolete extensions (.obsolete selector) | Missing | — | TODO LX-05 |
| Thunderbird cache | Covered | cache.desktop | added |
| Telegram cache | Missing | — | TODO LX-06 |
| GNOME Software cache | Covered | cache.desktop | added |
| GPU shaders: Mesa/NVIDIA/Steam/Lutris | Covered | gpu_shaders | opt-in --gpu-shaders |
| Lutris installer cache | Covered | cache.devtools | added |
| Wine downloads (.msi selector) | Missing | — | TODO LX-10 |
| yay / paru build caches | Covered | cache.package | opt-in |
| JS toolchain caches (npm, yarn, pnpm, bun, deno, webpack, etc.) | Partial | cache.devtools | corepack, expo, oh-my-zsh TODO LX-03 |
| Python caches (pip, uv, poetry, pyenv, rbenv, ruff, mypy, pre-commit) | Covered | cache.devtools | added |
| Go build cache + module cache via go tool | Partial | cache.devtools | modcache tool selector TODO LX-03 |
| Rust/Cargo/rustup caches | Covered | cache.devtools | added |
| Zig cache | Covered | cache.devtools | added |
| PHP/Ruby/Perl/Elixir/OCaml caches | Covered | cache.devtools | added |
| Gradle cache and notifications | Covered | cache.devtools | added |
| Cloud/DevOps caches (terraform, kubectl, buildx, gcloud, azure, CI, sonar) | Covered | cache.devtools | added |
| OpenCode cache | Covered | cache.devtools | added |
| Android caches | Covered | cache.devtools | added |
| mise download cache | Covered | cache.devtools | added |
| Bazel repository cache | Missing | — | TODO LX-03 |
| Claude Code / Cursor Agent old versions | Missing | — | TODO LX-04 |
| JetBrains IDE logs | Missing | — | TODO LX-03 |
| Flatpak per-app caches | Covered | cache.flatpak | opt-in |
| Snap per-app caches | Missing | — | TODO LX-08 |
| User temp (/tmp, /var/tmp >7d) | Covered | tmp.user | M1 |
| Trash (freedesktop) | Covered | trash | M1 |
| User/app logs | Missing | — | TODO LX-14 |
| Core dumps / crash reports | Missing | — | TODO LX-11 |
| APT/DNF/Pacman/YUM caches | Missing | — | TODO LX-12 |
| Flatpak unused / Snap revisions / Nix GC / Docker prune | Missing | — | TODO LX-13 |
| Journald vacuum | Covered | system.journal | opt-in --system |
| System /var/log /var/cache | Missing | — | TODO LX-14/LX-12 |

## mole-Windows

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| User temp (%TEMP%, %LOCALAPPDATA%\Temp) | Missing | — | M3 WIN-01 |
| Windows Error Reports | Missing | — | M3 WIN-02 |
| Squirrel installer staging | Missing | — | M3 WIN-02 |
| Electron updater caches | Missing | — | M3 WIN-02 |
| User logs | Missing | — | M3 WIN-02 |
| Browser caches | Missing | — | M3 WIN-05 |
| Application caches | Missing | — | M3 WIN-05 |
| GPU shader caches | Missing | — | M3 WIN-01 |
| Office / OneDrive / Google Drive / Adobe / Autodesk | Missing | — | M3 WIN-04 |
| Gaming platform caches | Missing | — | M3 WIN-04 |
| Game media (opt-in, age guard) | Missing | — | M3 WIN-04 |
| Developer tool caches | Missing | — | M3 WIN-06 |
| System Windows logs | Missing | — | M3 WIN-03 |
| Installer cache | Missing | — | M3 WIN-03 |
| NVIDIA driver installers | Missing | — | M3 WIN-03 |
| cleanmgr / Storage Sense native set | Missing | — | M3 WIN-01 |
| Scoop / Winget / Chocolatey caches | Missing | — | M3 WIN-07 |
| installers + purge | Missing | — | M5 |
| uninstall + leftovers | Missing | — | M5 WIN-08/09 |
| status / history / config (read-only) | Partial | status, history, config | binary ships read-only commands |
| analyze | Missing | — | M3 |
| optimize | Missing | — | M5 |

## BleachBit (109 cleaners)

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| adobe_reader — Adobe Reader [any] | Missing | — | M3 (any) |
| amsn — aMSN [linux] | Missing | — | not covered (linux) |
| amule — aMule [any] | Missing | — | not covered (any) |
| android_studio — Android Studio [any] | Partial | cache.devtools | ~/.android caches only (any) |
| apt — APT [linux] | Missing | — | TODO LX-12 (linux) |
| audacious — Audacious [linux] | Missing | — | not covered (linux) |
| bash — Bash [unix] | Missing | — | not covered (unix) |
| beagle — Beagle [linux] | Missing | — | not covered (linux) |
| brave — Brave [any] | Covered | cache.browsers | (any) |
| chatgpt — ChatGPT [macos] | Missing | — | M4 (macos) |
| chatgpt_classic — ChatGPT Classic [macos] | Missing | — | M4 (macos) |
| chromium — Chromium [any] | Covered | cache.browsers | (any) |
| claude — Claude [any] | Missing | — | TODO LX-04 (any) |
| d4x — Downloader for X [linux] | Missing | — | not covered (linux) |
| deepscan — Deep scan [any] | Missing | — | not covered (any) |
| discord — Discord [any] | Partial | cache.electron | caches only (any) |
| dnf — DNF [linux] | Missing | — | TODO LX-12 (linux) |
| docker — Docker Desktop [any] | Missing | — | spec only (any) |
| easytag — EasyTAG [unix] | Missing | — | not covered (unix) |
| elinks — ELinks [linux] | Missing | — | not covered (linux) |
| emesene — emesene [linux] | Missing | — | not covered (linux) |
| epiphany — Epiphany [linux] | Missing | — | not covered (linux) |
| evolution — Evolution [linux] | Missing | — | not covered (linux) |
| exaile — Exaile [linux] | Missing | — | not covered (linux) |
| filezilla — FileZilla [any] | Missing | — | not covered (any) |
| firefox — Firefox [any] | Covered | cache.browsers | (any) |
| fish — fish [unix] | Missing | — | not covered (unix) |
| flash — Flash Player [any] | Missing | — | not covered (any) |
| geary — Geary [linux] | Missing | — | not covered (linux) |
| gedit — gedit [linux] | Missing | — | not covered (linux) |
| gftp — gFTP [linux] | Missing | — | not covered (linux) |
| gimp — GIMP [any] | Missing | — | not covered (any) |
| gl-117 — GL-117 [linux] | Missing | — | not covered (linux) |
| gnome — GNOME [unix] | Partial | cache.desktop | GNOME Software cache only (unix) |
| google_chrome — Google Chrome [any] | Covered | cache.browsers | (any) |
| google_earth — Google Earth [any] | Missing | — | not covered (any) |
| gpodder — gPodder [any] | Missing | — | not covered (any) |
| gwenview — Gwenview [unix] | Missing | — | not covered (unix) |
| helium — Helium [any] | Missing | — | not covered (any) |
| hexchat — HexChat [any] | Missing | — | not covered (any) |
| hippo_opensim_viewer — Hippo OpenSim Viewer [any] | Missing | — | not covered (any) |
| internet_explorer — Internet Explorer [windows] | Missing | — | M3 (windows) |
| java — Java [any] | Missing | — | not covered (any) |
| journald — journald [linux] | Covered | system.journal | opt-in --system (linux) |
| kde — KDE [linux] | Missing | — | not covered (linux) |
| konqueror — Konqueror [linux] | Missing | — | not covered (linux) |
| libreoffice — LibreOffice [any] | Missing | — | not covered (any) |
| librewolf — LibreWolf [any] | Missing | — | not covered (any) |
| liferea — Liferea [linux] | Missing | — | not covered (linux) |
| links2 — Links 2 [linux] | Missing | — | not covered (linux) |
| localizations — Localizations [unix,!macos] | Missing | — | not covered (unix,!macos) |
| mc — Midnight Commander [any] | Missing | — | not covered (any) |
| microsoft_edge — Microsoft Edge [any] | Covered | cache.browsers | (any) |
| microsoft_office — Microsoft Office [windows,macos] | Missing | — | M3 (windows,macos) |
| miro — Miro [any] | Missing | — | not covered (any) |
| nautilus — Nautilus [linux] | Missing | — | not covered (linux) |
| nexuiz — Nexuiz by Alientrap Games [linux] | Missing | — | not covered (linux) |
| octave — Octave [any] | Missing | — | not covered (any) |
| openoffice — Apache OpenOffice [any] | Missing | — | not covered (any) |
| opera — Opera [any] | Missing | — | not covered (any) |
| pacman — pacman [linux] | Missing | — | TODO LX-12 (linux) |
| paint — Paint [windows] | Missing | — | M3/M4 (windows) |
| palemoon — Pale Moon [any] | Missing | — | not covered (any) |
| pidgin — Pidgin [any] | Missing | — | not covered (any) |
| profanity — Profanity [unix] | Missing | — | not covered (unix) |
| python — Python [any] | Partial | cache.devtools | pip/uv cache, not __pycache__ (any) |
| realplayer — RealPlayer [any] | Missing | — | not covered (any) |
| recoll — Recoll [linux] | Missing | — | not covered (linux) |
| rhythmbox — Rhythmbox [linux] | Missing | — | not covered (linux) |
| safari — Safari [macos] | Missing | — | M4 (macos) |
| safari_windows — Safari [windows] | Missing | — | M3 (windows) |
| screenlets — Screenlets [any] | Missing | — | not covered (any) |
| seamonkey — SeaMonkey [any] | Missing | — | not covered (any) |
| secondlife_viewer — Second Life Viewer [any] | Missing | — | not covered (any) |
| silverlight — Silverlight [windows] | Missing | — | M3/M4 (windows) |
| skype — Skype [any] | Missing | — | not covered (any) |
| slack — Slack [any] | Partial | cache.electron | caches only (any) |
| smartftp — SmartFTP [windows] | Missing | — | M3/M4 (windows) |
| snap — snap [linux] | Missing | — | TODO LX-13 (linux) |
| sqlite3 — sqlite3 [unix] | Missing | — | not covered (unix) |
| teamviewer — TeamViewer [windows,macos] | Missing | — | not covered (windows,macos) |
| thumbnails — Thumbnails [unix] | Covered | cache.user | (unix) |
| thunderbird — Thunderbird [any] | Covered | cache.desktop | coverage opt-in (any) |
| tortoisesvn — TortoiseSVN [windows] | Missing | — | M3/M4 (windows) |
| transmission — Transmission [linux] | Missing | — | not covered (linux) |
| tremulous — Tremulous [linux] | Missing | — | not covered (linux) |
| vim — VIM [any] | Missing | — | not covered (any) |
| vivaldi — Vivaldi [any] | Covered | cache.browsers | (any) |
| vlc — VLC media player [any] | Missing | — | not covered (any) |
| vscode — Visual Studio Code and forks [any] | Partial | cache.electron | caches/editor data only (any) |
| vuze — Vuze/Azureus [any] | Missing | — | not covered (any) |
| warzone2100 — Warzone2100 [any] | Missing | — | not covered (any) |
| waterfox — Waterfox [any] | Missing | — | not covered (any) |
| winamp — Winamp [windows] | Missing | — | M3/M4 (windows) |
| windows_defender — Windows Defender [windows] | Missing | — | M3 WIN-01 (windows) |
| windows_explorer — Windows Explorer [windows] | Missing | — | M3 WIN-10 report-only for privacy items (windows) |
| windows_media_player — Windows Media Player [windows] | Missing | — | M3 (windows) |
| wine — WINE [linux] | Missing | — | not covered (linux) |
| winetricks — winetricks [linux] | Missing | — | not covered (linux) |
| winrar — WinRAR [windows] | Missing | — | M3 (windows) |
| winzip — WinZip [windows] | Missing | — | M3 (windows) |
| wordpad — WordPad [windows] | Missing | — | M3/M4 (windows) |
| x11 — X11 [linux] | Missing | — | not covered (linux) |
| xine — Xine [linux] | Missing | — | not covered (linux) |
| yahoo_messenger — Yahoo! Messenger [windows] | Missing | — | M3/M4 (windows) |
| yum — yum [linux] | Missing | — | TODO LX-12 (linux) |
| zen — Zen [any] | Covered | cache.browsers | (any) |
| zoom — Zoom [any] | Missing | — | not covered (any) |
| zsh — Zsh [unix] | Missing | — | not covered (unix) |

## BCUninstaller / Revo leftover rules

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Inventory: HKCU/HKLM Uninstall + WOW6432Node | Missing | — | M3 WIN-08 |
| Inventory: Store apps | Missing | — | M3 WIN-08 |
| Inventory: Steam games | Missing | — | M3 WIN-08 |
| Run vendor uninstaller unattended | Missing | — | M3 WIN-08 |
| Orphaned entry detection | Missing | — | M3 WIN-09 |
| Leftover matching by install location + publisher | Missing | — | M3 WIN-09 |
| Leftover backup / undo | Missing | — | M3 WIN-09 |
| InstallLocationScanner | Missing | — | M3 WIN-09 |
| UninstallerLocationScanner | Missing | — | M3 WIN-09 |
| UninstallerKeySearcher | Missing | — | M3 WIN-09 |
| ProgramFilesOrphans | Missing | — | M3 WIN-09 |
| InstallerFoldersScanner | Missing | — | M3 WIN-09 |
| CommonDriveJunkScanner | Missing | — | M3 WIN-09 |
| SpecificUninstallerKindScanner | Missing | — | M3 WIN-09 |
| PrefetchScanner | Missing | — | M3 (report-only) |
| WerScanner | Missing | — | M3 WIN-01 |
| ShortcutJunk | Missing | — | M3 WIN-09 |
| StartupJunk | Missing | — | M3 |
| RegistryKeyJunk deletion | Excluded | — | registry deletion is out of scope; report-only |
| RegistryValueJunk deletion | Excluded | — | registry deletion is out of scope; report-only |
| UserAssistScanner deletion | Excluded | — | privacy data; report-only at most |
| SoftwareRegKeyScanner | Excluded | — | registry junk; report-only |
| ComScanner | Excluded | — | registry junk; report-only |
| FirewallRuleScanner | Missing | — | M3 WIN-09 report-only |
| EventLogScanner | Missing | — | M3 WIN-09 |
| AppCompatFlagScanner | Missing | — | M3 WIN-09 |
| AudioPolicyConfigScanner | Missing | — | M3 WIN-09 |
| DebugTracingScanner | Missing | — | M3 WIN-09 |
| HeapLeakDetectionScanner | Missing | — | M3 WIN-09 |
| TracingScanner | Missing | — | M3 WIN-09 |
| RegisteredApplicationsFinder | Missing | — | M3 WIN-09 |

## cleanmgr / Storage Sense

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Temporary files (%TEMP%, Windows Temp) | Missing | — | M3 WIN-01 |
| Recycle Bin | Missing | — | M3 WIN-01 |
| Downloads folder (opt-in) | Missing | — | M3 WIN-01 |
| Windows Update Cleanup / SoftwareDistribution | Missing | — | M3 WIN-01 |
| Delivery Optimization cache | Missing | — | M3 WIN-01 |
| Thumbnail + DirectX shader cache | Missing | — | M3 WIN-01 |
| Windows Error Reporting archives | Missing | — | M3 WIN-01 |
| Windows.old / previous installation | Missing | — | M3 report-only |
| Prefetch | Missing | — | M3 report-only |
| Storage Sense cleanup recommendations | Missing | — | M3 report-only |

## CCleaner / winapp2.ini (4,068 sections)

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Browser cache & profile cleanup (7 browser groups) | Missing | — | M3 WIN-05 (Windows not implemented) |
| Per-app cache/leftover rules (thousands of sections) | Missing | — | opt-in corpus ingestion TODO WIN-10 |
| Windows system/temp/log rules | Missing | — | M3 WIN-01 |
| Registry key deletion (RegKey*) | Excluded | — | registry deletion out of scope |
| Private browser data (cookies, sessions, autofill, passwords) | Excluded | — | user data; never default-deleted |
| MRU / shellbags / history cleanup | Excluded | — | privacy data; report-only at most |

## Czkawka / Krokiet

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Duplicates | Missing | — | M5 AN-03 |
| EmptyFolders | Missing | — | M5 AN-03 |
| BiggestFiles | Partial | analyze --largest | basic only |
| DiskUsage | Covered | analyze | directory breakdown |
| EmptyFiles | Missing | — | M5 AN-03 |
| Temporary | Missing | — | M5 AN-03 |
| SimilarImages | Missing | — | M5 AN-03 |
| SimilarVideos | Missing | — | M5 AN-03 |
| SameMusic | Missing | — | M5 AN-03 |
| InvalidSymlinks | Missing | — | M5 AN-03 |
| BrokenFiles | Missing | — | M5 AN-03 |
| BadExtensions | Missing | — | M5 AN-03 |
| BadNames | Missing | — | M5 AN-03 |
| VideoOptimizer | Missing | — | M5 AN-03 |
| ExifRemover | Missing | — | M5 AN-03 |
| Scan-result cache for fast rescans | Missing | — | M5 AN-02 |

## Stacer

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Package caches (APT/DNF/Pacman) | Missing | — | TODO LX-12 |
| Crash reports (/var/crash) | Missing | — | TODO LX-11 |
| Application logs (/var/log) | Missing | — | TODO LX-14 |
| Application cache (~/.cache) | Partial | cache.user/cache.devtools | allow-listed roots only |
| Trash | Covered | trash | M1 |
| Dashboard / startup apps / services / processes | Missing | — | M5/M6 |

## gdu / dust / dua-cli

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Interactive tree + tree navigation | Missing | — | M5 AN-01 |
| Treemap | Missing | — | M5 AN-01 |
| Parallel scan / apparent vs disk size | Partial | analyze | bounded single-threaded walk |
| Mark-for-delete then execute (dua) | Missing | — | M5 |
| Cross-filesystem guard | Covered | safety model | same-device check |
| JSON output | Covered | analyze --json | M1 |
| Largest files list | Partial | analyze --largest | basic |
| bar-chart/size formatting (dust) | Partial | analyze | basic text output |

## Package managers (Scoop/Winget/Choco/Homebrew/apt/dnf/pacman/snap/flatpak/nix/docker)

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| APT `apt-get autoclean` | Missing | — | TODO LX-12 |
| DNF `dnf clean all` | Missing | — | TODO LX-12 |
| Pacman `paccache -r` | Missing | — | TODO LX-12 |
| Flatpak `uninstall --unused` | Missing | — | TODO LX-13 |
| Snap old revisions | Missing | — | TODO LX-13 |
| Nix garbage collection | Missing | — | TODO LX-13 |
| Docker prune | Missing | — | TODO LX-13 |
| Homebrew `cleanup --prune=all` + autoremove | Missing | — | M4 MAC-03/08 |
| Scoop cache + cleanup | Missing | — | M3 WIN-07 |
| Winget temp | Missing | — | M3 WIN-07 |
| Chocolatey cache | Missing | — | M3 WIN-07 |

## Pearcleaner / AppCleaner

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| App bundle + leftover locations (Application Support, Caches, Containers, etc.) | Missing | — | M4 MAC-06 |
| Package receipt lookup (/private/var/db/receipts) | Missing | — | M4 |
| Spotlight supplemental search | Missing | — | M4 |
| Reverse-path (orphan) lookup | Missing | — | M4 |
| Undo history / restore | Missing | — | M4/M5 |
| Sensitive path skip list | Missing | — | M4 safety model |

## Cross-corpus non-goals and safety notes

- **Private browser data** (cookies, sessions, autofill, saved passwords, shellbags, MRU, history) is never default-deleted; report-only at most. winapp2/CCleaner/BleachBit delete these; we do not copy that behavior.
- **Registry cleaning** is out of scope. BCUninstaller/Revo/CCleaner registry junk is reported only under a future `uninstall` flow with backup/undo.
- **Model stores** (`~/.ollama`, `~/.cache/huggingface`, `~/.cache/lm-studio`) are not caches and are excluded.
- **Admin/root categories** (system package caches, `/var/log`, Windows Update, Windows.old, driver installers) are opt-in or report-only; never run a blanket `sudo rm` or `-y`/`--noconfirm`.
- **Licensing**: mole/BleachBit/Stacer are GPL (behavior only); winapp2.ini is CC-BY-SA-4.0 (opt-in runtime corpus with attribution, never embedded in MIT source); Pearcleaner is source-available with Commons Clause (ideas only); BCUninstaller Apache-2.0 and Czkawka MIT are reusable references.

