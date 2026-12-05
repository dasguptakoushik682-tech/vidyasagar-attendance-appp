#!/usr/bin/env bash
set -euo pipefail

# Automated Vercel build script for VIDYASAGAR ATTENDANCE APP (Flutter Web).
# Must be executed from flutter_app/ (or via root vercel.json `cd flutter_app && bash scripts/vercel_build.sh`).

export CI=true
export FLUTTER_SUPPRESS_ANALYTICS=true

FLUTTER_HOME="${FLUTTER_HOME:-/tmp/flutter}"

if ! command -v flutter >/dev/null 2>&1; then
  if [ ! -x "$FLUTTER_HOME/bin/flutter" ]; then
    echo "==> Installing Flutter stable SDK into $FLUTTER_HOME..."
    rm -rf "$FLUTTER_HOME"
    git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "$FLUTTER_HOME"
  fi
  export PATH="$FLUTTER_HOME/bin:$PATH"
fi

if command -v git >/dev/null 2>&1; then
  git config --global --add safe.directory "$FLUTTER_HOME" >/dev/null 2>&1 || true
fi

echo "==> Verifying Flutter SDK..."
flutter --version
flutter config --enable-web --no-analytics

echo "==> Fetching Dart/Flutter dependencies..."
flutter pub get

BUILD_ARGS=(build web --release)
if [ -n "${WEB_FIREBASE_APP_ID:-}" ]; then
  BUILD_ARGS+=("--dart-define=WEB_FIREBASE_APP_ID=${WEB_FIREBASE_APP_ID}")
fi
if [ -n "${WEB_FIREBASE_API_KEY:-}" ]; then
  BUILD_ARGS+=("--dart-define=WEB_FIREBASE_API_KEY=${WEB_FIREBASE_API_KEY}")
fi

echo "==> Building Flutter Web production bundle..."
flutter "${BUILD_ARGS[@]}"

echo "==> Verifying build/web output artifacts..."
for req in "build/web/index.html" "build/web/main.dart.js" "build/web/manifest.json" "build/web/flutter_bootstrap.js"; do
  if [ ! -f "$req" ]; then
    echo "ERROR: Expected Flutter Web artifact missing: $req" >&2
    exit 1
  fi
done

if [ ! -f "build/web/flutter.js" ]; then
  echo "Notice: build/web/flutter.js not emitted separately (handled by flutter_bootstrap.js)."
fi

if [ ! -d "build/web/assets" ]; then
  echo "ERROR: Expected build/web/assets directory is missing." >&2
  exit 1
fi

echo "==> Flutter Web build ready at $(pwd)/build/web"
ls -la build/web
