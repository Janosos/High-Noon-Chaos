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

# Resolve public Supabase URL & Anon/Publishable Key from Vercel / .env.local
# (NEVER pass SUPABASE_SERVICE_ROLE_KEY or SUPABASE_SECRET_KEY to the client bundle)
PUBLIC_SB_URL="${NEXT_PUBLIC_SUPABASE_URL:-${SUPABASE_URL:-}}"
PUBLIC_SB_ANON="${NEXT_PUBLIC_SUPABASE_ANON_KEY:-${SUPABASE_ANON_KEY:-${NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY:-${SUPABASE_PUBLISHABLE_KEY:-}}}}"

if [ "${PUBLIC_SB_URL}" = "[SENSITIVE]" ]; then
  PUBLIC_SB_URL=""
fi
if [ "${PUBLIC_SB_ANON}" = "[SENSITIVE]" ]; then
  PUBLIC_SB_ANON=""
fi

echo "=== [High Noon Chaos] Building Flutter Web Release ==="
flutter build web --release --base-href / \
  --dart-define="NEXT_PUBLIC_SUPABASE_URL=${PUBLIC_SB_URL}" \
  --dart-define="NEXT_PUBLIC_SUPABASE_ANON_KEY=${PUBLIC_SB_ANON}"

echo "=== [High Noon Chaos] Web build ready in build/web ==="
