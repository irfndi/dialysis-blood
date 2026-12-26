#!/usr/bin/env bash
# Resolve generated-file conflicts (docs/coverage.md, package.lock) while a
# merge or rebase is in progress.
#
# "ours"/"theirs" (and git's --ours/--theirs) are swapped inside a rebase, so
# this script reads the staged index blobs instead:
#   :2: - the first-parent side ("ours" in a merge, the upstream branch that a
#         rebase is replaying onto)
#   :3: - the incoming side ("theirs" in a merge, the commit being replayed)
#
# docs/coverage.md unions matrix rows from both staged versions via
# `measure-coverage.py --merge` (stage 2 wins on duplicate rows) and
# regenerates the summary table + headline.
# package.lock takes one staged side and is normalized with `blood pkg update`.
#
# Only paths that git reports as unmerged are touched. Exit 0 when every
# conflict is resolved; exit 2 when other unmerged paths remain (listed).

set -euo pipefail

export PATH="$HOME/.blood/bin:$PATH"

ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

has_stage() {
  local stage="$1" path="$2"
  git cat-file -e ":$stage:$path" 2>/dev/null
}

unmerged=()
while IFS= read -r path; do
  [ -n "$path" ] && unmerged+=("$path")
done < <(git ls-files -u | cut -f2 | sort -u)

if [ "${#unmerged[@]}" -eq 0 ]; then
  echo "resolve-merge: no unmerged paths"
  exit 0
fi

resolve_coverage() {
  local path="docs/coverage.md"
  local current="$TMP/coverage-current.md"
  local other="$TMP/coverage-other.md"
  if has_stage 2 "$path"; then
    git show ":2:$path" > "$current"
    if has_stage 3 "$path"; then
      git show ":3:$path" > "$other"
      cp "$current" "$path"
      python3 scripts/measure-coverage.py --doc "$path" --merge "$other" >/dev/null
    else
      cp "$current" "$path"
      python3 scripts/measure-coverage.py --doc "$path" --update >/dev/null
    fi
  elif has_stage 3 "$path"; then
    git show ":3:$path" > "$path"
    python3 scripts/measure-coverage.py --doc "$path" --update >/dev/null
  else
    echo "resolve-merge: no staged side exists for $path" >&2
    return 1
  fi
  git add -- "$path"
  echo "resolve-merge: merged $path"
}

resolve_lock() {
  local path="package.lock"
  if has_stage 2 "$path"; then
    git show ":2:$path" > "$path"
  elif has_stage 3 "$path"; then
    git show ":3:$path" > "$path"
  else
    echo "resolve-merge: no staged side exists for $path" >&2
    return 1
  fi
  if command -v blood >/dev/null 2>&1; then
    if ! blood pkg update >/dev/null; then
      echo "resolve-merge: warning: blood pkg update failed for $path" >&2
    fi
  else
    echo "resolve-merge: warning: blood not found in PATH; kept the staged side for $path" >&2
  fi
  git add -- "$path"
  echo "resolve-merge: normalized $path"
}

remaining=()
for path in "${unmerged[@]}"; do
  case "$path" in
    docs/coverage.md) resolve_coverage ;;
    package.lock) resolve_lock ;;
    *) remaining+=("$path") ;;
  esac
done

if [ "${#remaining[@]}" -gt 0 ]; then
  echo "resolve-merge: unresolved conflicts remain outside the generated files:" >&2
  printf '  %s\n' "${remaining[@]}" >&2
  exit 2
fi

echo "resolve-merge: all generated-file conflicts resolved"
exit 0
