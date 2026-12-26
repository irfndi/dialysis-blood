# shellcheck shell=bash
# Shared helpers for eval cases under evals/cases/.
#
# A case is a plain bash script. The runner sets REPO_ROOT and EVAL_TMP
# (a fresh empty directory), runs the case with cwd=$REPO_ROOT, and treats
# exit 0 as pass. Cases source this file for the helpers below and should
# leave nothing behind outside $EVAL_TMP.
#
# Two kinds of checks live in a case:
#   eval_repro "..."  prints the observed failure that the case recreates
#   eval_pass  "..."  prints a satisfied expectation; eval_fail exits 1
: "${REPO_ROOT:=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
: "${EVAL_TMP:=$(mktemp -d)}"
export PATH="$HOME/.blood/bin:$PATH"

eval_repro() { printf 'REPRO: %s\n' "$*"; }
eval_pass() { printf 'PASS: %s\n' "$*"; }
eval_fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

# Copies the repo's working tree (minus .git and cached build artefacts) so a
# case can mutate package.lock, package.json, workflows, etc. safely.
copy_repo() {
  local dest="$1"
  mkdir -p "$dest"
  (cd "$REPO_ROOT" && tar --exclude=.git --exclude=evals/.cache --exclude=evals/.results -cf - .) | tar -xf - -C "$dest"
}

# Builds (or reuses) the dialect binary shared by the CLI-level cases.
ensure_dialysis_bin() {
  local cache="${EVAL_BIN_CACHE:-$REPO_ROOT/evals/.cache/dialysis}"
  if [ ! -x "$cache" ] || [ "${EVAL_REBUILD:-0}" = 1 ]; then
    mkdir -p "$(dirname "$cache")"
    (cd "$REPO_ROOT" && blood build -o "$cache" >/dev/null)
  fi
  printf '%s\n' "$cache"
}

# Runs a command, capturing combined output in $out and status in $status.
run_capture() {
  local out="$1"
  shift
  set +e
  "$@" >"$out" 2>&1
  status=$?
  set -e
}
