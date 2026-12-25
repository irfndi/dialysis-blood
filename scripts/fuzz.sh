#!/usr/bin/env bash
# Deterministic seeded fuzz sweep for the path validator and category resolver.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
export PATH="$HOME/.blood/bin:$PATH"
SEEDS="${DIALYSIS_FUZZ_SEEDS:-0:16}"
echo "fuzz: all property fuzz tests (seeds $SEEDS)"
blood test -k fuzz --seeds "$SEEDS"
echo "fuzz: PASS"
