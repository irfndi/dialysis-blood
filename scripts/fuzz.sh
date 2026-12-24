#!/usr/bin/env bash
# Deterministic seeded fuzz sweep for the path validator and category resolver.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
export PATH="$HOME/.blood/bin:$PATH"
SEEDS="${DIALYSIS_FUZZ_SEEDS:-0:16}"
echo "fuzz: path validator (seeds $SEEDS, 1000 cases per seed)"
blood test -k "property fuzz" --seeds "$SEEDS"
echo "fuzz: category resolver (seeds $SEEDS, 200 cases per seed)"
blood test -k "resolver fuzz" --seeds "$SEEDS"
echo "fuzz: command policy (seeds $SEEDS)"
blood test -k "command policy fuzz" --seeds "$SEEDS"
echo "fuzz: alias name dispatch (seeds $SEEDS, 500 cases per seed)"
blood test -k "alias name fuzz" --seeds "$SEEDS"
echo "fuzz: read-only find policy (seeds $SEEDS)"
blood test -k "find policy fuzz" --seeds "$SEEDS"
echo "fuzz: PASS"
