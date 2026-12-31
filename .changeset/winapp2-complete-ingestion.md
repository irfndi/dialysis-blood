---
"dialysis": patch
---

Complete opt-in winapp2.ini ingestion: `[Section]` blocks map to rules (special `[winapp2]`/`[winapp2.ini]` sections and comments ignored), `Section=`/`LangSecRef` populate categories, `Detect*`/`DetectFile*` are retained as metadata, `Default=` selects sections and `Warning=` maps to risk `ask`; `FileKeyN=` supports semicolon-separated patterns, `*.*` all-files matching, `RECURSE`/`REMOVESELF`/`DIR` flags and files-only scanning; `ExcludeKeyN=` FILE/PATH entries compile into macro-expanded, funnel-validated `protect_subpaths`; `RegKeyN`, `ExcludeKeyN=REG`, unknown flags and unknown keys are reported in a per-rule `unsupported` list instead of being guessed.
