#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${1:-/Users/jesada/.cursor/projects/Users-jesada-Project-banana-english/assets/image-7afb4426-83f5-4e83-975e-3f52d04fdc67.png}"
DEST="$ROOT/assets/images/app_icon.png"

if [[ ! -f "$SRC" ]]; then
  echo "Source icon not found: $SRC" >&2
  echo "Usage: $0 [path-to-1024-icon.png]" >&2
  exit 1
fi

mkdir -p "$(dirname "$DEST")"
cp "$SRC" "$DEST"

if command -v sips >/dev/null 2>&1; then
  # Keep PNG format; only resize when needed.
  WIDTH=$(sips -g pixelWidth "$DEST" 2>/dev/null | awk '/pixelWidth/ {print $2}')
  HEIGHT=$(sips -g pixelHeight "$DEST" 2>/dev/null | awk '/pixelHeight/ {print $2}')
  if [[ "$WIDTH" != "1024" || "$HEIGHT" != "1024" ]]; then
    sips -z 1024 1024 "$DEST" >/dev/null
  fi
fi

cd "$ROOT"

APP_ICON_SET="ios/Runner/Assets.xcassets/AppIcon.appiconset"
if [[ ! -f "$APP_ICON_SET/Contents.json" ]]; then
  echo "Bootstrapping iOS platform (AppIcon.appiconset missing)..."
  flutter create --platforms=ios .
fi

flutter pub get
dart run flutter_launcher_icons

echo "App icon updated: $DEST"
