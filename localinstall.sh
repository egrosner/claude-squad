#!/usr/bin/env bash

set -e

INSTALL_NAME="cs"
BIN_DIR=${BIN_DIR:-$HOME/.local/bin}

while [[ $# -gt 0 ]]; do
    case $1 in
        --name)
            INSTALL_NAME="$2"
            shift 2
            ;;
        *)
            echo "Unknown option: $1"
            echo "Usage: localinstall.sh [--name <n>]"
            exit 1
            ;;
    esac
done

# Check for Go
if ! command -v go &> /dev/null; then
    echo "Error: Go is not installed. Please install Go first."
    echo "Visit https://go.dev/dl/ for installation instructions."
    exit 1
fi

echo "Building claude-squad from source..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
go build -o "${SCRIPT_DIR}/claude-squad" "${SCRIPT_DIR}"

echo "Installing as '${INSTALL_NAME}' to ${BIN_DIR}..."
mkdir -p "$BIN_DIR"
mv "${SCRIPT_DIR}/claude-squad" "${BIN_DIR}/${INSTALL_NAME}"
chmod +x "${BIN_DIR}/${INSTALL_NAME}"

# Ensure BIN_DIR is on PATH
if [[ ":$PATH:" != *":${BIN_DIR}:"* ]]; then
    case $SHELL in
        */zsh)  PROFILE=$HOME/.zshrc ;;
        */bash) PROFILE=$HOME/.bashrc ;;
        */fish) PROFILE=$HOME/.config/fish/config.fish ;;
        *)      PROFILE="" ;;
    esac
    if [ -n "$PROFILE" ]; then
        echo >> "$PROFILE" && echo "export PATH=\"\$PATH:$BIN_DIR\"" >> "$PROFILE"
        echo "Added $BIN_DIR to PATH in $PROFILE (restart your shell or source it)."
    else
        echo "Could not detect shell. Manually add $BIN_DIR to your PATH."
    fi
fi

echo ""
echo "Installed '${INSTALL_NAME}' from local source:"
"${BIN_DIR}/${INSTALL_NAME}" version
