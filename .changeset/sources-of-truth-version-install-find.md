---
"dialysis": patch
---

Version is now single-sourced from `src/main.blood` with a CI check for version and `agent-doc` drift, README claims match v0.0.3 and the pinned Blood 0.0.23, `install.sh` fails closed when `SHA256SUMS.txt` is missing unless `--no-verify` is passed, and `find` exits 4 on a partial scan.
