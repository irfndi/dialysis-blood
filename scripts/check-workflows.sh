#!/usr/bin/env bash
# Validates .github/workflows/*.yml (syntax and a few structural rules that
# have broken CI before).
#
#   scripts/check-workflows.sh                 # check all workflow files
#   scripts/check-workflows.sh FILE...         # check specific files
#
# Checks:
#   - the file parses as YAML (a column-0 heredoc inside a `run: |` block made
#     release.yml invalid and every run failed with zero jobs)
#   - a `jobs:` mapping exists
#   - changesets.yml installs devDependencies before changesets/action (without
#     it `npx changeset version` fails with "could not determine executable to
#     run" on a checkout with no node_modules)
#   - changesets/action `version:` / `publish:` inputs are a single command
#     (no shell chaining: the action splits the string into argv and the
#     changesets CLI rejects extra arguments) and any referenced script exists
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
files=()
if [ "$#" -gt 0 ]; then
  files=("$@")
else
  while IFS= read -r f; do files+=("$f"); done < <(find "$ROOT/.github/workflows" -maxdepth 1 -name '*.yml' | sort)
fi

yaml_ok() {
  local f="$1"
  if command -v ruby >/dev/null 2>&1; then
    ruby -ryaml -e 'YAML.load_file(ARGV[0])' "$f" >/dev/null 2>&1
  elif python3 -c 'import yaml' >/dev/null 2>&1; then
    python3 -c 'import sys, yaml; yaml.safe_load(open(sys.argv[1]))' "$f" >/dev/null 2>&1
  else
    echo "check-workflows: no YAML parser (ruby or PyYAML) available" >&2
    return 2
  fi
}

fail=0
for f in "${files[@]}"; do
  name="$(basename "$f")"
  if ! yaml_ok "$f"; then
    echo "check-workflows: $name is not valid YAML" >&2
    fail=1
    continue
  fi
  if ! grep -qE '^[[:space:]]*jobs:' "$f"; then
    echo "check-workflows: $name has no top-level jobs mapping" >&2
    fail=1
    continue
  fi
  if grep -qE 'changesets/action@' "$f"; then
    install_line="$(grep -nE 'npm (install|ci)' "$f" | head -1 | cut -d: -f1)"
    action_line="$(grep -nE 'changesets/action@' "$f" | head -1 | cut -d: -f1)"
    if [ -z "$install_line" ] || { [ -n "$action_line" ] && [ "$install_line" -gt "$action_line" ]; }; then
      echo "check-workflows: $name must run 'npm install' before changesets/action" >&2
      fail=1
      continue
    fi
    bad=0
    while IFS= read -r line; do
      case "$line" in *"&&"*|*";"*|*"|"*|*">"*)
        echo "check-workflows: $name changesets/action input must be one command, not shell chaining: $line" >&2
        bad=1
        ;;
      esac
      script_path="$(printf '%s\n' "$line" | sed -n 's/^[[:space:]]*\(version\|publish\):[[:space:]]*bash[[:space:]]\{1,\}\([^[:space:]]*\).*/\2/p')"
      if [ -n "$script_path" ] && [ ! -f "$ROOT/$script_path" ]; then
        echo "check-workflows: $name references missing script $script_path" >&2
        bad=1
      fi
    done < <(grep -E '^[[:space:]]*(version|publish):' "$f")
    if [ "$bad" -ne 0 ]; then
      fail=1
      continue
    fi
  fi
  echo "check-workflows: $name ok"
done

exit "$fail"
