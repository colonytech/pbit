#!/bin/sh
set -eu

REPO_URL="${PBIT_REPO:-https://git.colony.technology/pbit.git}"
INSTALL_DIR="${PBIT_DIR:-$HOME/.local/share/pbit}"
BIN_DIR="${PBIT_BIN_DIR:-$HOME/.local/bin}"

mkdir -p "$(dirname "$INSTALL_DIR")" "$BIN_DIR"

if [ -d "$INSTALL_DIR/.git" ]; then
  git -C "$INSTALL_DIR" pull --ff-only origin main
else
  git clone --depth 1 "$REPO_URL" "$INSTALL_DIR"
fi

if command -v cc >/dev/null 2>&1; then
  cc -O3 -std=c11 -Wall -Wextra -Werror -ffp-contract=off -DPBIT_NATIVE_MAIN \
    "$INSTALL_DIR/src/pbit_core.c" -o "$INSTALL_DIR/bin/pbit"
  echo "[pbit] compiled native C11 binary -> $INSTALL_DIR/bin/pbit"
fi

chmod +x "$INSTALL_DIR/bin/pbit.mjs"
if [ -x "$INSTALL_DIR/bin/pbit" ] && ! command -v node >/dev/null 2>&1; then
  ln -sf "$INSTALL_DIR/bin/pbit" "$BIN_DIR/pbit"
else
  ln -sf "$INSTALL_DIR/bin/pbit.mjs" "$BIN_DIR/pbit"
fi

echo "[pbit] installed -> $BIN_DIR/pbit"
"$BIN_DIR/pbit" verify --pbits 1000
