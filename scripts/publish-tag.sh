#!/usr/bin/env bash
# Called by changesets/action after a Version Packages PR is merged.
# Reads the version from package.blood, creates and pushes a tag, and
# dispatches .github/workflows/release.yml (tag pushes made with GITHUB_TOKEN
# do not trigger `on: push` workflows) to build and attach binaries.
set -euo pipefail
VERSION="$(sed -n 's/^[[:space:]]*version:[[:space:]]*"\([^"]*\)".*/\1/p' package.blood | head -1)"
[ -n "$VERSION" ] || { echo "publish-tag: version not found in package.blood" >&2; exit 1; }
TAG="v$VERSION"
if git rev-parse -q --verify "refs/tags/$TAG" >/dev/null; then
  echo "publish-tag: $TAG already exists"
  exit 0
fi
git tag "$TAG"
if [ -n "${GITHUB_TOKEN:-}" ]; then
  git push origin "$TAG"
  if command -v gh >/dev/null 2>&1; then
    GH_TOKEN="$GITHUB_TOKEN" gh workflow run release.yml --ref main -f "tag=$TAG"
    echo "publish-tag: dispatched release.yml for $TAG"
  else
    echo "publish-tag: gh not found; dispatch release.yml for $TAG manually" >&2
  fi
else
  echo "publish-tag: created local tag $TAG (set GITHUB_TOKEN to push)"
fi
