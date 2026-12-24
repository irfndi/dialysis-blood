---
"dialysis": minor
---

Complete opt-in rule corpus ingestion: add a CleanerML XML loader for BleachBit cleaner files (vars, `delete`/path/search/glob/walk actions, OS filtering, privacy filtering, unsupported command/regex rejection) and harden the winapp2.ini loader (case-insensitive `%LocalAppData%`/`$LOCALAPPDATA`/`$APPDATA`/`%TEMP%`/`~/` macro expansion, `SpecialDetect`/`LangSecRef` handling, private-target filtering, per-target funnel drop counts). Add adversarial symlink/mixed-target/env-root tests, restrict env-derived scope roots to paths under home, document attribution and measured corpus coverage in `corpora/README.md`, `docs/coverage.md` and `docs/TODO.md`.
