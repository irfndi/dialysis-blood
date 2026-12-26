#!/bin/sh
# Dialysis one-line installer: downloads the prebuilt binary for this OS/arch
# from GitHub Releases and installs it (default: ~/.local/bin/dialysis).
#   curl -fsSL https://raw.githubusercontent.com/irfndi/dialysis-blood/main/install.sh | sh
# Options: --prefix DIR   --version vX.Y.Z   --no-verify   --help
set -eu
REPO="irfndi/dialysis-blood"
PREFIX="${PREFIX:-$HOME/.local/bin}"
VERSION=""
NO_VERIFY=0
usage() {
  cat <<'USAGE'
Dialysis installer
  --prefix DIR      install directory (default: ~/.local/bin)
  --version TAG     release tag such as v0.0.1 (default: latest)
  --no-verify       skip SHA256SUMS.txt verification (not recommended)
  --help            show this help
USAGE
}
while [ $# -gt 0 ]; do
  case "$1" in
    --prefix) [ $# -ge 2 ] || { echo "install: --prefix needs a directory" >&2; exit 2; }; PREFIX="$2"; shift 2 ;;
    --version) [ $# -ge 2 ] || { echo "install: --version needs a tag" >&2; exit 2; }; VERSION="$2"; shift 2 ;;
    --no-verify) NO_VERIFY=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "install: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

OS_RAW="$(uname -s)"
ARCH_RAW="$(uname -m)"
case "$OS_RAW" in
  Linux) OS="linux" ;;
  Darwin) OS="macos" ;;
  *) echo "install: unsupported OS $OS_RAW (Windows: use the Scoop manifest or download dialysis-windows-x64.zip)" >&2; exit 1 ;;
esac
case "$ARCH_RAW" in
  x86_64|amd64) ARCH="x64" ;;
  aarch64|arm64) ARCH="arm64" ;;
  *) echo "install: unsupported architecture $ARCH_RAW" >&2; exit 1 ;;
esac

if [ "$OS" = "macos" ] && [ "$ARCH" = "x64" ]; then
  echo "install: macOS x86_64 is not supported in this release (macOS arm64 / Apple Silicon only)" >&2
  exit 1
fi

ASSET="dialysis-${OS}-${ARCH}.tar.gz"
if [ -n "$VERSION" ]; then
  BASE="https://github.com/${REPO}/releases/download/${VERSION}"
else
  BASE="https://github.com/${REPO}/releases/latest/download"
fi

TMP="$(mktemp -d "${TMPDIR:-/tmp}/dialysis-install.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

echo "Downloading $ASSET..."
sums_hint="install: could not verify ${ASSET}: SHA256SUMS.txt unavailable (pass --no-verify to skip checksum verification)"
if command -v curl >/dev/null 2>&1; then
  curl -fsSL "${BASE}/${ASSET}" -o "$TMP/$ASSET"
  if [ "$NO_VERIFY" = "0" ]; then
    curl -fsSL "${BASE}/SHA256SUMS.txt" -o "$TMP/SHA256SUMS.txt" || { echo "$sums_hint" >&2; exit 1; }
  fi
elif command -v wget >/dev/null 2>&1; then
  wget -q "${BASE}/${ASSET}" -O "$TMP/$ASSET"
  if [ "$NO_VERIFY" = "0" ]; then
    wget -q "${BASE}/SHA256SUMS.txt" -O "$TMP/SHA256SUMS.txt" || { echo "$sums_hint" >&2; exit 1; }
  fi
else
  echo "install: curl or wget is required" >&2; exit 1
fi

if [ "$NO_VERIFY" = "0" ]; then
  if [ ! -s "$TMP/SHA256SUMS.txt" ] || ! grep -q " ${ASSET}$" "$TMP/SHA256SUMS.txt"; then
    echo "$sums_hint" >&2
    exit 1
  fi
  echo "Verifying SHA-256..."
  (cd "$TMP" && grep " ${ASSET}$" SHA256SUMS.txt > asset.sha256 && (command -v sha256sum >/dev/null 2>&1 && sha256sum -c asset.sha256 >/dev/null || shasum -a 256 -c asset.sha256 >/dev/null)) || {
    echo "install: checksum verification failed" >&2; exit 1; }
else
  echo "install: warning: skipping SHA-256 verification (--no-verify)" >&2
fi

tar -xzf "$TMP/$ASSET" -C "$TMP"
BIN=""
if [ -f "$TMP/dialysis" ]; then BIN="$TMP/dialysis"; elif [ -f "$TMP/$OS-$ARCH/dialysis" ]; then BIN="$TMP/$OS-$ARCH/dialysis"; fi
[ -n "$BIN" ] || { echo "install: archive did not contain a dialysis binary" >&2; exit 1; }
mkdir -p "$PREFIX"
install -m 0755 "$BIN" "$PREFIX/dialysis"
for alias in mo mole bleachbit; do
  ln -sf dialysis "$PREFIX/$alias"
done
echo "Installed dialysis to $PREFIX/dialysis"
echo "Aliases: $PREFIX/mo, $PREFIX/mole, $PREFIX/bleachbit (compatible front-ends)"
case ":$PATH:" in
  *":$PREFIX:"*) ;;
  *) echo "Add $PREFIX to your PATH, for example:"; echo "  export PATH=\"$PREFIX:\$PATH\"" ;;
esac
"$PREFIX/dialysis" --version
