# Rule corpora

Dialysis can load declarative cleaning corpora at runtime through
`--rules-path`. Every rule is validated by the same fail-closed funnel as the
built-in catalog before anything is listed or removed.

| Corpus | Format | License | Bundled? |
|---|---|---|---|
| [mikalv/mcdu](https://github.com/mikalv/mcdu) | TOML `[[rules]]` | MIT (`corpora/mcdu/LICENSE`) | Yes: `mcdu/defaults.toml` (101 rules) |
| [fzihak/FreeMyDisk](https://github.com/fzihak/FreeMyDisk) | TOML `[rule]` / `[targets]` / `[disposal]` | GPL-3.0 | No — load a file you supply |
| [MoscaDotTo/Winapp2](https://github.com/MoscaDotTo/Winapp2) (and bleachbit/winapp2.ini) | INI `[Section]` + `FileKeyN=` | CC-BY-SA-4.0 | No — load a file you supply |

Only MIT-licensed rule data is embedded; GPL-3.0 and CC-BY-SA-4.0 corpora are
supported by the parsers but must be supplied by the user at runtime. The
PolyForm Noncommercial 1.0.0 license of Dialysis is not GPL-compatible, which
is why those data files are not shipped in the repository.

## Usage

```sh
dialysis rules --rules-path corpora/mcdu/defaults.toml --json
dialysis clean --rules-path /path/to/winapp2.ini --dry-run
```

## Safety

- The rule's target must be inside the user-scope allow-list (home, XDG
  directories, temp) and must pass the deny-list (system roots, `~/.ssh`,
  credential files, home itself).
- Patterns cannot contain `..` or absolute paths, and only local
  `*`/`?` globs and `**/name` / `**/*` are expanded; recursive scans are
  depth-limited to 6.
- Only rules with `risk = "safe"` are selected for cleaning; other tiers are
  reported as skipped.
- `protect_subpaths` entries (e.g. `*/Cookies*`) are honoured, and directory
  candidates containing browser credential files are refused.
- Registry keys (`RegKeyN`, `ExcludeKeyN`) in winapp2 sections are counted
  and never interpreted.
- `REMOVESELF` in winapp2 is ignored: a declared rule root is never deleted
  itself, only its matched children.
