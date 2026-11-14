#!/usr/bin/env bash
# Serve the admin web (incl. Clips editor) locally.
#   scripts/admin_local.sh            → API = staging
#   scripts/admin_local.sh local      → API = http://localhost:8000
#   scripts/admin_local.sh prod
# Google sign-in works on localhost (Firebase authorizes it by default);
# the API's CORS already allows http://localhost:<port>.
set -euo pipefail
API="${1:-staging}"
PORT="${PORT:-5055}"
ROOT="$(cd "$(dirname "$0")/../hosting/public" && pwd)"
URL="http://localhost:${PORT}/admin/clips.html?api=${API}"
echo "Clips editor → ${URL}"
echo "Admin        → http://localhost:${PORT}/admin/"
( sleep 1; (command -v open >/dev/null && open "$URL") || true ) &
cd "$ROOT"
exec python3 -m http.server "$PORT" --bind 127.0.0.1
