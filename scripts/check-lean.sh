#!/usr/bin/env bash
# Build and check the Lean 4 model of the path validator.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
if ! command -v lean >/dev/null 2>&1; then
  export PATH="$HOME/.elan/bin:$PATH"
fi
if ! command -v lean >/dev/null 2>&1; then
  echo "lean: installing Lean 4 via elan" >&2
  curl -fsSL https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh -o /tmp/elan-init.sh
  sh /tmp/elan-init.sh -y --default-toolchain leanprover/lean4:v4.20.0
  export PATH="$HOME/.elan/bin:$PATH"
fi
lean --version
lean formal/Cleaner.lean
echo "lean: PASS"
