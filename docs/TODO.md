# Coverage TODO — gaps pulled from prior-art corpora

Derived from [`coverage.md`](coverage.md). Milestones: **M1+** = Linux parity,
**M3** = Windows catalog (DIAL-7 + gaps), **M4** = macOS catalog,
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
      mise, libdnf5. Also covered: Corepack, Expo, Turbo, Parcel, Oh My Zsh
      (keep `completions/`), Bazel repository cache, JetBrains IDE logs,
      Homebrew downloads. (mole linux)
- [x] **LX-04** Version selectors: keep current symlink target + newest other
      version for Claude Code and Cursor Agent. (mole linux)
- [x] **LX-19** Developer-cache partial closure: opt-in `cache.pycache`
      removes only `__pycache__/*.pyc` under validated top-level home roots
      (depth 8, VCS/virtualenv trees skipped; source `.py` files kept); Go
      build and module caches via opt-in exact commands `cache.go.build`
      (`go clean -cache`) and `cache.go.mod` (`go clean -modcache`);
      `versions:` retention keeps the newest N via `DIALYSIS_KEEP_VERSIONS`
      with deterministic mtime/name ordering.
- [x] **LX-05** Editor caches: `CachedData`, `CachedExtensionVSIXs`, `logs` for
      VS Code / Cursor; also `.obsolete` extension selector (`cache.editor_obsolete`),
      Code - OSS / Insiders / VSCodium editor data. (mole linux)
- [x] **LX-06** Telegram cache (`tdata/user_data*/{cache,media_cache}`). GNOME
      Software cache is done (`cache.desktop`). (mole linux)
- [x] **LX-07** Electron app expansion: Signal, Typora, Heroic, VSCodium,
      Code - OSS, VS Code Insiders with process guards. Keep Spotify excluded
      (offline-music cache). (mole linux)
- [x] **LX-08** Flatpak per-app caches (`~/.var/app/*/cache`) as opt-in
      `cache.flatpak`; Snap per-app caches (`~/snap/*/*/.cache`) as opt-in
      `cache.snap`. (mole linux, BleachBit)
- [x] **LX-09** yay and paru build caches as opt-in `cache.package`.
      (mole linux)
- [x] **LX-10** Game caches: Wine `.msi` files only; Steam/Lutris shaders are
      covered behind `--gpu-shaders`, Lutris installer cache is covered. (mole linux)
- [x] **LX-20** Cross-platform GPU shader caches behind `--gpu-shaders`:
      Linux Mesa (`~/.cache/mesa_shader_cache*`), RADV
      (`~/.cache/radv_builtin_shaders*`), NVIDIA (`~/.nv/GLCache`,
      `~/.cache/nvidia/GLCache`), Steam/Lutris and Chromium/Electron GPU leaves
      (`GPUCache`, `GrShaderCache`, `GraphiteDawnCache`, `DawnGraphiteCache`,
      `DawnWebGPUCache`, `ShaderCache`); Windows D3DSCache, NVIDIA DXCache,
      AMD/Intel caches and Chromium/Electron leaves; macOS Metal compiler caches
      and Chromium/Electron leaves under Application Support and browser
      profiles. (mole macOS/Linux/Windows, BleachBit)
- [x] **LX-11** Report `~/.cache/systemd-coredump`, `/var/lib/systemd/coredump`,
      `/var/crash`, `/var/log` (report-only). (Stacer, mole linux)
- [x] **LX-21** Whole user cache and log roots behind opt-in gates:
      `cache.user_all` (`--all-cache`) covers every validated entry under
      `~/.cache` through the fail-closed funnel, keeping the curated
      categories unchanged and reserving report-only roots
      (`~/.cache/systemd-coredump`); `logs.user_all` (`--all-logs`) covers
      `~/.local/state`, `~/.local/share/*/logs`, `~/.local/share/*/*/logs`
      and `~/.config/*/logs`. Symlinks are never followed, refused paths are
      reported, and `/var/log` stays report-only. (Stacer)

### Linux system and package managers (opt-in, shell out)

- [x] **LX-12** Expand command-category runner beyond hard-coded `journalctl`
      and implement `system.apt` (`apt-get autoclean`), `system.dnf`
      (`dnf clean all`), `system.pacman` (`paccache -r`); exact-command preview;
      never `-y`/`--noconfirm`.
- [x] **LX-13** `system.flatpak` (`flatpak uninstall --unused`), `system.snap`
      (report old revisions + opt-in `snap remove --revision`), `system.docker`
      (`docker system df` report; `system.docker.prune` behind `--docker --yes`,
      previewing `docker system df` then `docker system prune` and reporting the
      df output before pruning), `system.nix`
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
      (mutates live databases; `optimize` only runs SQLite VACUUM on an
      explicit validated `--vacuum PATH`); Slack/Zoom
      caches are covered by `cache.electron`/`cache.apps`.
- [x] **LX-16** Negative tests: assert `~/.ollama`, `~/.cache/huggingface`,
      `~/.cache/lm-studio`, `~/.ssh`, `~/.gnupg`, keychains and browser
      credentials never become candidates. (mole linux, Dialysis safety model)
- [x] **LX-17** Dogfooding coverage additions (issue #15): alternate/XDG bun
      install caches (`~/.cache/.bun/install/cache`, `~/.cache/bun`),
      `~/.npm/_npx`, ffmpeg-sys/fframes crate caches, `~/.cache/gotmp`,
      `~/.cache/golangci-lint`, `~/.cache/blood`, `~/.cache/gh`,
      `~/.cache/omarchy` in `cache.devtools` (tier A, hardlink-safe delete);
      opt-in `cache.headless_chrome` for headless Chrome/Chrome for Testing
      caches with process guard.
- [x] **LX-18** BleachBit remaining cleaners (wave 3): a data-driven
      cleaner-to-category/path table feeds both the catalog and the BleachBit
      alias front-end, with glob and single-file roots handled by the same
      fail-closed funnel. Implemented opt-in caches/logs for Adobe Reader, aMSN,
      ChatGPT/Codex, emesene, Flash Player, GL-117, Miro, Screenlets, SmartFTP,
      TeamViewer, Tremulous, Vuze, Warzone 2100, Windows Media Player and Xine;
      report-only privacy roots for Gwenview, RealPlayer and Winamp; Safari
      `Metadata Cache` and Windows `Cache.db`. Excluded deepscan (whole-home
      regex scan) and the registry/Program-Files-only cleaners (Paint,
      TortoiseSVN, WinRAR, WinZip, WordPad, Yahoo! Messenger). BleachBit rows
      now 86 Covered / 0 Missing (100% actionable).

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
      and is intentionally not implemented. Coverage rows are Partial to match
      the report-only contract. (mole Windows)
- [x] **WIN-04** App caches (Office, OneDrive, Google Drive, Adobe, Autodesk,
      Feishu), gaming platforms, game media behind `--game-media`.
      Implemented: expanded opt-in `cache.apps` and `cache.games`, plus
      `cache.game_media` (90-day age guard, media extensions only) gated by
      `--game-media`. (mole Windows)
- [x] **WIN-05** Browser and Electron caches mirroring Linux.
- [x] **WIN-06** Dev caches: npm, pnpm, yarn, bun, deno, pip, uv, dotnet,
      Go, Rust, Gradle, mise. Implemented in Windows `cache.devtools`:
      pnpm, bun, deno, NuGet/.NET, mise, Corepack, npm `_npx`, Yarn berry and
      Go/Cargo registry caches added.
- [x] **WIN-07** Scoop cache + `scoop cleanup *`; Winget `%TEMP%\WinGet`;
      Chocolatey cache.
- [x] **WIN-08** Uninstall inventory (registry + Store + Steam), vendor
      uninstaller invocation. Implemented as `dialysis windows inventory` and
      `dialysis windows uninstall` (MSI/Inno/NSIS/Store/Steam unattended args,
      explicit `--yes` only). (BCUninstaller)
- [x] **WIN-09** Leftover scan with backup/undo: install location, Program
      Files orphans, uninstaller keys, shortcuts, startup, firewall, event log,
      tracing, COM, AppCompat flags. Implemented `windows leftovers` with
      match-by-slug and `.lnk`-target matching backup to the state dir,
      `windows shortcuts` for dead Desktop/Start Menu/Startup shortcuts, and
      `windows undo`; registry/system diagnostics are report-only and protected
      paths are refused by the funnel. `windows leftovers <app> --drive-junk`
      adds the CommonDriveJunkScanner pass: user-writable AppData/LocalLow and
      VirtualStore roots scanned two levels deep for app-named folders,
      skipping system/blacklisted names and validating every candidate.
      Firewall/audio/debug/heap/tracing scanners remain report-only gaps
      tracked in coverage. (BCUninstaller, Revo)
- [x] **WIN-10** Optional winapp2.ini ingestion (CC-BY-SA-4.0, opt-in,
      user-supplied; parser for detect/file/reg/exclude keys; deny private data
      and registry deletion; safe cache/temp `FileKey` only). Implemented with
      `[Section]` blocks (special `[winapp2]`/`[winapp2.ini]` ignored),
      `Section=`/`LangSecRef` categories, `Detect`/`DetectFile` metadata,
      `Default=`/`Warning=` (`Warning` maps to risk `ask`), multi-pattern
      `FileKeyN=` with `RECURSE`/`REMOVESELF`/`DIR` and semicolon patterns,
      `ExcludeKeyN=` FILE/PATH compiled into validated `protect_subpaths`, and
      case-insensitive env macros/path wildcards. Registry keys, `ExcludeKeyN=REG`
      and unknown flags are reported as unsupported (never guessed); privacy
      targets are dropped. 2,738/4,068 upstream sections honored on the
      Windows-host funnel.
- [x] **WIN-11** Report-only privacy list: MRU, recent documents, run dialog,
      search history, shellbags, jump lists. Implemented report-only
      `report.privacy` paths and `dialysis windows privacy` registry trace
      inventory; nothing is deleted.

## P2 — macOS catalog (M4)

- [x] **MAC-01** Library caches/logs, Application Support caches, containers,
      saved state, Trash, user temp. Covered: Library Caches/Logs, generic
      Application Support cache leaves (`cache.app_support`), sandbox
      container caches (`cache.containers`), saved state, Trash and user temp;
      protected bundle IDs are skipped and running apps guarded. Overlapping
      roots are deduplicated by the most specific owning category, so
      `cache.user` neither double-counts nor deletes a running browser's cache
      (issue #18).
- [x] **MAC-02** Browsers + Electron apps.
- [x] **MAC-03** Homebrew cache, npm/pnpm/yarn/pip/uv/bun/Go/Rust,
      `~/.cache` per-app allow-list matching the Linux catalog, Xcode
      DerivedData/Archives/Simulator/DeviceSupport, AI CLI old versions and
      opt-in old rustup toolchains; the TUI starts with the same tier-1
      defaults as the CLI and leaves tier-2 opt-in rows unchecked (issues
      #19, #20).
- [x] **MAC-04** Installers + project `purge`: `installers` validates
      `.dmg/.pkg/.mpkg/.iso/.xip` headers and routes to Trash; `purge` applies
      age, nested-repo, empty and deploy-key guards and reads
      `~/.config/mole/purge_paths`.
- [x] **MAC-05** APFS/TM snapshot advisory.
- [x] **MAC-06** Pearcleaner leftover map under `uninstall`: `--list`,
      `--with-data`, bundle-id resolution from Info.plist, Application
      Support/Caches/Containers/Group Containers/Preferences/Logs/Saved
      State/WebKit/HTTPStorages/LaunchAgents map, sensitive skip list,
      running-app guard and system-app refusal; reverse-path `--orphans`
      finds leftover-map entries no installed app owns (Trash by default).
- [x] **MAC-07** `optimize`: `/Library/Caches` opt-in `system.caches`
      category, QuickLook thumbnail + icon-services cache refresh and
      `.DS_Store` network/USB prevention, DNS flush report-only, SQLite VACUUM
      only for an explicit validated `--vacuum PATH`; privileged mole tasks
      (network stack refresh, Spotlight rebuild, permissions repair, periodic
      maintenance, disk verify) and privacy databases stay report-only.
- [x] **MAC-08** `brew cleanup --prune=all` (`system.brew.cleanup`) and
      `brew autoremove` (`system.brew`), opt-in with `--system`, exact command
      preview, never `-y`; never `slim` without separate design.

## P3 — cross-platform analyze / find / uninstall (M5)

- [x] **AN-01** Interactive tree, treemap, apparent vs disk size, hardlink
      dedupe, archive browsing, JSON/CSV export, parallel walk, top-N files
      and dust-style bars. Covered: `analyze
      --interactive/--tree/--treemap/--csv/--json` with apparent vs allocated
      disk bytes and hardlink-deduplicated totals; headline totals cover the
      whole tree and truncated lists are labelled `top N of M`; `--no-color` is
      accepted. The single-pass walk runs breadth-first on a bounded thread
      pool (`--threads N`, default auto, `1` serial) with deterministic output
      ordering (hardlink ties resolve the same way serial and parallel) and a
      serial/parallel equality e2e check plus `scripts/bench-analyze.sh`.
      Long walks show throttled stderr progress (entries visited, dirs, bytes,
      elapsed; TTY-only unless `--progress`, `--quiet` suppresses), the default
      text report streams scan summary, top entries and largest files as soon
      as each is known, and SIGINT/SIGTERM prints the partial report as
      `interrupted` with a non-zero exit instead of producing no output.
      `--largest N` returns a real top-N file list sorted by bytes desc then
      path asc (`0` = all), and text output adds binary sizes and proportional
      `[###...] NN.N%` bars while JSON stays byte-stable. Archive browsing is
      covered read-only via `--archives` for zip/tar/tar.gz/tgz
      (uncompressed totals, largest members, corrupt/truncated notes, 32 MiB
      read / 5000-member / 64 MiB inflate caps; text, JSON and CSV).
- [x] **AN-02** Scan-result cache for fast rescans: `find --use-cache` /
      `--cache-file FILE` stores per-directory JSON entries keyed by mtime;
      `--refresh-cache` rebuilds and `--no-cache` disables. (Czkawka)
- [x] **AN-03** `find` command family modelled on Czkawka's tools; read-only
      preview first. Covered: `dup`, `empty-folders`, `big`, `disk-usage`,
      `empty-files`, `temp`, `symlinks`, `broken`, `ext`, `bad-names`,
      `similar`, `recent`, `similar-images`, `similar-videos`, `same-music`,
      `bad-extensions`, `video-optimizer`, `exif-remover` with Czkawka flags
      (`-d/-e/-E/-x/-P/-T/-R/-f`) and JSON output; delete flags refused.
      `find dup -Z FILE` / `--prehash-cache FILE` reuses partial hashes across
      runs via a path+size+mtime keyed JSON cache that rebuilds stale or
      corrupt entries.
- [x] **AN-04** Duplicate finder algorithms beyond size+BLAKE3 (rmlint/fclones/jdupes)
      and format-header checks for `find broken`. Covered: `find dup -s
      size|partial|hash`, `--partial-bytes`, `--same-basename`, `--max-size`;
      media similarity tools (`similar-images`, `similar-videos`, `same-music`,
      `bad-extensions`, `video-optimizer`, `exif-remover`) using ID3 tags and
      magic-byte signatures; `find similar-images` now computes a 64-bit
      difference hash from decoded grayscale pixels for PNG (std-only inflate),
      uncompressed 24/32-bit BMP and PPM/PGM with Hamming clustering, and keeps
      the sampled-content fingerprint as a labelled fallback for formats it
      cannot decode; `find broken` validates content headers for
      dmg/pkg/mpkg/iso/xip, exe/msi, deb/rpm, zip/gz/xz/7z, pdf and
      png/jpeg/gif (reusing the installer header validators) and reports
      truncated or mislabelled files. Excluded: JPEG/WebP/HEIF pixel decoding
      (sampled fallback), audio/video decoding, and rmlint/fclones/jdupes
      external algorithms (staged size/partial/BLAKE3 matching only).
- [x] **AN-05** `purge` age/nested-repo/deploy-key guards (plus `--include-empty`,
      `--paths`, `--min-age-days`); `installer` header validation for
      `.dmg/.pkg/.exe/.msi/.deb/.rpm`. (mole)
- [x] **AN-06** `optimize` bounded maintenance is done (`mo optimize`: allow-listed
      cache refresh — fontconfig, desktop database, MIME database and hicolor
      icon cache on Linux, Explorer icon cache on Windows — plus report-only
      privileged checks, no privileged changes); `status` now includes
      read-only startup apps, services and `/proc` process sections.
- [x] **AN-07** Recycle Bin/Trash routing for `purge`/`installer`/`uninstall`
      (trash by default, `--permanent` opt-in; collision-safe trash names).
      `analyze --interactive` also supports dua-style mark/unmark/delete through
      the validator (`m N`, `u N`, `d`).
      Trash-routed removals are recorded in a schema-versioned undo journal
      (`undo.jsonl` under the state dir: source path, Trash copy, timestamp);
      `dialysis undo [--id ID] [--dry-run] [--json]` lists and restores from
      the Trash back to the original path, refusing when the destination exists
      or the entry is already restored, and rolling the move back when the
      journal cannot be written.

## P4 — rule engine and infrastructure (M6)

- [x] **INF-01** Data-driven catalog/rule format validated by the single path
      funnel (CleanerML/winapp2 field semantics: detect, include, exclude,
      selector, owner, age guard). Implemented for mcdu/FreeMyDisk/winapp2/
      CleanerML; detect/exclude metadata is skipped, include targets are
      funnel-validated, locking processes and age guards are honored.
- [x] **INF-02** Rule selectors: `versions:<symlink>`, `obsolete`,
      `suffix:.ext`, `except:<name>`, `tool:<uv|go>`. Implemented as a shared
      selector engine (`src/selectors.blood`) used by mcdu/FreeMyDisk TOML
      rules and the built-in catalog: `cache.ai_versions`/`rustup_toolchains`
      route through `versions:<symlink>` (symlink or `settings.toml`
      default_toolchain), `cache.editor_obsolete` through `obsolete` and
      `cache.wine` installer roots through `suffix:.msi`. Malformed selector
      forms are refused by `validate_rule`, `tool:` absence skips the rule,
      and all candidates still pass the single fail-closed funnel. Unit tests
      in `tests/selectors_tests.blood`; e2e in `scripts/e2e.sh`.
- [x] **INF-03** Process/ownership registry per OS; unknown process state ⇒
      skip. Implemented `src/process_registry.blood` (`/proc` comm+exe on
      Linux, `ps -axo comm=` on macOS, `tasklist /FO CSV /NH` on Windows)
      with one snapshot shared by rule locking-process guards and the
      per-category running-app guards; unreadable process state marks the
      snapshot unknown and yields a skip (never delete). Unit tests in
      `tests/process_registry_tests.blood` and a locking-process e2e check.
- [x] **INF-04** Attribution + opt-in downloads for third-party rule corpora.
      Attribution and license notes live in `corpora/README.md`; corpora are
      user-supplied through `--rules-path` (no automatic download or bundled
      CC-BY-SA/GPL data).

## P5 — drop-in compatibility (DD-01..DD-19)

Phase 1 (shipped): binary aliases, mole CLI/whitelist parity, BleachBit flag
parity, an ingestible rule-corpus loader (mcdu TOML, FreeMyDisk TOML,
winapp2.ini) fenced by the existing fail-closed funnel, and the MIT mcdu corpus
under `corpora/mcdu/`.

- [x] **DD-01 (P0)** Binary aliases: `install.sh`, Homebrew, AUR and Scoop now
      ship `mo`, `mole` and `bleachbit` pointing at the same binary; dispatch on
      `argv[0]` (`DIALYSIS_FRONTEND` test hook).
- [x] **DD-02 (P0)** The read-only reader for `~/.config/mole/whitelist` and
      `~/.config/mole/whitelist_optimize` and the `mo clean --whitelist` /
      `mo optimize --whitelist` viewers are done (`--mole-whitelist` on native
      `clean` too), and `mo purge --paths` reads `~/.config/mole/purge_paths` on
      Linux, macOS and Windows. Interactive whitelist editors are excluded:
      Dialysis never writes mole config files; the files are edited directly.
- [x] **DD-03 (P0)** `MO_DEBUG` and `MO_NO_OPLOG` honoured; `history --limit N`
      with mole's 1..200 validation.
- [x] **DD-04 (P1)** BleachBit flag parity: `--preset`, `--all-but-warning`,
      `--except`/`--exclude NAME`, `--list-cleaners`, `--sysinfo`,
      `--debug-log FILE`, cleaner-name alias table for the covered categories.
- [x] **DD-05 (P1)** Czkawka-compatible read-only `find` family (`dup`,
      `empty-folders`, `big`, `disk-usage`, `empty-files`, `temp`, `symlinks`,
      `broken`, `ext`, `bad-names`, `similar`, `recent`) in `src/find.blood`;
      flags `-d/-e/-E/-x/-P/-T/-R/-f/-m/-n/-A/--days/--depth`, JSON output,
      `-D/--delete-files` refused (exit 1), exit codes 0/1/2. Extends AN-03.
- [x] **DD-06 (P1)** Honest refusals: unimplemented mole/BleachBit commands and
      secure-erase flags exit 1 with a one-line reason and change nothing.
- [x] **DD-07 (P1)** Exit-code contract documented in README and tested:
      0 ok, 1 usage/validation/refusal in alias mode, native 2/3/4, 124 timeout,
      130/143 signals.
- [x] **DD-08 (P1)** `completion bash|zsh|fish` for `dialysis` and the `mo`/`mole`
      aliases.
- [x] **DD-09 (P2)** Rule engine schema: `id`, `name`, `category`, `risk`,
      `default_selected`, `platform`, `min_age_hours`, `locking_processes`,
      targets (`path` + glob `pattern` + matcher), `protect_subpaths`,
      `skipped_keys`; every rule runs through the existing fail-closed funnel.
- [x] **DD-10 (P2)** winapp2.ini loader is implemented (user-supplied path,
      Windows-only): `FileKeyN` file targets, `ExcludeKeyN` FILE/PATH exclusions
      as validated `protect_subpaths`, `RegKey`/unknown keys/`ExcludeKey=REG`
      reported as unsupported, with attribution in `corpora/README.md`.
      `--update-winapp2` remains an honest refusal; load a local corpus with
      `--rules-path`.
- [x] **DD-11 (P2)** CleanerML loader for BleachBit XMLs (allow-list of
      `delete`/`path`/`search` actions; reject command/shred/truncate/sqlite3).
      Vars, glob/walk/file searches, OS filters and privacy filtering are
      implemented; 75/109 upstream cleaners are honored on Linux.
- [x] **DD-12 (P2)** macOS catalog cross-check against Gargantua: opt-in
      `dialysis audit gargantua --rules-dir DIR` parses user-supplied AGPL YAML
      and classifies paths as covered/partial/excluded/missing; snapshot in
      [`gargantua-crosscheck.md`](gargantua-crosscheck.md).
- [x] **DD-13 (P2)** FreeMyDisk TOML loader supports `[rule]`/`[targets]`/
      `[disposal]` with `locking_processes` and `protect_subpaths`; GPL data is
      not bundled.
- [x] **DD-14 (P2)** Bundled the MIT-licensed mcdu default rules
      (`corpora/mcdu/`, 101 rules) and its loader; 78 pass the funnel, the rest
      are refused (root is `$HOME`) and reported with reasons.
- [x] **DD-20 (P1)** Scheduled cleanup (`dialysis schedule`, `mo schedule`):
      portable `~/.config/dialysis/schedule.toml`, friendly/cron `when`,
      OS-native scheduler entries (systemd user timers, launchd, Task
      Scheduler) plus `emit --cron`, dry-run-first rules, per-run `max_bytes`
      and `min_age_days` guards, TUI Automation screen, and agent plan/apply
      with `--json` schemas plus `dialysis agent-doc` / `docs/agent-usage.md`.
- [x] **DD-15 (P3)** Bundled the MIT Win11Debloat (`corpora/win11debloat/`,
      164 App entries) and WinUtil (`corpora/winutil/`, 242 app entries + 34
      Store packages) reference lists with LICENSE files, provenance headers
      and attribution in `corpora/README.md`; embedded via
      `src/reference_data.blood` (`scripts/sync-reference-lists.py`). Added the
      read-only `uninstall --references [--json]` preview for `mo`/`mole`,
      `dialysis uninstall` and macOS (Windows inventory, macOS bundles, Linux
      desktop entries) that reports installed matches and never deletes.
      Win11Debloat presets are excluded (UI selection groups).
- [x] **DD-16 (P2)** Czkawka media finders: `similar-images`, `similar-videos`,
      `same-music`, `bad-extensions`, `video-optimizer`, `exif-remover`; the
      Czkawka subcommand names `image`, `music` and `video` are accepted as
      aliases. Verified by `scripts/dropin-e2e.sh`.
- [x] **DD-17 (P3)** Czkawka `find big` sort/limit mode matched: `-J` /
      `--smallest` orders matches smallest-first; `-n` limit applies.
- [x] **DD-18 (P3)** `scripts/package-windows-zip.sh` builds
      `dialysis-windows-x64.zip` with `dialysis.exe` plus `mo.exe`, `mole.exe`
      and `bleachbit.exe` copies, so `argv[0]` dispatch works from an unzipped
      folder. Used by `.github/workflows/release.yml` (with a zip-content
      guard) and verified by `scripts/dropin-e2e.sh --wine`. The Homebrew, AUR
      and Scoop manifests install the same `mo`, `mole` and `bleachbit` aliases
      by default as binary copies/shims, never symlinks (asserted in
      `scripts/check-packaging-aliases.sh`, `packaging.yml` and the e2e).
- [x] **DD-19 (P3)** `~/.config/mole/whitelist_optimize` is read and merged
      into optimize; `mo optimize --whitelist` lists it. Interactive editors are
      excluded (see DD-02).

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
