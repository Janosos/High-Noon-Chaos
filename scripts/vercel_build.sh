#!/usr/bin/env bash
set -euo pipefail

echo "=== [High Noon Chaos] Setting up Flutter SDK on Vercel ==="

PROJECT_ROOT="$(pwd)"
CACHE_ROOT="${PROJECT_ROOT}/.vercel/cache"
mkdir -p "${CACHE_ROOT}"
FLUTTER_DIR="${CACHE_ROOT}/flutter"

if [ ! -x "${FLUTTER_DIR}/bin/flutter" ]; then
  echo "Cloning Flutter stable SDK (shallow)..."
  rm -rf "${FLUTTER_DIR}"
  git clone https://github.com/flutter/flutter.git --depth 1 -b stable "${FLUTTER_DIR}"
else
  echo "Reusing cached Flutter SDK at ${FLUTTER_DIR}"
fi

export PATH="${FLUTTER_DIR}/bin:${FLUTTER_DIR}/bin/cache/dart-sdk/bin:${PATH}"

# Avoid git dubious ownership errors when running as root in CI containers
git config --global --add safe.directory "${FLUTTER_DIR}" || true
git config --global --add safe.directory "${PROJECT_ROOT}" || true

flutter --version
flutter config --no-analytics --enable-web
flutter pub get

echo "=== [High Noon Chaos] Building Flutter Web Release ==="
flutter build web --release --base-href /

echo "=== [High Noon Chaos] Web build ready in build/web ==="
