#!/usr/bin/env bash
# Regenerate Cloud TTS gRPC Dart stubs from the slim proto.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROTOC="${PROTOC:-protoc}"
OUT="$ROOT/lib/core/services/cloud_tts_grpc/generated"
mkdir -p "$OUT"
"$PROTOC" --dart_out="grpc:$OUT" \
  -I "$ROOT/tool/protos" \
  "$ROOT/tool/protos/google/cloud/texttospeech/v1/cloud_tts.proto"
echo "Generated stubs in $OUT"
