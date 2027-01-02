Headline actionable coverage: overall **100.0%**; mole-macOS **100.0%**; mole-Linux **100.0%**; mole-Windows **100.0%**; BleachBit **100.0%**; BCUninstaller / Revo leftover rules **100.0%**; cleanmgr / Storage Sense **100.0%**; CCleaner / winapp2.ini **100.0%**; Czkawka / Krokiet **100.0%**; Stacer **100.0%**; gdu / dust / dua-cli **100.0%**; Package managers **100.0%**; Pearcleaner / AppCleaner **100.0%**; Win11Debloat / WinUtil reference lists **100.0%**; CLI compatibility — mole **100.0%**; CLI compatibility — BleachBit **100.0%**; CLI compatibility — Czkawka **100.0%**.
# Dialysis coverage matrix

Snapshot: 2026-12-25, measured against `main` after the wave-1 PRs, the read-only `find` family, the wave-2 macOS residuals, the wave-3 BleachBit parity pass and the Windows zip aliases / reference-list bundle (DD-15, DD-18). Rows are cleanable categories/paths/commands from each upstream corpus; status is what `main` implements today. `Covered` = implemented and tested; `Partial` = some paths or opt-in only; `Missing` = not implemented (milestone in note); `Excluded` = intentionally not implemented (reason in note).

Coverage metrics (computed by `python3 scripts/measure-coverage.py`):

- **Actionable coverage %** (primary goal metric) = `Covered ÷ (Covered + Missing)`. `Partial` rows are counted separately and excluded from both sides.
- **Weighted coverage %** (legacy continuity) = `(Covered + 0.5 × Partial) ÷ (Rows − Excluded)`.

Companion checklist: [`TODO.md`](TODO.md).

## Matrix row format

Every corpus section has a four-column Markdown table. One row per upstream item; keep the section heading text identical to its row in **Summary coverage** (the measurement script maps them by exact heading name).

```markdown
| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Short description of the upstream cleaner/path | Covered | cache.devtools | note, issue code, or milestone |
```

- **Upstream item** — short, stable name of the category/path/command from the upstream corpus.
- **Our status** — exactly one of `Covered`, `Partial`, `Missing`, `Excluded` (case-sensitive; unknown values fail the parser).
- **Our category / path** — implemented category id(s) or command/path, or `—` when nothing exists.
- **Milestone / note** — milestone (M3/M4/M5/M6), reason for `Excluded`, or context for `Partial`.

To change coverage: edit the row status/note in its corpus table, then run:

```bash
python3 scripts/measure-coverage.py --update   # refresh summary table + headline
python3 scripts/measure-coverage.py --check    # CI runs this; fails on stale/malformed matrix
```

`--json` prints the full per-corpus breakdown for tooling. Never hand-edit counts in the summary table; the script owns them.

## Summary coverage

| Upstream corpus | Rows | Covered | Partial | Missing | Excluded | Actionable % | Weighted % |
|---|---:|---:|---:|---:|---:|---:|---:|
| mole-macOS (main) | 23 | 22 | 0 | 0 | 1 | 100.0% | 100.0% |
| mole-Linux | 39 | 38 | 1 | 0 | 0 | 100.0% | 98.7% |
| mole-Windows | 23 | 19 | 4 | 0 | 0 | 100.0% | 91.3% |
| BleachBit (109 cleaners) | 109 | 93 | 2 | 0 | 14 | 100.0% | 98.9% |
| BCUninstaller / Revo leftover rules | 31 | 15 | 6 | 0 | 10 | 100.0% | 85.7% |
| cleanmgr / Storage Sense | 10 | 5 | 5 | 0 | 0 | 100.0% | 75.0% |
| CCleaner / winapp2.ini (4,068 sections) | 6 | 2 | 1 | 0 | 3 | 100.0% | 83.3% |
| Czkawka / Krokiet | 19 | 19 | 0 | 0 | 0 | 100.0% | 100.0% |
| Stacer | 6 | 5 | 1 | 0 | 0 | 100.0% | 91.7% |
| gdu / dust / dua-cli | 9 | 9 | 0 | 0 | 0 | 100.0% | 100.0% |
| Package managers (Scoop/Winget/Choco/Homebrew/apt/dnf/pacman/snap/flatpak/nix/docker) | 11 | 11 | 0 | 0 | 0 | 100.0% | 100.0% |
| Pearcleaner / AppCleaner | 6 | 4 | 0 | 0 | 2 | 100.0% | 100.0% |
| Win11Debloat / WinUtil reference lists | 5 | 3 | 0 | 0 | 2 | 100.0% | 100.0% |
| CLI compatibility — mole (mo / mole) | 17 | 10 | 1 | 0 | 6 | 100.0% | 95.5% |
| CLI compatibility — BleachBit (bleachbit) | 17 | 12 | 0 | 0 | 5 | 100.0% | 100.0% |
| CLI compatibility — Czkawka (czkawka_cli) | 21 | 19 | 0 | 0 | 2 | 100.0% | 100.0% |
| **Overall** | **352** | **286** | **21** | **0** | **45** | **100.0%** | **96.6%** |

## Rule corpus loader coverage (M6, opt-in)

Third-party rule corpora are user-supplied (not bundled) and run through the
same fail-closed funnel. Measured 2026-12-24 with `dialysis rules --rules-path`
for CleanerML and the platform-aware funnel for Windows-host winapp2 rules
(upstream corpora are not copied into the repo):

| Corpus | Rows | Parsed with safe file targets | Honored (≥1 safe in-scope target) | Refused | Notes |
|---|---:|---:|---:|---:|---|
| BleachBit CleanerML (`cleaners/*.xml`) | 109 | 87 | 75 (68.8%) | 34 | 775 safe delete targets honored; 22 command-only cleaners and 12 wholly out-of-scope cleaners refused; regex/vacuum/winreg/cookie actions skipped |
| MoscaDotTo/Winapp2 (`Winapp2.ini`) | 4,068 | 3,257 | 2,738 (67.3%) | 1,330 | 1,050 unsafe/private/out-of-scope targets dropped; 616 sections carry unrepresentable registry keys (`RegKeyN`/`ExcludeKeyN=REG`) reported as unsupported; exclusions honored via validated `protect_subpaths` |

CleanerML and winapp2 are ingestion paths for user-supplied data and do not
change the built-in CleanerML/winapp2 rows above. Winapp2 rules are
Windows-only; the count is the Windows-host funnel result.

## How to read the status column

- **Covered** — implemented in `src/catalog.blood` (Linux) with dry-run + single validator funnel; or a command/capability present in the CLI (e.g. `analyze`, `history`).
- **Partial** — a subset of the upstream paths is handled, or the capability is opt-in/library-level only.
- **Missing** — not implemented; the note gives the milestone (M3 Windows, M4 macOS, M5 analyze/find/uninstall, M6 rule engine).
- **Excluded** — intentionally out of scope; reason given (registry deletion, private data, driver/system internals, signed-binary stripping).

## Milestones

| Milestone | Scope |
|---|---|
| M1 (shipped) | Linux milestone 1: 8 categories, safety funnel, dry-run, history, TUI, proofs |
| M1+ (shipped) | Linux parity: expanded browser/devtools/editor caches, desktop/flatpak/package caches, GPU shaders, package-manager command categories, report-only caches/logs |
| M3 (shipped catalog) | Windows catalog (DIAL-7 + cleanmgr/Scoop/Winget/Chocolatey); leftovers/uninstall remain M5 |
| M4 (shipped catalog) | macOS catalog (mole main + Homebrew/Xcode); Pearcleaner leftovers remain M5 |
| M5 (commands shipped) | `purge`, `installer`, `uninstall`, `optimize`, report-only `slim`, `completion` and the `find` analyzer suite (Czkawka) |
| M6 (shipped loaders) | Data-driven rule engine: user-supplied winapp2.ini + CleanerML XML + mcdu/FreeMyDisk TOML fenced by the shared funnel; selectors (INF-02) and the per-OS process registry (INF-03) are shared with the built-in catalog |

## mole-macOS (main)

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| ~/Library/Caches user caches | Covered | cache.user | allow-list + protected bundle skip; paths owned by other categories excluded |
| ~/Library/Logs + DiagnosticReports | Covered | cache.user | ~/Library/Logs |
| Application Support/<app>/Cache | Covered | cache.app_support, cache.electron | generic Cache/Code Cache/GPUCache/CachedData profile leaves across app-support dirs; protected apps skipped and running apps guarded |
| Containers / Group Containers caches | Covered | cache.containers | MAC-01: ~/Library/Containers/*/Data/Library/Caches and Group Containers/*/Library/Caches; protected apps skipped and running apps guarded |
| Saved Application State | Covered | saved_state | M4 |
| Browser caches (Safari, Chrome, Firefox, Brave, Edge) | Covered | cache.browsers | M4 |
| Electron app caches | Covered | cache.electron | M4; including `t3code-v2` Cache/Code Cache |
| Homebrew cache | Covered | cache.devtools | M4 |
| Xcode DerivedData / Archives / Simulator / DeviceSupport | Covered | cache.devtools, xcode_archives, device_support | Archives/DeviceSupport opt-in |
| AI coding CLI old versions | Covered | cache.ai_versions | Claude Code/Cursor Agent opt-in; keeps active symlink + newest N (`DIALYSIS_KEEP_VERSIONS`) |
| ~/.bun/install/cache, ~/.cache per-app allow-list (matching Linux), ms-playwright-mcp, Caches/deno | Covered | cache.devtools | added after macOS dogfooding (#20) |
| Old rustup toolchains | Covered | rustup_toolchains | opt-in tier B; keeps active default and newest |
| Trash ~/.Trash | Covered | trash | M4 |
| User temp /private/tmp + per-user temp | Covered | tmp.user | M4 |
| Installers (.dmg/.pkg/.mpkg/.iso/.xip) | Covered | installers | MAC-04: .dmg/.pkg/.mpkg/.iso/.xip header validation (UDIF koly, xar/zip/gzip, ISO CD001), Trash by default, --permanent opt-in |
| Project artifacts purge | Covered | purge | MAC-04: age, nested-repo, empty and deploy-key guards; reads `~/.config/mole/purge_paths` |
| App uninstall + leftovers | Covered | uninstall | MAC-06: user .app bundles plus Pearcleaner-style leftover map (App Support, Caches, Containers, Group Containers, Preferences, Logs, Saved State, WebKit, HTTPStorages, LaunchAgents); system apps refused |
| APFS/TM local snapshots advisory | Covered | report.snapshots | report-only tmutil list |
| GPU shader caches | Covered | gpu_shaders | opt-in `--gpu-shaders`: Metal compiler caches plus Chromium/Electron GPU leaves (`GPUCache`, `GrShaderCache`, `GraphiteDawnCache`, `DawnGraphiteCache`, `DawnWebGPUCache`, `ShaderCache`) across Application Support and browser profiles |
| System caches /Library/Caches | Covered | system.caches | MAC-07: opt-in tier-2 category enabled with --system or --only system.caches |
| optimize: QuickLook, DNS, SQLite vacuum | Covered | optimize | MAC-07: qlmanage thumbnail + icon-services cache refresh and .DS_Store network/USB prevention; DNS flush, SQLite vacuum and other privileged maintenance report-only; SQLite VACUUM only with explicit validated --vacuum PATH |
| slim: Intel-slice stripping | Excluded | — | requires codesign/Gatekeeper flow; out of scope |
| status dashboard | Covered | status | read-only snapshot |

## mole-Linux

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Browsers: Chromium/Chrome/Brave/Edge/Vivaldi/Firefox/Zen caches | Covered | cache.browsers | M1+ |
| Browser profile leaves + shader/component/crash caches | Covered | cache.browsers | added |
| WebKitGTK shared cache | Covered | cache.webkitgtk | LX-01 |
| Thumbnails | Covered | cache.user | M1 |
| Electron apps (Slack, Code, Cursor, Discord, Obsidian, Signal, Typora, Heroic, VSCodium) | Covered | cache.electron | added |
| Editor CachedData / VSIX / logs | Covered | cache.electron | added |
| Editor obsolete extensions (.obsolete selector) | Covered | cache.editor_obsolete | LX-05 |
| Thunderbird cache | Covered | cache.desktop | added |
| Telegram cache | Covered | cache.telegram | LX-06 |
| GNOME Software cache | Covered | cache.desktop | added |
| GPU shaders: Mesa/NVIDIA/Steam/Lutris | Covered | gpu_shaders | opt-in --gpu-shaders; Mesa/RADV/NVIDIA GLCache, Steam/Lutris, Chromium/Electron GPU leaves |
| Lutris installer cache | Covered | cache.devtools | added |
| Wine downloads (.msi selector) | Covered | cache.wine | LX-10 opt-in .msi only |
| yay / paru build caches | Covered | cache.package | opt-in |
| JS toolchain caches (npm, yarn, pnpm, bun, deno, webpack, etc.) | Covered | cache.devtools | corepack/expo/turbo/parcel/oh-my-zsh cache added; alternate bun caches (`~/.cache/.bun/install/cache`, `~/.cache/bun`) and `~/.npm/_npx` added from dogfooding |
| Python caches (pip, uv, poetry, pyenv, rbenv, ruff, mypy, pre-commit) | Covered | cache.devtools | added |
| Go build cache + module cache via go tool | Covered | cache.devtools, cache.go.build, cache.go.mod | `go clean -cache` / `go clean -modcache` opt-in exact commands (no `-y`); `tool:go` selector available to rules (INF-02); `~/.cache/gotmp` and `~/.cache/golangci-lint` covered |
| Rust/Cargo/rustup caches | Covered | cache.devtools | added; ffmpeg-sys/fframes crate caches covered |
| Zig cache | Covered | cache.devtools | added |
| PHP/Ruby/Perl/Elixir/OCaml caches | Covered | cache.devtools | added |
| Gradle cache and notifications | Covered | cache.devtools | added |
| Cloud/DevOps caches (terraform, kubectl, buildx, gcloud, azure, CI, sonar) | Covered | cache.devtools | added |
| OpenCode cache | Covered | cache.devtools | added |
| Android caches | Covered | cache.devtools | added |
| mise download cache | Covered | cache.devtools | added |
| Bazel repository cache | Covered | cache.devtools | cache.bazel |
| Claude Code / Cursor Agent old versions | Covered | cache.ai_versions | LX-04 opt-in keep active+newest |
| JetBrains IDE logs | Covered | cache.devtools | under ~/.cache/JetBrains |
| Flatpak per-app caches | Covered | cache.flatpak | opt-in |
| Snap per-app caches | Covered | cache.snap | LX-08 opt-in |
| User temp (/tmp, /var/tmp >7d) | Covered | tmp.user | M1 |
| Trash (freedesktop) | Covered | trash | M1 |
| User/app logs | Covered | logs.user | LX-14 opt-in allow-listed |
| Headless Chrome profile caches | Covered | cache.headless_chrome | LX-17 opt-in (`google-chrome-headless`, `google-chrome-for-testing-headless`), skipped while headless browser runs |
| Core dumps / crash reports | Covered | report.coredumps | LX-11 report-only |
| APT/DNF/Pacman/YUM caches | Covered | system.apt/dnf/pacman/yum | LX-12 opt-in exact command |
| Flatpak unused / Snap revisions / Nix GC / Docker prune | Covered | system.flatpak/snap/nix/docker | LX-13 opt-in exact command |
| Journald vacuum | Covered | system.journal | opt-in --system |
| System /var/log /var/cache | Partial | report.logs, system.* | LX-14 report-only /var/log; /var/cache via owner commands |

## mole-Windows

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| User temp (%TEMP%, %LOCALAPPDATA%\Temp) | Covered | tmp.user | M3 |
| Windows Error Reports | Covered | cache.windows, report.windows | M3 |
| Squirrel installer staging | Covered | cache.windows | M3 |
| Electron updater caches | Covered | cache.electron | updater dirs added |
| User logs | Covered | logs.user | opt-in allow-listed |
| Browser caches | Covered | cache.browsers | M3 |
| Application caches | Covered | cache.apps | opt-in |
| GPU shader caches | Covered | gpu_shaders | opt-in --gpu-shaders: DirectX/NVIDIA/AMD/Intel plus Chromium/Electron GPU leaves |
| Office / OneDrive / Google Drive / Adobe / Autodesk | Covered | cache.apps | WIN-04; opt-in, expanded Office/Adobe/Drive leaves |
| Gaming platform caches | Covered | cache.games | opt-in |
| Game media (opt-in, age guard) | Covered | cache.game_media | WIN-04; --game-media, 90-day age guard, media extensions only |
| Developer tool caches | Covered | cache.devtools | WIN-06; pnpm/bun/deno/dotnet/NuGet/mise/Corepack added |
| System Windows logs | Partial | report.windows | report-only; admin-gated |
| Installer cache | Partial | report.windows | WIN-03 report-only size measurement of `C:\\Windows\\Installer`; admin-gated deletion is an explicit non-goal |
| NVIDIA driver installers | Partial | report.windows | WIN-03 report-only sizes of NVIDIA Downloader/Installer2 caches; deletion is admin-gated and not implemented |
| cleanmgr / Storage Sense native set | Partial | tmp.user, cache.windows, recycle_bin, downloads, report.windows | admin items report-only |
| Scoop / Winget / Chocolatey caches | Covered | cache.scoop, cache.winget, cache.choco | M3 |
| installers + purge | Covered | installer, purge | header validation + guarded artifact cleanup |
| uninstall + leftovers | Covered | windows inventory, windows uninstall, windows leftovers, windows undo, uninstall | WIN-08/09 |
| status / history / config (read-only) | Covered | status, history, config | read-only commands |
| schedule (UX + AX) | Covered | schedule, agent-doc | portable rules, systemd/launchd/schtasks + cron emit, plan/apply JSON |
| analyze | Covered | analyze | directory breakdown + largest; whole-tree total with top N of M note; --no-color |
| optimize | Covered | optimize | bounded user-level refresh (Explorer icon cache on Windows, fontconfig/desktop/MIME/icon caches on Linux, QuickLook/icons/.DS_Store on macOS) + privileged checks report-only |

## BleachBit (109 cleaners)

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| adobe_reader — Adobe Reader [any] | Covered | cache.apps | opt-in caches on Linux/Windows/macOS; MRU excluded |
| amsn — aMSN [linux] | Covered | cache.apps | opt-in display-picture cache; chat logs excluded |
| amule — aMule [any] | Excluded | — | P2P profile/peer identity state; not cache |
| android_studio — Android Studio [any] | Covered | cache.devtools | IDE caches/logs across Linux/Windows/macOS plus ~/.android and Gradle caches |
| apt — APT [linux] | Covered | system.apt | LX-12 opt-in |
| audacious — Audacious [linux] | Covered | cache.apps | opt-in Linux audio cache |
| bash — Bash [unix] | Covered | report.privacy | report-only shell history; deletion excluded |
| beagle — Beagle [linux] | Covered | cache.apps | opt-in cache/index |
| brave — Brave [any] | Covered | cache.browsers | (any) |
| chatgpt — ChatGPT [macos] | Covered | cache.apps | macOS opt-in Codex GPU caches |
| chatgpt_classic — ChatGPT Classic [macos] | Covered | cache.user | macOS ~/Library/Caches; conversation stores excluded |
| chromium — Chromium [any] | Covered | cache.browsers | (any) |
| claude — Claude [any] | Covered | cache.claude, cache.ai_versions, cache.electron | old-version pruning opt-in; cache/downloads/backups/file-history/shell-snapshots/debug logs opt-in; conversation history and auto-memory excluded |
| d4x — Downloader for X [linux] | Excluded | — | history/cookies privacy data |
| deepscan — Deep scan [any] | Excluded | — | whole-home regex deep scan of project/tooling dirs and arbitrary backups; not an allow-listed cache |
| discord — Discord [any] | Covered | cache.electron | caches only; cookies/history excluded |
| dnf — DNF [linux] | Covered | system.dnf | LX-12 opt-in |
| docker — Docker Desktop [any] | Covered | system.docker, system.docker.prune | CLI df report; prune behind --docker --yes after reporting df (Docker Desktop VM data stays with its CLI) |
| easytag — EasyTAG [unix] | Covered | cache.apps | opt-in cache |
| elinks — ELinks [linux] | Covered | report.privacy | report-only history/cookies; deletion excluded |
| emesene — emesene [linux] | Covered | cache.apps | opt-in cache dirs; chat logs excluded |
| epiphany — Epiphany [linux] | Covered | cache.apps | opt-in browser cache |
| evolution — Evolution [linux] | Covered | cache.apps | opt-in cache |
| exaile — Exaile [linux] | Covered | cache.apps | opt-in cache |
| filezilla — FileZilla [any] | Covered | report.privacy | report-only recent servers; deletion excluded |
| firefox — Firefox [any] | Covered | cache.browsers | (any) |
| fish — fish [unix] | Covered | report.privacy | report-only shell history; deletion excluded |
| flash — Flash Player [any] | Covered | cache.apps | opt-in caches (Linux/Windows); site cookies/data excluded |
| geary — Geary [linux] | Covered | cache.apps | opt-in cache |
| gedit — gedit [linux] | Covered | cache.apps | opt-in cache |
| gftp — gFTP [linux] | Covered | cache.apps | opt-in cache |
| gimp — GIMP [any] | Covered | cache.apps | opt-in cache |
| gl-117 — GL-117 [linux] | Covered | logs.user | opt-in debug log |
| gnome — GNOME [unix] | Covered | cache.desktop, cache.desktop_env, report.privacy | GNOME Software/cache opt-in; run/search history report-only |
| google_chrome — Google Chrome [any] | Covered | cache.browsers | (any) |
| google_earth — Google Earth [any] | Covered | cache.apps | opt-in cache/temp |
| gpodder — gPodder [any] | Covered | cache.apps | opt-in cache |
| gwenview — Gwenview [unix] | Covered | report.privacy | report-only recent folders/URLs |
| helium — Helium [any] | Covered | cache.browsers | browser caches only; cookies/history excluded |
| hexchat — HexChat [any] | Excluded | — | chat logs/scrollback privacy data |
| hippo_opensim_viewer — Hippo OpenSim Viewer [any] | Covered | cache.apps | opt-in cache/logs |
| internet_explorer — Internet Explorer [windows] | Covered | cache.inet | INetCache, WebCache, IE compat/AppContainer caches and Feeds cache; cookies/history/downloads/MRU excluded |
| java — Java [any] | Covered | cache.apps | opt-in deployment/icedtea cache |
| journald — journald [linux] | Covered | system.journal | opt-in --system (linux) |
| kde — KDE [linux] | Covered | cache.desktop_env, report.privacy | opt-in cache; recent documents report-only |
| konqueror — Konqueror [linux] | Excluded | — | history/cookies privacy data |
| libreoffice — LibreOffice [any] | Covered | cache.desktop_env, report.privacy | opt-in cache; history report-only |
| librewolf — LibreWolf [any] | Covered | cache.browsers | browser caches only; cookies/history excluded |
| liferea — Liferea [linux] | Covered | cache.apps | opt-in cache |
| links2 — Links 2 [linux] | Covered | report.privacy | report-only history; deletion excluded |
| localizations — Localizations [unix,!macos] | Excluded | — | system locale removal belongs to package manager/admin |
| mc — Midnight Commander [any] | Covered | report.privacy | report-only history; deletion excluded |
| microsoft_edge — Microsoft Edge [any] | Covered | cache.browsers | (any) |
| microsoft_office — Microsoft Office [windows,macos] | Covered | cache.apps, logs.user | Office/Outlook caches and OffDiag/macOS diagnostics logs opt-in; MRU excluded |
| miro — Miro [any] | Covered | cache.apps, logs.user | opt-in caches and logs |
| nautilus — Nautilus [linux] | Covered | cache.desktop_env, report.privacy | opt-in cache; history report-only |
| nexuiz — Nexuiz by Alientrap Games [linux] | Covered | cache.apps | opt-in download cache |
| octave — Octave [any] | Covered | report.privacy | report-only history; deletion excluded |
| openoffice — Apache OpenOffice [any] | Covered | cache.apps | opt-in registry cache |
| opera — Opera [any] | Covered | cache.browsers | browser caches only; cookies/history excluded |
| pacman — pacman [linux] | Covered | system.pacman | LX-12 opt-in |
| paint — Paint [windows] | Excluded | — | registry-only MRU history; registry deletion out of scope |
| palemoon — Pale Moon [any] | Covered | cache.browsers | browser caches only; cookies/history excluded |
| pidgin — Pidgin [any] | Covered | cache.apps | icon cache only; chat logs excluded |
| profanity — Profanity [unix] | Covered | cache.apps | opt-in download/log cache |
| python — Python [any] | Covered | cache.devtools, cache.pycache | pip/uv cache plus opt-in `__pycache__`/*.pyc scan (source `.py` kept) (any) |
| realplayer — RealPlayer [any] | Covered | logs.user, report.privacy | logs opt-in; cookies/history report-only |
| recoll — Recoll [linux] | Covered | cache.apps | opt-in search index |
| rhythmbox — Rhythmbox [linux] | Covered | cache.apps | opt-in cache; library excluded |
| safari — Safari [macos] | Covered | cache.browsers, cache.containers | caches only; cookies/history/session/form data excluded, vacuum excluded |
| safari_windows — Safari [windows] | Covered | cache.browsers | Cache.db only; cookies/history excluded, vacuum excluded |
| screenlets — Screenlets [any] | Covered | logs.user | opt-in log files |
| seamonkey — SeaMonkey [any] | Covered | cache.browsers | browser caches only; cookies/history excluded |
| secondlife_viewer — Second Life Viewer [any] | Covered | cache.apps | opt-in cache/logs |
| silverlight — Silverlight [windows] | Covered | logs.user | opt-in temp logs; isolated-storage/cookies excluded |
| skype — Skype [any] | Excluded | — | chat messages privacy data |
| slack — Slack [any] | Covered | cache.electron | caches only; cookies/history excluded |
| smartftp — SmartFTP [windows] | Covered | cache.apps | opt-in cache/log; MRU registry excluded |
| snap — snap [linux] | Covered | system.snap | LX-13 opt-in |
| sqlite3 — sqlite3 [unix] | Covered | report.privacy | history report-only; sqlite vacuum excluded (mutates live DBs) |
| teamviewer — TeamViewer [windows,macos] | Covered | cache.user, cache.apps, logs.user | macOS caches + HTTPStorages; Windows logs opt-in; cookies/site data/MRU excluded |
| thumbnails — Thumbnails [unix] | Covered | cache.user | (unix) |
| thunderbird — Thunderbird [any] | Covered | cache.desktop | coverage opt-in (any) |
| tortoisesvn — TortoiseSVN [windows] | Excluded | — | registry-only history; registry deletion out of scope |
| transmission — Transmission [linux] | Excluded | — | active torrent state/config belongs to the user |
| tremulous — Tremulous [linux] | Covered | cache.apps | opt-in server cache file |
| vim — VIM [any] | Covered | report.privacy | report-only viminfo history; deletion excluded |
| vivaldi — Vivaldi [any] | Covered | cache.browsers | (any) |
| vlc — VLC media player [any] | Covered | cache.desktop_env, report.privacy | opt-in cache/crashdump; MRU report-only |
| vscode — Visual Studio Code and forks [any] | Covered | cache.electron, logs.user, cache.editor_obsolete | caches, crash reports, logs and .obsolete markers for VS Code/Cursor/VSCodium/Windsurf/Devin/Antigravity; local history excluded |
| vuze — Vuze/Azureus [any] | Covered | cache.apps, logs.user | opt-in cache/logs; profile backup/state excluded |
| warzone2100 — Warzone2100 [any] | Covered | logs.user | opt-in logs |
| waterfox — Waterfox [any] | Covered | cache.browsers | browser caches only; cookies/history excluded |
| winamp — Winamp [windows] | Covered | report.privacy | report-only playlist MRU |
| windows_defender — Windows Defender [windows] | Partial | report.windows | report-only |
| windows_explorer — Windows Explorer [windows] | Partial | cache.explorer, report.windows | thumbcache + report-only privacy |
| windows_media_player — Windows Media Player [windows] | Covered | cache.apps | opt-in media caches/log; registry MRU excluded |
| wine — WINE [linux] | Covered | cache.wine | opt-in installer/temp caches |
| winetricks — winetricks [linux] | Covered | cache.wine | opt-in caches/temp |
| winrar — WinRAR [windows] | Excluded | — | Program Files install dir and registry history; not user cache |
| winzip — WinZip [windows] | Excluded | — | registry-only MRU history; registry deletion out of scope |
| wordpad — WordPad [windows] | Excluded | — | registry-only MRU history; registry deletion out of scope |
| x11 — X11 [linux] | Covered | cache.desktop_env | opt-in session logs/cache |
| xine — Xine [linux] | Covered | cache.apps | opt-in catalog cache file |
| yahoo_messenger — Yahoo! Messenger [windows] | Excluded | — | Program Files install dir and chat logs; not user cache |
| yum — yum [linux] | Covered | system.yum | LX-12 opt-in |
| zen — Zen [any] | Covered | cache.browsers | (any) |
| zoom — Zoom [any] | Covered | cache.desktop_env, cache.apps | opt-in cache/logs; recordings excluded |
| zsh — Zsh [unix] | Covered | report.privacy | report-only shell history/sessions; deletion excluded |

## BCUninstaller / Revo leftover rules

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Inventory: HKCU/HKLM Uninstall + WOW6432Node | Covered | windows inventory | WIN-08; registry hives including WOW6432Node, read-only |
| Inventory: Store apps | Covered | windows inventory | WIN-08; Get-AppxPackage read-only |
| Inventory: Steam games | Covered | windows inventory | WIN-08; libraryfolders.vdf + appmanifest parser |
| Run vendor uninstaller unattended | Covered | windows uninstall --yes | WIN-08; MSI/Inno/NSIS/Store/Steam unattended args, explicit --yes only |
| Orphaned entry detection | Covered | windows inventory | WIN-09; flags entries whose install location is gone |
| Leftover matching by install location + publisher | Covered | windows leftovers | WIN-09; app/publisher/install-dir slugs |
| Leftover backup / undo | Covered | windows leftovers, windows undo | WIN-09; backup under state dir with manifest, undo restores |
| InstallLocationScanner | Covered | windows leftovers | WIN-09; `--install-location` honored |
| UninstallerLocationScanner | Covered | windows inventory | WIN-09; uninstaller_path parsed from UninstallString |
| UninstallerKeySearcher | Covered | windows inventory | WIN-09; registry uninstall key ids surfaced |
| ProgramFilesOrphans | Partial | windows leftovers | WIN-09; reported through funnel but protected paths are refused (no admin) |
| InstallerFoldersScanner | Partial | report.windows | installer cache is report-only, admin-gated |
| CommonDriveJunkScanner | Covered | windows leftovers --drive-junk | `windows leftovers <app> --drive-junk` scans user-writable AppData/LocalLow/VirtualStore roots two levels deep for app-named folders through the fail-closed validator; Program Files/ProgramData stay machine-writable and out of scope |
| SpecificUninstallerKindScanner | Covered | windows inventory | WIN-08; msi/inno/nsis/steam classification drives unattended command building |
| PrefetchScanner | Partial | report.windows | report-only |
| WerScanner | Covered | cache.windows, report.windows | user WER caches |
| ShortcutJunk | Covered | windows shortcuts, windows leftovers | .lnk targets parsed; dead shortcuts and target-matched leftovers backed up with undo |
| StartupJunk | Covered | windows shortcuts, windows privacy | dead Startup-folder shortcuts target-resolved and backed up; Run keys report-only (registry deletion excluded) |
| RegistryKeyJunk deletion | Excluded | — | registry deletion is out of scope; report-only |
| RegistryValueJunk deletion | Excluded | — | registry deletion is out of scope; report-only |
| UserAssistScanner deletion | Excluded | — | privacy data; report-only at most |
| SoftwareRegKeyScanner | Excluded | — | registry junk; report-only |
| ComScanner | Excluded | — | registry junk; report-only |
| FirewallRuleScanner | Excluded | — | registry deletion out of scope; firewall key is listed report-only under `windows privacy` |
| EventLogScanner | Partial | report.windows | event log files measured report-only, admin-gated |
| AppCompatFlagScanner | Partial | windows privacy | AppCompatFlags registry layers report-only |
| AudioPolicyConfigScanner | Excluded | — | registry deletion out of scope; MMDevices key is listed report-only under `windows privacy` |
| DebugTracingScanner | Excluded | — | registry deletion out of scope; tracing keys are listed report-only under `windows privacy` |
| HeapLeakDetectionScanner | Excluded | — | registry deletion out of scope; key is listed report-only under `windows privacy` |
| TracingScanner | Excluded | — | registry deletion out of scope; tracing keys are listed report-only under `windows privacy` |
| RegisteredApplicationsFinder | Partial | windows privacy | RegisteredApplications key listed report-only |

## cleanmgr / Storage Sense

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Temporary files (%TEMP%, Windows Temp) | Covered | tmp.user, cache.windows | user temp; C:\Windows\Temp report-only |
| Recycle Bin | Covered | recycle_bin | Clear-RecycleBin |
| Downloads folder (opt-in) | Covered | downloads | opt-in category |
| Windows Update Cleanup / SoftwareDistribution | Partial | report.windows | report-only |
| Delivery Optimization cache | Partial | report.windows | report-only |
| Thumbnail + DirectX shader cache | Covered | cache.explorer, gpu_shaders | M3; DirectX shader cache is under opt-in `--gpu-shaders` |
| Windows Error Reporting archives | Covered | cache.windows, report.windows | M3 |
| Windows.old / previous installation | Partial | report.windows | report-only |
| Prefetch | Partial | report.windows | report-only |
| Storage Sense cleanup recommendations | Partial | report.windows | report-only categories |

## CCleaner / winapp2.ini (4,068 sections)

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Browser cache & profile cleanup (7 browser groups) | Covered | cache.browsers | cache only; private browser data excluded |
| Per-app cache/leftover rules (thousands of sections) | Covered | cache.apps, cache.games, cache.electron, rule.* | native categories plus complete opt-in winapp2.ini ingestion via `--rules-path` (WIN-10): `[Section]` blocks, `FileKeyN` multi-pattern/flags, `ExcludeKeyN` -> validated `protect_subpaths`, env macros, path wildcards, `Section`/`LangSecRef`/`Detect`/`Default`/`Warning`; registry keys and unknown flags are reported as unsupported rather than guessed |
| Windows system/temp/log rules | Partial | tmp.user, cache.windows, logs.user, report.windows | admin items report-only |
| Registry key deletion (RegKey*) | Excluded | — | registry deletion out of scope |
| Private browser data (cookies, sessions, autofill, passwords) | Excluded | — | user data; never default-deleted |
| MRU / shellbags / history cleanup | Excluded | — | privacy data; report-only at most |

## Czkawka / Krokiet

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Duplicates | Covered | find dup | `-d`, `-m`, `-A`, `-s size/partial/hash`, `--same-basename`, `--max-size`, `--json`, `-f`; size + partial + BLAKE3 staging, hardlinks skipped by default |
| EmptyFolders | Covered | find empty-folders | `--json`, `-f` |
| BiggestFiles | Covered | find big | `-m/--minimal-file-size`, `-n/--number-of-files`, `--json` |
| DiskUsage | Covered | analyze, find disk-usage | recursive directory sizes with `--depth`, `--json` |
| EmptyFiles | Covered | find empty-files | `--json`, `-f` |
| Temporary | Covered | find temp | temp/backup/swap extensions and name patterns, `--json` |
| SimilarImages | Covered | find similar-images | 64-bit difference hash from decoded grayscale pixels (PNG via std-only inflate, 24/32-bit BMP, PPM/PGM) with Hamming clustering; sampled-content fingerprint kept as a labelled fallback for undecodable formats |
| SimilarVideos | Covered | find similar-videos | sampled-content fingerprint clustering across video extensions (read-only) |
| SameMusic | Covered | find same-music | ID3v2 title/artist grouping with filename-stem fallback |
| InvalidSymlinks | Covered | find symlinks, find broken | dangling/cyclic symlinks detected via path resolution |
| BrokenFiles | Covered | find broken | dangling symlinks plus content-header validation for dmg/pkg/mpkg/iso/xip, exe/msi, deb/rpm, zip/gz/xz/7z, pdf, png/jpeg/gif (truncated or mislabelled files) |
| BadExtensions | Covered | find bad-extensions | magic-byte signature detection vs extension for known formats |
| BadNames | Covered | find bad-names | control chars, filesystem-unsafe chars, whitespace, reserved Windows names |
| VideoOptimizer | Covered | find video-optimizer | MP4 `mvhd` bitrate + size threshold report-only re-encode candidates |
| ExifRemover | Covered | find exif-remover | report-only EXIF/eXIf metadata detection; never mutates files |
| Scan-result cache for fast rescans | Covered | find --use-cache, --cache-file | JSON directory cache keyed by mtime; `--refresh-cache` rebuilds; `--no-cache` disables |
| Files by extension (`ext`) | Covered | find ext | grouped extension totals; `-x`/`-P` extension filters |
| Similar file names | Covered | find similar | digit/separator-insensitive stem groups (not image similarity) |
| Recent files | Covered | find recent | `--days N` window, sorted by modification time |

## Stacer

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Package caches (APT/DNF/Pacman) | Covered | system.apt/dnf/pacman | LX-12 opt-in |
| Crash reports (/var/crash) | Covered | report.coredumps | LX-11 report-only |
| Application logs (/var/log) | Partial | logs.user, logs.user_all, report.logs | opt-in `logs.user` allow-list plus opt-in `logs.user_all` (`--all-logs`) for `~/.local/state`, `~/.local/share/*/logs`, `~/.local/share/*/*/logs`, `~/.config/*/logs`; `/var/log` stays report-only (admin) |
| Application cache (~/.cache) | Covered | cache.user, cache.devtools, cache.user_all | opt-in `cache.user_all` (`--all-cache`) covers the whole validated `~/.cache` root; curated categories unchanged |
| Trash | Covered | trash | M1 |
| Dashboard / startup apps / services / processes | Covered | status | read-only `startup_apps`, `services` and `/proc` process sections in JSON and text |

## gdu / dust / dua-cli

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Interactive tree + tree navigation | Covered | analyze --interactive | line-driven tree browser with apparent/disk sizes |
| Treemap | Covered | analyze --treemap | proportional text treemap bars |
| Parallel scan / apparent vs disk size | Covered | analyze | apparent, allocated disk blocks and hardlink-deduped totals; bounded parallel breadth-first walk (`--threads N`, pool default) with deterministic ordering and a serial fallback; throttled stderr progress (`--progress`/`--quiet`), streamed text sections, and SIGINT/SIGTERM partial report with non-zero exit |
| Mark-for-delete then execute (dua) | Covered | analyze --interactive | `m N` marks, `u N` unmarks, `d` moves marked entries through the validator to Trash |
| Cross-filesystem guard | Covered | safety model | same-device check |
| JSON output | Covered | analyze --json | M1 |
| Largest files list | Covered | analyze --largest | top-N files sorted by bytes desc then path asc (deterministic tie-break), `--largest 0` for all, text and `--json` |
| bar-chart/size formatting (dust) | Covered | analyze | binary human sizes (B/KiB/MiB/GiB/TiB/PiB) and proportional `[###...] NN.N%` bars in the text output and largest-file list; JSON unchanged |
| Archive browsing | Covered | analyze --archives | read-only zip/tar/tar.gz/tgz uncompressed sizes and largest members; corrupt/truncated reports and scan caps |

## Package managers (Scoop/Winget/Choco/Homebrew/apt/dnf/pacman/snap/flatpak/nix/docker)

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| APT `apt-get autoclean` | Covered | system.apt | LX-12 opt-in exact command; never -y |
| DNF `dnf clean all` | Covered | system.dnf | LX-12 opt-in exact command |
| Pacman `paccache -r` | Covered | system.pacman | LX-12 opt-in exact command; never --noconfirm |
| Flatpak `uninstall --unused` | Covered | system.flatpak | LX-13 opt-in exact command |
| Snap old revisions | Covered | system.snap | LX-13 reports revisions + opt-in remove --revision |
| Nix garbage collection | Covered | system.nix | LX-13 opt-in exact command |
| Docker prune | Covered | system.docker, system.docker.prune | report by default; prune with --docker --yes after reporting df |
| Homebrew `cleanup --prune=all` + autoremove | Covered | cache.devtools, system.brew.cleanup, system.brew | cache path + opt-in exact commands (never -y) |
| Scoop cache + cleanup | Covered | cache.scoop | scoop cache path |
| Winget temp | Covered | cache.winget | %TEMP%\WinGet |
| Chocolatey cache | Covered | cache.choco | cache path |

## Pearcleaner / AppCleaner

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| App bundle + leftover locations (Application Support, Caches, Containers, etc.) | Covered | uninstall | MAC-06: bundle id from Info.plist, Pearcleaner-style location map with group-container matching |
| Package receipt lookup (/private/var/db/receipts) | Excluded | — | system admin path under /private/var; not required for user-scope removal |
| Spotlight supplemental search | Excluded | — | bundle identifiers from Info.plist drive the leftover map; no Spotlight query needed |
| Reverse-path (orphan) lookup | Covered | uninstall --orphans | scans leftover location map, matches owned entries against installed apps, Trash by default with --yes |
| Undo history / restore | Covered | undo, uninstall (Trash) | schema-versioned `undo.jsonl` journal records every Trash move (source path, Trash copy, timestamp); `dialysis undo` lists and restores, refusing when the destination exists or the Trash copy is gone |
| Sensitive path skip list | Covered | uninstall, safety | keychains, cookies, messages, mail, Safari, accounts, address book, .ssh and .gnupg are never candidates |

## Win11Debloat / WinUtil reference lists

Bundled read-only references for `uninstall --references` (DD-15): MIT-licensed
normalized TSV lists under `corpora/win11debloat/` and `corpora/winutil/` with
license files and provenance headers, embedded into the binary by
`scripts/sync-reference-lists.py`. Matching reports installed apps only and
never deletes.

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| Win11Debloat app list (164 App entries) | Covered | uninstall --references | DD-15: `corpora/win11debloat/apps.tsv` (MIT, Apps.json v2.0) matched against Store/WinGet/registry inventory; preview-only |
| Win11Debloat presets (2 selection groups) | Excluded | — | UI selection presets; the individual app ids are covered by the bundled list and nothing is removed automatically |
| WinUtil application list (242 winget/choco entries) | Covered | uninstall --references | DD-15: `corpora/winutil/apps.tsv` (MIT, applications.json) matched by winget/name/installed app |
| WinUtil Microsoft Store list (34 package ids) | Covered | uninstall --references | DD-15: `corpora/winutil/appx.tsv` (MIT, appx.json) matched by package id/name |
| Automatic debloat removal from reference lists | Excluded | — | explicit non-goal: reference lists only power the read-only `uninstall --references` preview; no automatic deletion |

## CLI compatibility — mole (mo / mole)

Verified by `scripts/dropin-e2e.sh` on Linux and under Wine (`--wine`): `install.sh`
into a temp prefix, alias dispatch, every command below, honest refusals and exit
codes.

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| clean | Covered | clean | dry-run/-n, whitelist applied, MO_DEBUG; `--external PATH` is an honest refusal (DD-06) |
| uninstall | Covered | uninstall | --list, dry-run, trash/--permanent, --with-data leftovers; system app removal refused; --references previews installed matches from the bundled MIT Win11Debloat/WinUtil lists (DD-15) |
| optimize | Covered | optimize | bounded user-level cache refreshes (Linux/Windows/macOS) + report-only privileged checks; --whitelist |
| analyze / analyse | Covered | analyze | read-only breakdown |
| status | Covered | status | read-only snapshot |
| purge | Covered | purge | --paths, age/nested-repo/deploy-key guards, --include-empty; ~/.config/mole/purge_paths read on Linux, macOS and Windows (DD-02) |
| installer | Covered | installer | .dmg/.pkg/.exe/.msi/.deb/.rpm with header validation |
| slim | Partial | slim | report-only universal-binary check; binary stripping is an explicit non-goal |
| history | Covered | history | --json, --limit 1..200 |
| completion | Covered | completion | bash, zsh, fish for mo/mole and dialysis |
| touchid | Excluded | — | platform auth helper, out of scope |
| update | Excluded | — | packaging/installer concern, not a cleaner command |
| remove | Excluded | — | packaging uninstall of Dialysis itself |
| `~/.config/mole/whitelist_optimize` reader | Covered | optimize / optimize --whitelist | read-only reader using the whitelist format; merged into optimize's protected entries and listed by `mo optimize --whitelist` (DD-02) |
| `clean --whitelist` / `optimize --whitelist` editors | Excluded | — | Dialysis never writes mole config files; the flags are read-only viewers and the files are edited directly |
| internal `MO_*` env vars (`MO_USE_FIND`, `MO_ANALYZE_PATH`, `MO_PURGE_*`) | Excluded | — | mole implementation details; `MO_DEBUG` and `MO_NO_OPLOG` are honoured (DD-03) |
| `~/.config/mole/clean-list.t`, `install_channel` | Excluded | — | mole packaging/state files, never read or written |

## CLI compatibility — BleachBit (bleachbit)

Verified by `scripts/dropin-e2e.sh` on Linux and under Wine (`--wine`).

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| `--list-cleaners` / `-l` | Covered | bleachbit front-end | BleachBit-style names plus native category ids, `--json` |
| `--preview` / `-p` | Covered | clean --dry-run | prints the plan, deletes nothing |
| `--clean` / `-c` | Covered | clean | removes named cleaners without prompting, like BleachBit's CLI |
| `--preset` | Covered | clean | Dialysis tier-A defaults |
| `--all-but-warning` | Covered | clean | every non-command category minus `--except` |
| `--except NAME` / `--exclude NAME` | Covered | clean | repeatable exclusion |
| `--sysinfo` | Covered | config | OS, home, roots and allow-list; `--json` |
| `--debug-log FILE` | Covered | bleachbit front-end | writes a one-line debug summary |
| `--debug` | Covered | clean / config | debug output on stderr |
| `--no-delete-confirmation` | Covered | bleachbit front-end | accepted no-op (`--clean` never prompts) |
| `--no-uac`, `--no-first-start`, `--no-check-online-updates`, `--no-load-cleaners`, `--exit` | Covered | bleachbit front-end | accepted no-ops (Dialysis never elevates) |
| `--version` / `-v` | Covered | bleachbit front-end | `bleachbit <version> (Dialysis compatibility front-end)` |
| `--shred` / `-s`, `--overwrite` / `-o`, `--wipe-empty-space` / `-w`, `--wipe-free-space` | Excluded | — | secure erase is out of scope; exit 1 "not supported", nothing changed (DD-06) |
| `--gui` | Excluded | — | refuses and points at the `dialysis` TUI |
| `--comms-check`, `--context-menu`, `--pot` | Excluded | — | refused honestly (exit 1, nothing changed) |
| `--update-winapp2` | Excluded | — | network download/update of winapp2.ini is out of scope (offline tool); load a local corpus with `dialysis rules --rules-path FILE` (DD-10) |
| `--uac-sid-token` | Excluded | — | Windows UAC plumbing; Dialysis never elevates |

## CLI compatibility — Czkawka (czkawka_cli)

`dialysis find <tool>` is the read-only equivalent; the binary name is not aliased.
Verified by `scripts/dropin-e2e.sh` on Linux and under Wine (`--wine`).

| Upstream item | Our status | Our category / path | Milestone / note |
|---|---|---|---|
| dup | Covered | find dup | size/partial/BLAKE3 hash stages, `--same-basename`, per-directory scan cache, `-Z` prehash cache |
| empty-folders | Covered | find empty-folders | read-only list |
| big | Covered | find big | `-m/--minimal-file-size`, `-n/--number-of-files` |
| disk-usage | Covered | find disk-usage | `--depth` |
| empty-files | Covered | find empty-files | zero-byte files |
| temp | Covered | find temp | temporary/backup/swap set, `-E DEFAULT` macros |
| symlinks | Covered | find symlinks | read-only list |
| broken | Covered | find broken | dangling/cyclic links plus truncated or mislabelled format headers (installers, archives, pdf, png/jpeg/gif) |
| ext | Covered | find ext | grouped by extension, `-x` / `-P` filters |
| bad-names | Covered | find bad-names | separator/control/shortcut name hazards |
| image | Covered | find similar-images | perceptual difference hash from decoded PNG/BMP/PPM pixels with sampled-fingerprint fallback; czkawka's `image` name is accepted as a tool alias |
| music | Covered | find same-music | ID3v2 title/artist grouping; czkawka's `music` name is accepted as a tool alias |
| video | Covered | find similar-videos | sampled-content fingerprint; czkawka's `video` name is accepted as a tool alias |
| video-optimizer | Covered | find video-optimizer | report-only MP4 bitrate/size candidate list; never transcodes |
| exif-remover | Covered | find exif-remover | report-only EXIF/eXIf detection; never mutates files |
| Common flags `-d`, `-e`, `-E`, `-x`, `-P`, `-T`, `-R`, `-f` | Covered | find | `DEFAULT` and `$TRASH` macros match both separators on Windows |
| Per-tool flags `-m`, `-n`, `-A`, `-s`, `--days`, `--depth` | Covered | find | `-s size/partial/hash`, `--partial-bytes`, `--max-file-size` |
| `-D` / `--delete-files` action strings | Excluded | — | `find` is read-only; exit 1 with a clear refusal (AN-07) |
| `-Z` prehash cache | Covered | find dup | JSON partial-hash cache keyed by path+size+mtime (`-Z` / `--prehash-cache FILE`); warm runs reuse prefixes, stale/corrupt entries are rehashed/rebuilt, output byte-identical to a cold run |
| `-J` smallest/biggest sort mode | Covered | find big | `-J`/`--smallest` orders matches smallest-first instead of biggest-first; `-n` limit still applies |
| Binary name `czkawka_cli` | Excluded | — | invoke `dialysis find <tool>`; no alias is shipped |

## Cross-corpus non-goals and safety notes

- **Private browser data** (cookies, sessions, autofill, saved passwords, shellbags, MRU, history) is never default-deleted; report-only at most. winapp2/CCleaner/BleachBit delete these; we do not copy that behavior.
- **Registry cleaning** is out of scope. Registry junk is never deleted; `uninstall` reports leftover paths with backup/undo, and registry diagnostics stay report-only.
- **Model stores** (`~/.ollama`, `~/.cache/huggingface`, `~/.cache/lm-studio`) are not caches and are excluded.
- **Admin/root categories** (system package caches, `/var/log`, Windows Update, Windows.old, driver installers) are opt-in or report-only; never run a blanket `sudo rm` or `-y`/`--noconfirm`.
- **Licensing**: mole/BleachBit/Stacer are GPL (behavior only); winapp2.ini is CC-BY-SA-4.0 (opt-in runtime corpus with attribution, never embedded in MIT source); Pearcleaner is source-available with Commons Clause (ideas only); BCUninstaller Apache-2.0 and Czkawka MIT are reusable references; Win11Debloat and WinUtil are MIT reference lists bundled with their licenses and attribution under `corpora/` (read-only `uninstall --references` preview only).

