#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="${ROOT_DIR}/dist"
BUILD_DIR="${ROOT_DIR}/build"
DERIVED_DIR="${BUILD_DIR}/DerivedData-iPadOS"
PAYLOAD_DIR="${BUILD_DIR}/ipa_stage/Payload"
ARCHIVE_PATH="${BUILD_DIR}/CPH-iPadOS.xcarchive"
EXPORT_DIR="${BUILD_DIR}/ipa_export"
APP_NAME="CPH"

# Optional App Store / signed export variables:
#   DEVELOPMENT_TEAM="YOURTEAMID"
#   EXPORT_METHOD="app-store-connect"  (or "ad-hoc", "development", "release-testing")
DEVELOPMENT_TEAM="${DEVELOPMENT_TEAM:-}"
EXPORT_METHOD="${EXPORT_METHOD:-}"

if ! xcodebuild -version >/dev/null 2>&1; then
  echo "Error: Building the iPadOS .ipa requires full Xcode with the iOS SDK (iPhoneOS.sdk)." >&2
  echo "  • Install Xcode from the Mac App Store and run: sudo xcode-select -s /Applications/Xcode.app/Contents/Developer" >&2
  echo "  • Or push to GitHub to build CPH-iPadOS.ipa automatically via GitHub Actions (.github/workflows/build-macos-installer.yml)." >&2
  exit 1
fi

mkdir -p "${DIST_DIR}"

if [[ -n "${DEVELOPMENT_TEAM}" && -n "${EXPORT_METHOD}" ]]; then
  echo "==> Archiving signed iPadOS build for ${EXPORT_METHOD} (Team: ${DEVELOPMENT_TEAM})..."
  rm -rf "${ARCHIVE_PATH}" "${EXPORT_DIR}"
  xcodebuild archive \
    -project "${ROOT_DIR}/CPH.xcodeproj" \
    -scheme CPH \
    -configuration Release \
    -destination 'generic/platform=iOS' \
    -archivePath "${ARCHIVE_PATH}" \
    DEVELOPMENT_TEAM="${DEVELOPMENT_TEAM}" \
    CODE_SIGN_STYLE=Automatic \
    -allowProvisioningUpdates

  EXPORT_PLIST="${BUILD_DIR}/ExportOptions-iPadOS.plist"
  cat > "${EXPORT_PLIST}" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>${EXPORT_METHOD}</string>
    <key>teamID</key>
    <string>${DEVELOPMENT_TEAM}</string>
    <key>signingStyle</key>
    <string>automatic</string>
    <key>stripSwiftSymbols</key>
    <true/>
    <key>compileBitcode</key>
    <false/>
</dict>
</plist>
EOF

  echo "==> Exporting signed IPA..."
  xcodebuild -exportArchive \
    -archivePath "${ARCHIVE_PATH}" \
    -exportPath "${EXPORT_DIR}" \
    -exportOptionsPlist "${EXPORT_PLIST}" \
    -allowProvisioningUpdates

  cp "${EXPORT_DIR}/${APP_NAME}.ipa" "${DIST_DIR}/CPH-iPadOS.ipa"
else
  echo "==> Building Release ${APP_NAME}.app for iPadOS (generic/platform=iOS)..."
  xcodebuild build \
    -project "${ROOT_DIR}/CPH.xcodeproj" \
    -scheme CPH \
    -configuration Release \
    -destination 'generic/platform=iOS' \
    -derivedDataPath "${DERIVED_DIR}" \
    CODE_SIGN_IDENTITY="" \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGNING_ALLOWED=NO

  APP_PATH="${DERIVED_DIR}/Build/Products/Release-iphoneos/${APP_NAME}.app"
  if [[ ! -d "${APP_PATH}" ]]; then
    echo "Error: iPadOS ${APP_NAME}.app not found at ${APP_PATH}" >&2
    exit 1
  fi

  echo "==> Packaging Payload/${APP_NAME}.app into ${DIST_DIR}/CPH-iPadOS.ipa..."
  rm -rf "${BUILD_DIR}/ipa_stage" "${DIST_DIR}/CPH-iPadOS.ipa"
  mkdir -p "${PAYLOAD_DIR}"
  cp -R "${APP_PATH}" "${PAYLOAD_DIR}/${APP_NAME}.app"
  (
    cd "${BUILD_DIR}/ipa_stage"
    zip -r -y -9 "${DIST_DIR}/CPH-iPadOS.ipa" Payload >/dev/null
  )
fi

echo "==> Done! iPadOS installer written to ${DIST_DIR}/CPH-iPadOS.ipa:"
ls -lh "${DIST_DIR}/CPH-iPadOS.ipa"
