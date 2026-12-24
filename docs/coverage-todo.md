# Coverage TODO — gaps pulled from prior-art corpora

Derived from [`coverage-matrix.md`](coverage-matrix.md). Each item names the
corpus it comes from and the milestone that should absorb it. Milestones:
**M2** = Linux parity, **M3** = Windows catalog, **M4** = macOS catalog,
**M5** = cross-platform `find`/`purge`/`installers`/`uninstall`, **M6** =
rule engine and optimization. Checkbox items are independent unless noted
"depends on".

## P0 — Linux parity (M2)

### User, desktop and app caches

- [ ] **LX-01** Expand `cache.user`: add all allow-listed `~/.cache` roots
      actually read by mole Linux and BleachBit, not just thumbnails and
      fontconfig. Add `~/.cache/webkitgtk/{WebKitCache,MediaCache}` with owner
      match `WebKitNetworkProcess,WebKitWebProcess` (mole linux).
- [ ] **LX-02** Browser profile leaves beyond `Cache`/`Code Cache`/`GPUCache`:
      `ShaderCache`, `GrShaderCache`, `GraphiteDawnCache`, `GPUPersistentCache`,
      `component_crx_cache`, `OptGuideOnDeviceModel`,
      `OptGuideOnDeviceClassifierModel`, `optimization_guide_model_store`,
      `Crashpad/completed`, `Crash Reports/completed`, plus per-profile
      `DawnCache`, `DawnGraphiteCache`, `DawnWebGPUCache`, `GrShaderCache`,
      `GraphiteDawnCache`. Add Vivaldi, Zen, Chrome/Edge beta/dev/nightly and
      Brave beta/nightly channels. Process-guard each family. (mole linux —
      its list is the current best-tested reference)
- [ ] **LX-03** Expand `cache.devtools`: bun (`~/.bun/install/cache`), deno
      (`~/.cache/deno/{deps,remote,gen,npm,registries}` — never other deno
      dirs), node-gyp, Electron downloads, ESLint, Prettier, Vite, Expo,
      webpack, Turbo (`~/.turbo/cache`), Parcel, TypeScript, Prisma engines,
      sccache, Poetry cache/artifacts, pyenv cache, rbenv cache, pre-commit,
      Ruff, mypy, rustup downloads, Zig, Composer, Bundler, RubyGems `.gem`
      files, CPAN build, Hex, opam download cache, Gradle notifications,
      Terraform plugin cache, kubectl discovery/http cache, Docker Buildx
      cache, gcloud logs, Azure CLI logs, GitLab Runner, GitHub Actions
      (`~/.github/cache`), CircleCI, SonarQube, OpenCode, Oh My Zsh cache
      (except `completions`), Android build cache, mise, Bazel repository cache
      (`_bazel_$USER/cache/repos`), JetBrains IDE logs
      (`~/.cache/JetBrains/*/log`, `Google/AndroidStudio*/log`). (mole linux)
- [ ] **LX-04** Version selectors: keep the current symlink target and newest
      other version for Claude Code (`~/.local/share/claude/versions`) and
      Cursor Agent (`~/.local/share/cursor-agent/versions`). (mole linux)
- [ ] **LX-05** Editor cleanup: `CachedData`, `CachedExtensionVSIXs`, `logs`,
      and obsolete extensions listed in each editor's `.obsolete` file
      (VS Code, Insiders, VSCodium, Cursor). (mole linux)
- [ ] **LX-06** Desktop apps: Thunderbird `~/.cache/thunderbird/*/cache2`,
      Telegram `tdata/user_data*/{cache,media_cache}`, GNOME Software cache.
      (mole linux)
- [ ] **LX-07** Electron app expansion: Signal, Typora, Heroic, VSCodium,
      Code-OSS, VS Code Insiders with versioned `electron*` process guard.
      Keep Spotify excluded (offline-music cache). (mole linux)
- [ ] **LX-08** Flatpak per-app caches (`~/.var/app/*/cache`) and Snap user
      caches (`~/snap/*/{common,rev}/.cache`) with `flatpak:<id>` / `snap:<name>`
      running checks. (mole linux, BleachBit)
- [ ] **LX-09** Package build caches: yay and paru (`~/.cache/yay`,
      `~/.cache/paru`) guarded by package-manager processes. (mole linux)
- [ ] **LX-10** Game caches: Lutris installer downloads, Wine `.msi` files
      only, Steam/Lutris shader caches behind `--gpu-shaders`. (mole linux)
- [ ] **LX-11** Core dumps / crash reports: report `~/.cache/systemd-coredump`,
      `/var/lib/systemd/coredump`, `/var/crash`; `/var/log` report-only.
      (Stacer, mole linux)

### Linux system and package managers (opt-in, shell out)

- [ ] **LX-12** Implement spec'd `system.apt` (`apt-get autoclean`),
      `system.dnf` (`dnf clean all`), `system.pacman` (`paccache -r`), keeping
      the exact-command preview and never passing `-y`/`--noconfirm`.
- [ ] **LX-13** `system.flatpak` (`flatpak uninstall --unused`), `system.snap`
      (old revision report + opt-in `snap remove --revision`), `system.docker`
      (`docker system df` report; prune behind `--docker`), `system.nix`
      (`nix-collect-garbage --delete-older-than 30d`).
- [ ] **LX-14** User logs category `logs.user`: allow-listed known app logs
      only; leave unknown files alone. (BleachBit, mole linux)
- [ ] **LX-15** BleachBit parity add-ons worth an explicit decision: locale
      archives (`localizations`), shell caches/history (privacy — report only),
      desktop environment caches (`~/.cache/gnome*`, KDE, Nautilus, X11),
      Wine/winetricks caches, LibreOffice/VLC/Zoom/Slack app cleaners.
- [ ] **LX-16** Negative tests: assert `~/.ollama`, `~/.cache/huggingface`,
      `~/.cache/lm-studio`, `~/.ssh`, `~/.gnupg`, keychains and browser
      credentials never become candidates. (mole linux, Dialysis safety model)

## P1 — Windows catalog (M3)

### Native and system categories

- [ ] **WIN-01** Implement the cleanmgr/Storage Sense native set:
      `%TEMP%`, `%LOCALAPPDATA%\Temp` (own files, skip locked),
      `C:\Windows\Temp`, `%LOCALAPPDATA%\Microsoft\Windows\INetCache`,
      `...\Explorer\thumbcache_*.db` + icon cache, Recycle Bin (size query
      before empty), Windows Update `SoftwareDistribution\Download`, Delivery
      Optimization cache, WER `ReportArchive`, `C:\Windows\Prefetch` report-only,
      `C:\Windows.old` report-only, DirectX shader cache, Downloads opt-in,
      upgrade logs / temp setup files / Feedback Hub / Security Intelligence
      as report-only.
- [ ] **WIN-02** Mole Windows user categories: error reports, Squirrel
      installer staging, Electron updater caches (`%LOCALAPPDATA%\<app>-updater`),
      user logs.
- [ ] **WIN-03** Mole Windows system categories: Windows logs, installer cache,
      NVIDIA driver installers (`C:\NVIDIA\DisplayDriver\*` only when every
      entry is >7d old and no process runs from it).
- [ ] **WIN-04** App-specific caches: Office, OneDrive, Google Drive, Adobe,
      Autodesk, Feishu; gaming platform caches; game media behind `--game-media`
      with age guard. (mole Windows)
- [ ] **WIN-05** Browser and Electron caches mirroring the Linux catalog
      (Chrome/Edge/Brave/Opera/Vivaldi/Firefox/Thunderbird).
- [ ] **WIN-06** Dev tool caches: npm, pnpm, yarn, bun, deno, pip, uv, dotnet /
      NuGet, Go, Rust/Cargo, Gradle, mise. (mole Windows `dev.ps1`, BleachBit)

### Package managers

- [ ] **WIN-07** Scoop: `%USERPROFILE%\scoop\cache` + `scoop cleanup *`
      (keep current version; `-k` for outdated cache). Winget: `%TEMP%\WinGet`
      and DesktopAppInstaller temp dirs (no clean command — report).
      Chocolatey cache. (Scoop source, mole)

### Uninstall, leftovers, winapp2

- [ ] **WIN-08** Inventory uninstall entries from HKCU/HKLM
      `...\CurrentVersion\Uninstall`, `WOW6432Node`, Store apps and Steam; read
      `UninstallString`, `QuietUninstallString`, `InstallLocation`;
      run the vendor uninstaller unattended; never hand-delete an install dir
      unless verified orphaned. (BCUninstaller)
- [ ] **WIN-09** Leftover scan after uninstall, with backup/undo: install
      location, Program Files orphans, uninstaller keys, shortcut junk, startup
      entries, firewall rules, COM registrations, AppCompat flags, event-log
      sources, tracing settings, UserAssist/MUI caches. Match by install
      location and publisher, not name alone. (BCUninstaller 22 finders, Revo)
- [ ] **WIN-10** Optional winapp2.ini ingestion (explicit opt-in, user-supplied
      or fetched): parser for `DetectFile`/`DetectReg`/`FileKey*`/`RegKey*`/
      `ExcludeKey*`; CC-BY-SA-4.0 attribution preserved; **never embed entries
      in the repo**; skip/deny private-data keys (cookies, sessions, autofill,
      saved passwords, history, MRU, shellbags) and all `RegKey` deletion by
      default; only safe cache/temp `FileKey` roots under the allow-list
      validator. Precedent: BleachBit `--update-winapp2`. (winapp2, BleachBit)
- [ ] **WIN-11** Report-only privacy list: MRU, recent documents, run dialog,
      search history, shellbags, jump lists. Never default-delete. (BleachBit
      `windows_explorer`, winapp2)

## P2 — macOS catalog (M4)

- [ ] **MAC-01** Mole `main` core categories: `~/Library/Caches` (protected
      bundle IDs skipped), `~/Library/Logs`, `~/Library/Application Support/*/Cache`,
      Containers / Group Containers caches, Saved Application State, Trash,
      `/private/tmp` and per-user temp dir.
- [ ] **MAC-02** Browsers and Electron apps; Safari, Chrome, Firefox, Brave,
      Edge; app caches under Application Support.
- [ ] **MAC-03** Developer caches: Homebrew cache (`brew cleanup --prune=all`),
      npm/pnpm/yarn/pip/uv/Go/Rust, Xcode DerivedData, Archives, Simulator
      caches, DeviceSupport (opt-in), AI coding CLI old versions (versions
      selector).
- [ ] **MAC-04** Installers (`.dmg`, `.pkg`, `.mpkg`, `.iso`, `.xip`) and
      project artifact `purge` under `~/Projects`, `~/dev`, `~/code`, `~/GitHub`.
- [ ] **MAC-05** APFS/TM local snapshot advisory (`tmutil listlocalsnapshots`),
      never auto-delete. (mole `snapshots.sh`)
- [ ] **MAC-06** Uninstall leftovers using the Pearcleaner location map:
      Application Support, Caches, Containers, Group Containers, HTTPStorages,
      LaunchAgents/Daemons, Preferences, PreferencePanes, PrivilegedHelperTools,
      WebKit, Frameworks, Extensions, `/private/var/db/receipts`, Spotlight
      supplemental search, reverse-path lookup, undo history. Skip sensitive
      paths (e.g. `~/.Trash`, password-manager native messaging manifests).
- [ ] **MAC-07** System maintenance: `/Library/Caches` opt-in, DNS flush,
      QuickLook cache rebuild, SQLite vacuum behind `optimize` diagnostics.
      (mole `optimize`)
- [ ] **MAC-08** `brew autoremove` opt-in; never run `slim` (Intel-slice strip)
      without a separate design.

## P3 — cross-platform analyze / find / uninstall (M5)

- [ ] **AN-01** Analyzer parity: interactive tree, treemap view, apparent vs
      disk size, cross-filesystem guard, hardlink dedupe, archive browsing,
      JSON/CSV export. (gdu, dust, dua, WinDirStat, WizTree, baobab, Filelight)
- [ ] **AN-02** Scan-result cache keyed by path + mtime/size to speed rescans.
      (Czkawka)
- [ ] **AN-03** `find` command family modelled on Czkawka's 15 tools, starting
      read-only: duplicates, empty folders, empty files, biggest/temporary
      files, invalid symlinks, broken files, bad extensions, bad names; then
      similar images/videos, same music, EXIF remover, video optimizer. Each
      result is a preview; deletion is opt-in and re-validated.
- [ ] **AN-04** Duplicate-finder evaluation: candidate role for rmlint / fclones
      / jdupes algorithms (size + hash + prefix sampling); report-only first.
- [ ] **AN-05** `purge` age guard (7 days), nested-repo and deploy-key
      protection, configurable roots; `installers` by file header
      (MZ/OLE/DMG/PKG/`.deb`/`.rpm` magic). (mole)
- [ ] **AN-06** `optimize` bounded maintenance and `status` dashboard sections
      (CPU, memory, disk, network, processes, health) behind read-only
      defaults. (mole `status`, Stacer)
- [ ] **AN-07** Recycle Bin/Trash routing for `purge`/`installers`/`uninstall`
      on Windows and macOS; `clean` stays permanent and says so.

## P4 — rule engine and infrastructure (M6)

- [ ] **INF-01** Replace the hard-coded `src/catalog.blood` with a data table
      (or declarative rule file) validated by the same single path funnel.
      Borrow CleanerML/winapp2 field semantics: detect, include, exclude,
      selector, owner/process, age guard. (BleachBit, winapp2, mole rules.sh)
- [ ] **INF-02** Rule-level selectors: `versions:<symlink>`, `obsolete`,
      `suffix:.ext`, `except:<name>`, `tool:<uv|go>` (never delete what the tool
      owns; call the tool instead). (mole linux)
- [ ] **INF-03** Process/ownership registry per OS (Linux `/proc`, macOS
      `pgrep`/lsof, Windows `tasklist`/CIM) with "process state unknown ⇒ skip".
- [ ] **INF-04** Cleaner attribution and opt-in downloads for any third-party
      rule corpus (winapp2), with license text and offline mode.

## Explicit non-goals (do not add)

- Registry cleaning beyond leftover reporting under `uninstall`.
- Deleting cookies, sessions, autofill, saved passwords, shellbags, MRU or
  history by default.
- Deleting model stores (`~/.ollama`, Hugging Face, LM Studio, equivalents).
- macOS `slim` (universal binary stripping) without a separate signed design.
- Deleting `/Volumes/*/.Trashes`, system bundles, or anything outside declared
  roots. (mole, BleachBit protected paths)
- Auto-cleaning `/var/log`, `/var/cache` or package caches without the owner
  package manager's own command and explicit opt-in.
- Copying GPL/source-available code or CC-BY-SA rule data into the MIT repo.
