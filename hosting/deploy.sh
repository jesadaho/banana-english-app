#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
FIREBASE="${FIREBASE:-firebase}"
if ! command -v "$FIREBASE" >/dev/null 2>&1; then
  FIREBASE="/opt/homebrew/bin/firebase"
fi
"$FIREBASE" deploy --only hosting --project banana-english-ecf11 "$@"
