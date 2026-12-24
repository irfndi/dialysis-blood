# Coverage TODO — gaps pulled from prior-art corpora

Derived from [`coverage.md`](coverage.md). Milestones: **M1+** = Linux parity
(this PR), **M3** = Windows catalog (DIAL-7 + gaps), **M4** = macOS catalog,
**M5** = cross-platform `find`/`purge`/`installers`/`uninstall`, **M6** = rule
engine. Checkbox items are independent unless marked "depends on".

## P0 — Linux parity (M1+)

### User, desktop and app caches

- [x] **LX-01** WebKitGTK shared cache
      (`~/.cache/webkitgtk/{WebKitCache,MediaCache}` with owner match
      `WebKitNetworkProcess,WebKitWebProcess`). (mole linux)
- [x] **LX-02** Browser coverage: Chromium/Chrome/Brave/Edge/Vivaldi/Firefox/Zen
      caches, profile leaves (`DawnCache`, `GrShaderCache`, `GraphiteDawnCache`,
      `DawnGraphiteCache`, `DawnWebGPUCache`) and root-level shader/component/
      crash leaves. (mole linux)
- [x] **LX-03** Developer tool caches: bun, deno (only deps/remote/gen/npm/
      registries), node-gyp, electron, eslint, prettier, vite, webpack,
      typescript, prisma, sccache, poetry, pyenv, rbenv, pre-commit, ruff,
      mypy, rustup, zig, composer, bundler, rubygems specs, cpan, hex, opam,
      gradle notifications, terraform, kubectl, docker buildx, gcloud, azure,
      gitlab-runner, github actions, circleci, sonarqube, opencode, android,
      mise, libdnf5. Remaining: Corepack, Expo, Turbo, Parcel, Oh My Zsh
      (keep `completions/`), Bazel repository cache, JetBrains IDE logs,
      Homebrew downloads — all added in the follow-up coverage pass. (mole linux)
- [x] **LX-04** Version selectors: keep current symlink target + newest other
      version for Claude Code and Cursor Agent. (mole linux)
- [x] **LX-05** Editor caches: `CachedData`, `CachedExtensionVSIXs`, `logs` for
      VS Code / Cursor. Remaining: `.obsolete` extension selector, Code - OSS /
      Insiders / VSCodium editor data. (mole linux)
- [x] **LX-06** Telegram cache (`tdata/user_data*/{cache,media_cache}`). GNOME
      Software cache is done (`cache.desktop`). (mole linux)
- [x] **LX-07** Electron app expansion: Signal, Typora, Heroic, VSCodium,
      Code - OSS, VS Code Insiders with process guards. Keep Spotify excluded
      (offline-music cache). (mole linux)
- [x] **LX-08** Flatpak per-app caches (`~/.var/app/*/cache`) as opt-in
      `cache.flatpak`. Remaining: Snap per-app caches (`~/snap/*/*/.cache`).
      (mole linux, BleachBit)
- [x] **LX-09** yay and paru build caches as opt-in `cache.package`.
      (mole linux)
- [x] **LX-10** Game caches: Wine `.msi` files only; Steam/Lutris shaders are
      covered behind `--gpu-shaders`, Lutris installer cache is covered. (mole linux)
- [x] **LX-11** Report `~/.cache/systemd-coredump`, `/var/lib/systemd/coredump`,
      `/var/crash`, `/var/log` (report-only). (Stacer, mole linux)

### Linux system and package managers (opt-in, shell out)

- [x] **LX-12** Expand command-category runner beyond hard-coded `journalctl`
      and implement `system.apt` (`apt-get autoclean`), `system.dnf`
      (`dnf clean all`), `system.pacman` (`paccache -r`); exact-command preview;
      never `-y`/`--noconfirm`.
- [x] **LX-13** `system.flatpak` (`flatpak uninstall --unused`), `system.snap`
      (report old revisions + opt-in `snap remove --revision`), `system.docker`
      (`docker system df` report; prune behind `--docker`), `system.nix`
      (`nix-collect-garbage --delete-older-than 30d`).
- [x] **LX-14** `logs.user`: allow-listed known app logs only; leave unknown
      files alone. (BleachBit, mole linux)
- [x] **LX-15** BleachBit parity add-ons worth an explicit decision: locale
      archives, shell caches/history (privacy — report only), desktop
      environment caches (`gnome`, `kde`, `x11`, `nautilus`), Wine/winetricks
      caches, LibreOffice/VLC/Zoom/Slack app cleaners, `sqlite3` vacuum action.
      Decisions: implemented opt-in desktop caches (`cache.desktop_env`:
      gnome/kde/x11/nautilus/zoom/libreoffice/vlc) and Wine/winetricks `.msi`
      cache (`cache.wine`); shell history is report-only (`report.privacy`);
      locale archives are excluded (package-manager/admin work); LibreOffice/VLC
      recent-document data is excluded (privacy); `sqlite3` vacuum is excluded
      (mutates live databases; belongs to a future optimize flow); Slack/Zoom
      caches are covered by `cache.electron`/`cache.apps`.
- [x] **LX-16** Negative tests: assert `~/.ollama`, `~/.cache/huggingface`,
      `~/.cache/lm-studio`, `~/.ssh`, `~/.gnupg`, keychains and browser
      credentials never become candidates. (mole linux, Dialysis safety model)

## P1 — Windows catalog (M3)

- [x] **WIN-01** cleanmgr/Storage Sense native set: `%TEMP%`,
      `%LOCALAPPDATA%\Temp`, `C:\Windows\Temp`, INetCache, thumbcache, Recycle
      Bin (size query first), Windows Update, Delivery Optimization, WER,
      Prefetch report-only, Windows.old report-only, DirectX shader cache,
      Downloads opt-in, upgrade logs / Feedback Hub / Security Intelligence
      report-only.
- [x] **WIN-02** Error reports, Squirrel staging, Electron updater caches,
      user logs. (mole Windows)
- [x] **WIN-03** Windows logs, installer cache, NVIDIA driver installers —
      exposed as report-only sizes under `report.windows`; deletion needs admin
      and is intentionally not implemented. (mole Windows)
- [ ] **WIN-04** App caches (Office, OneDrive, Google Drive, Adobe, Autodesk,
      Feishu), gaming platforms, game media behind `--game-media`.
      Progress: opt-in `cache.apps` and `cache.games` cover app/launcher caches;
      game media behind `--game-media` remains. (mole Windows)
- [x] **WIN-05** Browser and Electron caches mirroring Linux.
- [ ] **WIN-06** Dev caches: npm, pnpm, yarn, bun, deno, pip, uv, dotnet,
      Go, Rust, Gradle, mise. Progress: pip, npm, Yarn, uv, Go, Cargo and
      Gradle are in `cache.devtools`; pnpm/bun/deno/dotnet/mise remain.
- [x] **WIN-07** Scoop cache + `scoop cleanup *`; Winget `%TEMP%\WinGet`;
      Chocolatey cache.
- [ ] **WIN-08** Uninstall inventory (registry + Store + Steam), vendor
      uninstaller invocation. (BCUninstaller)
- [ ] **WIN-09** Leftover scan with backup/undo: install location, Program
      Files orphans, uninstaller keys, shortcuts, startup, firewall, event log,
      tracing, COM, AppCompat flags. (BCUninstaller, Revo)
- [ ] **WIN-10** Optional winapp2.ini ingestion (CC-BY-SA-4.0, opt-in,
      user-supplied; parser for detect/file/reg/exclude keys; deny private data
      and registry deletion; safe cache/temp `FileKey` only).
- [ ] **WIN-11** Report-only privacy list: MRU, recent documents, run dialog,
      search history, shellbags, jump lists.

## P2 — macOS catalog (M4)

- [ ] **MAC-01** Library caches/logs, Application Support caches, containers,
      saved state, Trash, user temp. Progress: Library Caches/Logs, browser and
      Electron app-support caches, saved state, Trash and user temp are
      covered; generic Application Support caches and containers remain.
- [x] **MAC-02** Browsers + Electron apps.
- [x] **MAC-03** Homebrew cache, npm/pnpm/yarn/pip/uv/Go/Rust, Xcode
      DerivedData/Archives/Simulator/DeviceSupport, AI CLI old versions.
- [ ] **MAC-04** Installers + project `purge`.
- [x] **MAC-05** APFS/TM snapshot advisory.
- [ ] **MAC-06** Pearcleaner leftover map under `uninstall`.
- [ ] **MAC-07** `optimize`: /Library/Caches opt-in, QuickLook, DNS, SQLite
      vacuum.
- [x] **MAC-08** `brew autoremove`; never `slim` without separate design.

## P3 — cross-platform analyze / find / uninstall (M5)

- [ ] **AN-01** Interactive tree, treemap, apparent vs disk size, hardlink
      dedupe, archive browsing, JSON/CSV export.
- [ ] **AN-02** Scan-result cache for fast rescans. (Czkawka)
- [ ] **AN-03** `find` command family modelled on Czkawka's 15 tools; read-only
      preview first.
- [ ] **AN-04** Duplicate finder algorithms (rmlint/fclones/jdupes).
- [ ] **AN-05** `purge` age/nested-repo/deploy-key guards; `installers` header
      validation. (mole)
- [ ] **AN-06** `optimize` bounded maintenance; `status` dashboard sections.
- [ ] **AN-07** Recycle Bin/Trash routing for `purge`/`installers`/`uninstall`.

## P4 — rule engine and infrastructure (M6)

- [ ] **INF-01** Data-driven catalog/rule format validated by the single path
      funnel (CleanerML/winapp2 field semantics: detect, include, exclude,
      selector, owner, age guard).
- [ ] **INF-02** Rule selectors: `versions:<symlink>`, `obsolete`,
      `suffix:.ext`, `except:<name>`, `tool:<uv|go>`.
- [ ] **INF-03** Process/ownership registry per OS; unknown process state ⇒
      skip.
- [ ] **INF-04** Attribution + opt-in downloads for third-party rule corpora.

## Explicit non-goals (do not add)

- Registry cleaning beyond leftover reporting under `uninstall`.
- Deleting cookies, sessions, autofill, saved passwords, shellbags, MRU or
  history by default.
- Deleting model stores (`~/.ollama`, Hugging Face, LM Studio, equivalents).
- macOS `slim` (universal binary stripping).
- Deleting `/Volumes/*/.Trashes`, system bundles, or anything outside declared
  roots.
- Auto-cleaning `/var/log`, `/var/cache` or package caches without the owner
  package manager's command and explicit opt-in.
- Copying GPL/source-available code or CC-BY-SA rule data into the MIT repo.
