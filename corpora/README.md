# Rule corpora

Dialysis can load declarative cleaning corpora at runtime through
`--rules-path`. Every rule target is validated by the same fail-closed funnel
as the built-in catalog before anything is listed or removed.

| Corpus | Format | License | Bundled? |
|---|---|---|---|
| [mikalv/mcdu](https://github.com/mikalv/mcdu) | TOML `[[rules]]` | MIT (`corpora/mcdu/LICENSE`) | Yes: `mcdu/defaults.toml` (101 rules) |
| [fzihak/FreeMyDisk](https://github.com/fzihak/FreeMyDisk) | TOML `[rule]` / `[targets]` / `[disposal]` | GPL-3.0 | No — load a file you supply |
| [MoscaDotTo/Winapp2](https://github.com/MoscaDotTo/Winapp2) (and bleachbit/winapp2.ini) | INI `[Section]` + `FileKeyN=` | CC-BY-SA-4.0 | No — load a file you supply |
| [bleachbit/bleachbit](https://github.com/bleachbit/bleachbit) `cleaners/*.xml` | CleanerML XML | GPL-3.0-or-later (code and data) | No — load files you supply |
| [Raphire/Win11Debloat](https://github.com/Raphire/Win11Debloat) `Config/Apps.json` | TSV (`AppId`, removal function, recommendation, default) | MIT (`corpora/win11debloat/LICENSE`) | Yes: `win11debloat/apps.tsv` (164 entries; presets not bundled) |
| [ChrisTitusTech/winutil](https://github.com/ChrisTitusTech/winutil) `config/applications.json`, `config/appx.json` | TSV (key, name, winget/choco or package id) | MIT (`corpora/winutil/LICENSE`) | Yes: `winutil/apps.tsv` (242 entries), `winutil/appx.tsv` (34 entries) |

Only MIT-licensed rule data is embedded; GPL-3.0 and CC-BY-SA-4.0 corpora are
supported by the parsers but must be supplied by the user at runtime. The
PolyForm Noncommercial 1.0.0 license of Dialysis is not GPL-compatible, which
is why those data files are not shipped in the repository. No download is
performed automatically; fetch an upstream corpus yourself and pass the local
file(s) to `--rules-path`. The MIT-licensed Win11Debloat and WinUtil reference
app/package lists are embedded into the binary for the read-only
`uninstall --references` preview (`scripts/sync-reference-lists.py` regenerates
them from pinned upstream commits); nothing from those lists is ever deleted
automatically.

## Attribution

- **Winapp2.ini** — © the MoscaDotTo/Winapp2 contributors, licensed
  [CC-BY-SA-4.0](https://github.com/MoscaDotTo/Winapp2/blob/master/License.md).
  Dialysis only parses a user-supplied copy; the rule data is not
  redistributed here.
- **BleachBit CleanerML** — © Andrew Ziem and the BleachBit contributors,
  licensed GPL-3.0-or-later. Dialysis implements the CleanerML schema
  (cleaner/option/action/path/search/var) from documentation; no cleaner XML
  is copied into this repository.
- **FreeMyDisk** — © the FreeMyDisk contributors, GPL-3.0. The parser mirrors
  the public TOML rule shape; no rule data is bundled.
- **mcdu** — © the mcdu contributors, MIT; bundled with its license in
  `corpora/mcdu/LICENSE`.
- **Win11Debloat** — © 2020 Raphire, MIT; bundled as a normalized read-only app
  reference list with its license in `corpora/win11debloat/LICENSE` and provenance
  headers in `corpora/win11debloat/apps.tsv`.
- **WinUtil** — © 2022 CT Tech Group LLC, MIT; bundled as normalized read-only
  application and Store package reference lists with its license in
  `corpora/winutil/LICENSE` and provenance headers in the TSV files.

## Usage

```sh
dialysis rules --rules-path corpora/mcdu/defaults.toml --json
dialysis rules --rules-path ~/corpora/Winapp2.ini --json
dialysis rules --rules-path ~/corpora/bleachbit/cleaners/firefox.xml --json
dialysis clean --rules-path /path/to/Winapp2.ini --dry-run
dialysis uninstall --references --json        # read-only preview against bundled Win11Debloat/WinUtil lists
mo uninstall --references                      # same preview through the mole front-end
```

## Format handling

### Winapp2.ini

- Every `[Section]` block becomes a rule (id = slug of the section header, with
  a trailing ` *` convention stripped). Special metadata sections `[winapp2]`
  and `[winapp2.ini]` are ignored, as are `;`/`#` comment lines.
- `Section=` sets the rule category (CCleaner grouping); `LangSecRef=` is
  recorded as the category when no `Section=` is present. `Detect=`,
  `DetectN=`, `DetectFile=` and `DetectFileN=` values are retained on the rule
  as detection metadata.
- `FileKeyN=path|pattern[;pattern...][|RECURSE|REMOVESELF|DIR]` entries become
  file targets. Patterns are split on `;`, `*`/`*.*` means all files, and
  `RECURSE`/`REMOVESELF`/`DIR` select files-only recursive matching (the
  directory itself is never removed). Path segments may contain wildcards and
  `%LOCALAPPDATA%`-style macros.
- `ExcludeKeyN=FILE|path|pattern` and `ExcludeKeyN=PATH|path|pattern` entries
  become `protect_subpaths` (macro-expanded and validated by the same funnel
  before scanning); `ExcludeKeyN=REG|...` is registry-only and reported as
  unsupported.
- `Default=True` selects the section by default; `Warning=` maps the rule to
  risk `ask` so it is skipped unless explicitly opted in.
- `RegKeyN`, `SpecialDetect`, `ExcludeKeyN=REG`, unknown flags and unknown keys
  are counted in `skipped_keys` and listed per rule in `unsupported` (never
  guessed or interpreted for deletion).
- Path macros are expanded case-insensitively (`%LocalAppData%`,
  `%APPDATA%`, `%TEMP%`, `$LOCALAPPDATA`, `$APPDATA`, `${app_data}`, …).
  Targets and exclusions whose macro is unknown or whose root is outside the
  user-scope allow-list are dropped/refused and counted; a rule is refused
  when no safe target remains.
- Winapp2 rules are Windows-only and are refused on other hosts.
- Private-data targets (cookies, history, saved logins, sessions, bookmarks,
  autofill, shell/MRU data) are dropped before the funnel.

### CleanerML XML

- `cleaner` elements become rules; `option` groups are aggregated.
- `var` / `value` definitions are resolved for the current host
  (`$$profile$$`, etc.) with nested substitution and depth limit.
- Only `command="delete"` actions are honored. `search="file"` becomes an
  exact target; `glob` becomes a glob target; `walk.all`, `walk.files`, `deep`
  and `walk.top` become bounded recursive children (`walk.files` deletes
  files only). Unsupported commands (`sqlite.vacuum`, `winreg`, `cookie`,
  `json`, Chrome/Mozilla database commands, package-manager commands) and
  actions using `regex`/`wholeregex`/`nregex`/`nwholeregex`/`skip_open`/`type`
  are skipped and counted.
- Actions scoped to another OS are ignored; `$LOCALAPPDATA`, `$APPDATA`,
  `$HOME`, `~`, `%TEMP%` and related macros are expanded case-insensitively.
- Private-data targets are dropped before the funnel.

## Safety

- The rule's target must be inside the user-scope allow-list (home and
  home-contained XDG/temp directories on POSIX; the user profile on Windows)
  and must pass the deny-list (system roots, `~/.ssh`, credential files, home
  itself).
- Patterns cannot contain `..` or absolute paths, and only local
  `*`/`?` globs and `**/name` / `**/*` are expanded; recursive scans are
  depth-limited to 6.
- Only rules with `risk = "safe"` are selected for cleaning; other tiers are
  reported as skipped.
- `protect_subpaths` entries (e.g. `*/Cookies*`) are honoured, and directory
  candidates containing browser credential files are refused.
