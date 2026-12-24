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

Only MIT-licensed rule data is embedded; GPL-3.0 and CC-BY-SA-4.0 corpora are
supported by the parsers but must be supplied by the user at runtime. The
PolyForm Noncommercial 1.0.0 license of Dialysis is not GPL-compatible, which
is why those data files are not shipped in the repository. No download is
performed automatically; fetch an upstream corpus yourself and pass the local
file(s) to `--rules-path`.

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

## Usage

```sh
dialysis rules --rules-path corpora/mcdu/defaults.toml --json
dialysis rules --rules-path ~/corpora/Winapp2.ini --json
dialysis rules --rules-path ~/corpora/bleachbit/cleaners/firefox.xml --json
dialysis clean --rules-path /path/to/Winapp2.ini --dry-run
```

## Format handling

### Winapp2.ini

- Sections are parsed into rules (id = `Section=` value or section header).
- `FileKeyN=path|pattern|flags` entries become file targets; `RECURSE` selects
  recursive matching. `REMOVESELF` is ignored because a declared rule root is
  never deleted itself.
- `RegKeyN`, `ExcludeKeyN`, `Warning`, `SpecialDetect` are counted in
  `skipped_keys` and never interpreted. `Detect*`, `DetectFile*`, `LangSecRef`
  and `Default` are ignored metadata/detection hints.
- Path macros are expanded case-insensitively (`%LocalAppData%`,
  `%APPDATA%`, `%TEMP%`, `$LOCALAPPDATA`, `$APPDATA`, `${app_data}`, …).
  Targets whose macro is unknown or whose root is outside the user-scope
  allow-list are dropped and counted in `skipped_targets`; the rule is
  refused when no safe target remains.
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
