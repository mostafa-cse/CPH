#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="${ROOT_DIR}/dist"
DERIVED_DIR="${ROOT_DIR}/build/DerivedData"
STAGE_DIR="${ROOT_DIR}/build/dmg_stage"

rm -rf "${DIST_DIR}" "${STAGE_DIR}"
mkdir -p "${DIST_DIR}" "${STAGE_DIR}"

echo "==> Building Release CPH.app for macOS..."
xcodebuild build \
  -project "${ROOT_DIR}/CPH.xcodeproj" \
  -scheme CPH \
  -configuration Release \
  -destination 'platform=macOS' \
  -derivedDataPath "${DERIVED_DIR}" \
  CODE_SIGN_IDENTITY="-" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO

APP_PATH="${DERIVED_DIR}/Build/Products/Release/CPH.app"
if [[ ! -d "${APP_PATH}" ]]; then
  echo "Error: CPH.app not found at ${APP_PATH}" >&2
  exit 1
fi

echo "==> Ad-hoc signing CPH.app for Apple Silicon compatibility..."
codesign --force --deep --sign - "${APP_PATH}"

echo "==> Creating macOS drag-and-drop DMG (CPH.dmg)..."
cp -R "${APP_PATH}" "${STAGE_DIR}/CPH.app"
ln -s /Applications "${STAGE_DIR}/Applications"
hdiutil create \
  -volname "CPH" \
  -srcfolder "${STAGE_DIR}" \
  -ov \
  -format UDZO \
  "${DIST_DIR}/CPH.dmg"

echo "==> Creating macOS GUI Installer package (CPH-Installer.pkg)..."
productbuild \
  --component "${APP_PATH}" /Applications \
  "${DIST_DIR}/CPH-Installer.pkg"

echo "==> Done! Artifacts written to ${DIST_DIR}:"
ls -lh "${DIST_DIR}"
