---
"dialysis": minor
---

Implement the remaining mole-compatible commands on the shared fail-closed funnel: `uninstall` (installed-app inventory, user-scoped app removal, validated leftover cleanup, trash routing), `optimize` (bounded user cache refresh plus report-only checks), `purge` (project build artifacts with age, nested-repo and deploy-key guards and `purge_paths` config), `installer` (header-validated `.dmg/.pkg/.exe/.msi/.deb/.rpm` cleanup), report-only `slim`, and `completion bash|zsh|fish` for both `mo`/`mole` and `dialysis`; every removal path validates roots/candidates, measures before deleting, logs to history and supports dry-run. Also adds unit/e2e coverage and refreshes the coverage matrix/TODO.
