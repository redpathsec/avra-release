#!/usr/bin/env bash
set -euo pipefail

# ── AVRA installer (Linux / macOS) ──
#
# One-liner:
#   curl -fsSL https://raw.githubusercontent.com/redpathsec/avra/main/scripts/install.sh | bash
#
# Pin a version:
#   curl -fsSL ... | bash -s -- --version v0.2.0
#
# Custom install prefix:
#   curl -fsSL ... | bash -s -- --prefix /usr/local

REPO="redpathsec/avra-release"
DEFAULT_PREFIX="$HOME/.avra"
VERSION="latest"

# ── Parse flags ──
PREFIX="$DEFAULT_PREFIX"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --version) VERSION="$2"; shift 2 ;;
        --prefix)  PREFIX="$2"; shift 2 ;;
        *) echo "Unknown flag: $1"; exit 1 ;;
    esac
done

# ── Detect platform ──
OS=$(uname -s)
ARCH=$(uname -m)

case "$OS" in
    Linux)  PLATFORM="unknown-linux-musl" ;;
    Darwin) PLATFORM="apple-darwin" ;;
    *)      echo "Unsupported OS: $OS"; exit 1 ;;
esac

case "$ARCH" in
    x86_64|amd64) ARCH_TRIPLE="x86_64" ;;
    aarch64|arm64)
        if [ "$OS" = "Darwin" ]; then
            ARCH_TRIPLE="universal"
        else
            echo "Unsupported architecture for Linux: $ARCH (only x86_64 is pre-built)"
            exit 1
        fi
        ;;
    *) echo "Unsupported architecture: $ARCH"; exit 1 ;;
esac

if [ "$OS" = "Darwin" ]; then
    TARGET="universal-${PLATFORM}"
    EXT="tar.gz"
else
    TARGET="${ARCH_TRIPLE}-${PLATFORM}"
    EXT="tar.gz"
fi

# ── Resolve version ──
if [ "$VERSION" = "latest" ]; then
    RELEASE_URL="https://github.com/${REPO}/releases/latest/download/avra-${TARGET}.${EXT}"
    CHECKSUM_URL="https://github.com/${REPO}/releases/latest/download/avra-${TARGET}.${EXT}.sha256"
else
    RELEASE_URL="https://github.com/${REPO}/releases/download/${VERSION}/avra-${VERSION}-${TARGET}.${EXT}"
    CHECKSUM_URL="https://github.com/${REPO}/releases/download/${VERSION}/avra-${VERSION}-${TARGET}.${EXT}.sha256"
fi

# ── Download and verify ──
TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

echo "Downloading avra ${VERSION} for ${TARGET}..."
curl -fsSL "$RELEASE_URL" -o "$TMPDIR/avra.${EXT}"
curl -fsSL "$CHECKSUM_URL" -o "$TMPDIR/avra.${EXT}.sha256" 2>/dev/null || true

if [ -f "$TMPDIR/avra.${EXT}.sha256" ]; then
    echo "Verifying checksum..."
    if command -v sha256sum >/dev/null 2>&1; then
        (cd "$TMPDIR" && sha256sum -c "avra.${EXT}.sha256" --ignore-missing)
    elif command -v shasum >/dev/null 2>&1; then
        (cd "$TMPDIR" && shasum -a 256 -c "avra.${EXT}.sha256" --ignore-missing)
    fi
fi

# ── Extract ──
echo "Extracting..."
tar -xzf "$TMPDIR/avra.${EXT}" -C "$TMPDIR"

# ── Install ──
mkdir -p "$PREFIX/bin"
BINARIES=("avra" "avra-guest-agent" "avra-mcp" "avra-worker")
for bin in "${BINARIES[@]}"; do
    if [ -f "$TMPDIR/$bin" ]; then
        cp -f "$TMPDIR/$bin" "$PREFIX/bin/"
        chmod +x "$PREFIX/bin/$bin"
    fi
done

# ── PATH setup ──
maybe_add_path() {
    local profile="$1"
    if [ -f "$profile" ] && ! grep -q "$PREFIX/bin" "$profile" 2>/dev/null; then
        echo "export PATH=\"$PREFIX/bin:\$PATH\"" >> "$profile"
        echo "  Added to $profile"
    fi
}

SHELL_NAME=$(basename "$SHELL")
case "$SHELL_NAME" in
    zsh)  maybe_add_path "$HOME/.zshrc" ;;
    bash) maybe_add_path "$HOME/.bashrc" ;;
    fish)
        mkdir -p "$HOME/.config/fish"
        if ! grep -q "$PREFIX/bin" "$HOME/.config/fish/config.fish" 2>/dev/null; then
            echo "fish_add_path $PREFIX/bin" >> "$HOME/.config/fish/config.fish"
        fi
        ;;
esac

echo ""
echo "AVRA installed to $PREFIX/bin"
echo "Run 'avra --version' to verify."
echo "Restart your shell or run: export PATH=\"$PREFIX/bin:\$PATH\""
