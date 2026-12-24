#!/usr/bin/env bash
# Model-check the cleaner safety state machine with everystate.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
RUN="npx --yes everystate@0.4.13"
echo "tla: checking specs/cleaner.tla"
$RUN -config specs/cleaner.cfg specs/cleaner.tla
if $RUN -config specs/cleaner_broken.cfg specs/cleaner_broken.tla >/tmp/everystate-broken.out 2>&1; then
  echo "tla: FAIL: broken variant unexpectedly passed" >&2
  exit 1
fi
if ! grep -q "invariant" /tmp/everystate-broken.out && ! grep -qi "violated" /tmp/everystate-broken.out; then
  echo "tla: FAIL: broken variant failed for an unexpected reason" >&2
  cat /tmp/everystate-broken.out >&2
  exit 1
fi
echo "tla: broken variant correctly rejected (expected counterexample)"
echo "tla: PASS"
