# Gargantua macOS rule cross-check (DD-12)

Snapshot: 2026-12-24, against `inceptyon-labs/gargantua` at HEAD (51 YAML
files under `Sources/GargantuaCore/Resources/cleanup_rules`, 319 rules, 680
target paths; the upstream corpus updates over time). Gargantua is AGPL-3.0:
its rule data is **never bundled** in this repository. `dialysis audit
gargantua --rules-dir DIR` is an opt-in, read-only checker for a local clone.

```sh
dialysis audit gargantua --rules-dir /path/to/gargantua/Sources/GargantuaCore/Resources/cleanup_rules [--json]
```

The checker parses `id`, `name`, `category`, `safety`, `paths` from each rule
and classifies every path against the macOS catalog and the shared fail-closed
safety funnel as `covered`, `partial`, `excluded` (privacy/system/admin path)
or `missing`.

## Snapshot result

| Rule status | Rules | Path coverage | Paths |
|---|---:|---:|---:|
| covered | 134 | covered | 362 |
| partial | 48 | partial | 2 |
| excluded | 9 | excluded | 32 |
| missing | 128 | missing | 284 |
| **total** | **319** | | **680** |

By upstream category:

| Gargantua category | Rules | Paths | Covered | Partial | Excluded | Missing | Dialysis mapping |
|---|---:|---:|---:|---:|---:|---:|---|
| ai_models | 13 | 25 | 3 | 2 | 0 | 20 | Excluded by safety model (model stores are not caches; `~/.ollama` and Hugging Face are explicit non-goals) |
| app_cache | 54 | 139 | 106 | 0 | 0 | 33 | `cache.app_support`, `cache.electron`, `cache.containers`, `cache.browsers` |
| app_data | 15 | 54 | 12 | 0 | 3 | 39 | Mostly user data (settings, history, databases); privacy paths excluded, rebuildable leaves covered where catalogued |
| browser_cache | 39 | 88 | 78 | 0 | 0 | 10 | `cache.browsers` profile leaves (Cache, Code Cache, GPUCache, shader/dawn caches, Service Worker caches) |
| browser_data | 15 | 15 | 0 | 0 | 12 | 3 | Excluded: cookies, sessions, local storage, web history |
| dev_artifacts | 140 | 283 | 138 | 0 | 0 | 145 | `purge` project artifact set (`node_modules`, `target`, `.next`, `.venv`, `DerivedData`, ...); monorepo/glob variants remain (limit of `**` matching) |
| docker | 5 | 5 | 0 | 0 | 0 | 5 | Missing: Docker Desktop data is privileged/VM-managed; only `system.docker` report on Linux |
| homebrew | 3 | 3 | 3 | 0 | 0 | 0 | `cache.devtools` Homebrew cache |
| installers | 7 | 11 | 0 | 0 | 3 | 8 | `installers` covers Downloads/Desktop macOS installers; system installer images excluded |
| system_cache | 14 | 36 | 17 | 0 | 2 | 17 | `system.caches` (`/Library/Caches` opt-in) and `cache.user`; privileged `/Library/Logs` and `/private/var` entries excluded |
| system_logs | 8 | 14 | 2 | 0 | 11 | 1 | `cache.user` (`~/Library/Logs`) and opt-in `logs.user`; system logs excluded |
| temp_files | 5 | 6 | 2 | 0 | 1 | 3 | `tmp.user` (`/private/tmp` and DARWIN_USER_CACHE_DIR) |
| trash | 1 | 1 | 1 | 0 | 0 | 0 | `trash` (`~/.Trash`) |

## Follow-ups

- `**/bin/Debug`, `**/bin/Release`, `**/obj` and nested `**/.next/cache`
  patterns account for most of the remaining `dev_artifacts` gaps.
- `ai_models` (13 rules / 25 paths) is intentionally excluded: model stores
  are not caches.
- Browser data rows are privacy-excluded by design; no change planned.
- The audit is a checklist only and never downloads or embeds AGPL data.
