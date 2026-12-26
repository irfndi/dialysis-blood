#!/usr/bin/env bash
# Called by changesets/action to apply pending changesets and sync version
# literals. changesets/action splits a plain command string into argv, so the
# two steps must live behind a single script name.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
npx changeset version
node scripts/sync-version.mjs
