#!/usr/bin/env bash
# Build Atelier des Erreurs (Debug) for native macOS, sign it, and launch it.
#
# Keep DerivedData OUT of any iCloud-synced folder or `codesign` fails
# ("resource fork, Finder information, or similar detritus not allowed").
set -euo pipefail
cd "$(dirname "$0")"

DD="${ATELIER_MAC_DD:-/tmp/atelier-des-erreurs-mac-dd}"   # DerivedData OUTSIDE iCloud

echo "==> Generating project…"
{ ./gen.sh >/dev/null 2>&1 || xcodegen generate >/dev/null; }

echo "==> Building (Debug) + signing for macOS…"
xcodebuild -project AtelierDesErreurs.xcodeproj -scheme "AtelierDesErreurs" \
  -configuration Debug -destination 'platform=macOS' \
  -derivedDataPath "$DD" build

APP="$DD/Build/Products/Debug/AtelierDesErreurs.app"
[[ -d "$APP" ]] || { echo "Build product not found at $APP" >&2; exit 1; }

echo "==> Launching $APP"
open "$APP"

echo
echo "==> Atelier des Erreurs (macOS) launched."
