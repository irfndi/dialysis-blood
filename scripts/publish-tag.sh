#!/usr/bin/env bash
# Called by changesets/action after a Version Packages PR is merged.
# Reads the version from package.blood, creates and pushes a tag, which
# triggers .github/workflows/release.yml to build and attach binaries.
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
else
  echo "publish-tag: created local tag $TAG (set GITHUB_TOKEN to push)"
fi
