#!/usr/bin/env bash
# Persistent web dev: serves on a fixed origin and lets you use your normal
# Chrome profile (localStorage / SharedPreferences survive restarts).
#
# Usage:
#   ./scripts/run_web_persistent.sh
#   ./scripts/run_web_persistent.sh --dart-define=USE_MOCK=true
#
# Then open http://localhost:8080 in Chrome (same tab/bookmark each time).

set -euo pipefail
cd "$(dirname "$0")/.."

PORT="${BANANA_WEB_PORT:-8080}"
URL="http://localhost:${PORT}"

echo "Banana English web (persistent session)"
echo "  1. Wait for the build to finish"
echo "  2. Open ${URL} in your normal Chrome window"
echo ""
echo "Note: flutter run -d chrome uses a disposable Chrome profile."
echo "      Session data (anonymous id, onboarding) may reset when you stop flutter."

exec flutter run -d web-server --web-hostname=localhost --web-port="$PORT" "$@"
