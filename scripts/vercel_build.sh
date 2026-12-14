#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FLUTTER_DIR="${FLUTTER_DIR:-/tmp/flutter}"
FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.1}"

DART_DEFINE_ARGS=()
if [[ -n "${SUPABASE_URL:-}" && -n "${SUPABASE_ANON_KEY:-}" ]]; then
  DART_DEFINE_ARGS+=(
    "--dart-define=SUPABASE_URL=$SUPABASE_URL"
    "--dart-define=SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY"
  )
elif [[ -f "$ROOT_DIR/.env" ]]; then
  DART_DEFINE_ARGS+=("--dart-define-from-file=$ROOT_DIR/.env")
else
  echo "ERROR: Missing SUPABASE_URL or SUPABASE_ANON_KEY." >&2
  echo "Set SUPABASE_URL and SUPABASE_ANON_KEY in Vercel -> Project Settings -> Environment Variables." >&2
  exit 1
fi

if [[ ! -x "$FLUTTER_DIR/bin/flutter" ]]; then
  echo "Installing Flutter SDK ($FLUTTER_VERSION) into $FLUTTER_DIR..."
  rm -rf "$FLUTTER_DIR"
  if ! git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_DIR"; then
    echo "Tag $FLUTTER_VERSION not found; falling back to stable channel..."
    git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "$FLUTTER_DIR"
  fi
fi

git config --global --add safe.directory "$FLUTTER_DIR" || true
git config --global --add safe.directory "$ROOT_DIR" || true

export PATH="$FLUTTER_DIR/bin:$PATH"
export PUB_CACHE="${PUB_CACHE:-/tmp/.pub-cache}"
export CI=true
export BOT=true

flutter --version
flutter config --no-analytics --enable-web

cd "$ROOT_DIR/web_gate"
flutter pub get
flutter build web --release --base-href / --no-tree-shake-icons "${DART_DEFINE_ARGS[@]}"
