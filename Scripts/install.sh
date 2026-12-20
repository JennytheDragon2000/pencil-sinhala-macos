#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_SRC="$ROOT_DIR/build/PencilSinhala.app"
DEST_DIR="$HOME/Library/Input Methods"
APP_DEST="$DEST_DIR/PencilSinhala.app"

if [[ ! -d "$APP_SRC" ]]; then
  echo "Build not found; building first..."
  "$ROOT_DIR/Scripts/build.sh"
fi

echo "==> Stopping any running PencilSinhala instance..."
pkill -x PencilSinhala 2>/dev/null || true

echo "==> Installing to $APP_DEST..."
mkdir -p "$DEST_DIR"
rm -rf "$APP_DEST"
cp -R "$APP_SRC" "$APP_DEST"
xattr -cr "$APP_DEST" 2>/dev/null || true

echo "==> Registering input method with macOS Text Input Sources (TIS)..."
"$APP_DEST/Contents/MacOS/PencilSinhalaRegister" "$APP_DEST"
killall TextInputMenuAgent 2>/dev/null || true

echo "==> Done! Installed PencilSinhala.app to $APP_DEST"
