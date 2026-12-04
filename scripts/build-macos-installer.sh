#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="${ROOT_DIR}/dist"
BUILD_DIR="${ROOT_DIR}/build"
DERIVED_DIR="${BUILD_DIR}/DerivedData"
STAGE_DIR="${BUILD_DIR}/dmg_stage"
PKG_STAGE_DIR="${BUILD_DIR}/pkg_stage"
APP_NAME="CPH"
BUNDLE_ID="com.cph.helper"
VERSION="1.0.0"
BUILD_NUM="1"

# Optional signing / App Store environment variables:
#   SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)"
#   PKG_SIGN_IDENTITY="Developer ID Installer: Your Name (TEAMID)"
#   DEVELOPMENT_TEAM="TEAMID"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
PKG_SIGN_IDENTITY="${PKG_SIGN_IDENTITY:-}"

rm -rf "${STAGE_DIR}" "${PKG_STAGE_DIR}"
mkdir -p "${DIST_DIR}" "${STAGE_DIR}" "${PKG_STAGE_DIR}"

has_full_xcode() {
  xcodebuild -version >/dev/null 2>&1
}

select_clt_macos_sdk() {
  # Prefer MacOSX26.x if MacOSX.sdk is newer beta missing SwiftUIMacros plugin in CLT.
  local default_sdk
  default_sdk="$(xcrun --show-sdk-path)"
  if [[ -d "/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk" ]]; then
    echo "/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk"
    return
  fi
  echo "${default_sdk}"
}

build_icns() {
  local out_icns="$1"
  local iconset_dir="${BUILD_DIR}/AppIcon.iconset"
  local src_icons="${ROOT_DIR}/Sources/App/Assets.xcassets/AppIcon.appiconset"
  rm -rf "${iconset_dir}"
  mkdir -p "${iconset_dir}"

  cp "${src_icons}/icon_16.png"   "${iconset_dir}/icon_16x16.png"
  cp "${src_icons}/icon_32.png"   "${iconset_dir}/icon_16x16@2x.png"
  cp "${src_icons}/icon_32.png"   "${iconset_dir}/icon_32x32.png"
  cp "${src_icons}/icon_64.png"   "${iconset_dir}/icon_32x32@2x.png"
  cp "${src_icons}/icon_128.png"  "${iconset_dir}/icon_128x128.png"
  cp "${src_icons}/icon_256.png"  "${iconset_dir}/icon_128x128@2x.png"
  cp "${src_icons}/icon_256.png"  "${iconset_dir}/icon_256x256.png"
  cp "${src_icons}/icon_512.png"  "${iconset_dir}/icon_256x256@2x.png"
  cp "${src_icons}/icon_512.png"  "${iconset_dir}/icon_512x512.png"
  cp "${src_icons}/icon_1024.png" "${iconset_dir}/icon_512x512@2x.png"

  iconutil -c icns "${iconset_dir}" -o "${out_icns}"
  rm -rf "${iconset_dir}"
}

build_with_xcode() {
  echo "==> Building Release ${APP_NAME}.app for macOS using Xcode..."
  xcodebuild build \
    -project "${ROOT_DIR}/CPH.xcodeproj" \
    -scheme CPH \
    -configuration Release \
    -destination 'platform=macOS' \
    -derivedDataPath "${DERIVED_DIR}" \
    CODE_SIGN_IDENTITY="${SIGN_IDENTITY}" \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGNING_ALLOWED=NO

  APP_PATH="${DERIVED_DIR}/Build/Products/Release/${APP_NAME}.app"
  if [[ ! -d "${APP_PATH}" ]]; then
    echo "Error: ${APP_NAME}.app not found at ${APP_PATH}" >&2
    exit 1
  fi
}

build_with_swiftc() {
  echo "==> Xcode.app not active; building Release ${APP_NAME}.app using swiftc + Command Line Tools..."
  local sdk_path
  sdk_path="$(select_clt_macos_sdk)"
  local arch
  arch="$(uname -m)"
  APP_PATH="${BUILD_DIR}/Release/${APP_NAME}.app"
  rm -rf "${APP_PATH}"
  mkdir -p "${APP_PATH}/Contents/MacOS" "${APP_PATH}/Contents/Resources"

  local swift_files=()
  while IFS= read -r f; do
    swift_files+=("$f")
  done < <(find "${ROOT_DIR}/Sources" -name '*.swift' | sort)

  echo "    SDK: ${sdk_path} | Arch: ${arch} | Files: ${#swift_files[@]}"
  swiftc -O -parse-as-library \
    -module-name "${APP_NAME}" \
    -target "${arch}-apple-macosx14.0" \
    -sdk "${sdk_path}" \
    -swift-version 5 \
    "${swift_files[@]}" \
    -o "${APP_PATH}/Contents/MacOS/${APP_NAME}"

  # Generate macOS .icns app icon
  build_icns "${APP_PATH}/Contents/Resources/AppIcon.icns"

  # Render resolved Info.plist (substitute Xcode build variables + inject macOS-only bundle keys)
  sed \
    -e "s/\$(DEVELOPMENT_LANGUAGE)/en/g" \
    -e "s/\$(EXECUTABLE_NAME)/${APP_NAME}/g" \
    -e "s/\$(PRODUCT_BUNDLE_IDENTIFIER)/${BUNDLE_ID}/g" \
    -e "s/\$(PRODUCT_NAME)/${APP_NAME}/g" \
    -e "s/\$(PRODUCT_BUNDLE_PACKAGE_TYPE)/APPL/g" \
    "${ROOT_DIR}/Sources/App/Info.plist" > "${APP_PATH}/Contents/Info.plist"

  /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon" "${APP_PATH}/Contents/Info.plist" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Add :LSMinimumSystemVersion string 14.0" "${APP_PATH}/Contents/Info.plist" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Add :NSHighResolutionCapable bool true" "${APP_PATH}/Contents/Info.plist" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Add :NSPrincipalClass string NSApplication" "${APP_PATH}/Contents/Info.plist" 2>/dev/null || true
  # Remove iOS-only keys from the macOS bundle Info.plist
  /usr/libexec/PlistBuddy -c "Delete :UIApplicationSceneManifest" "${APP_PATH}/Contents/Info.plist" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Delete :UILaunchScreen" "${APP_PATH}/Contents/Info.plist" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Delete :UIRequiresFullScreen" "${APP_PATH}/Contents/Info.plist" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Delete :UIStatusBarHidden" "${APP_PATH}/Contents/Info.plist" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Delete :UISupportedInterfaceOrientations~ipad" "${APP_PATH}/Contents/Info.plist" 2>/dev/null || true

  printf 'APPL????' > "${APP_PATH}/Contents/PkgInfo"
}

if has_full_xcode; then
  build_with_xcode
else
  build_with_swiftc
fi

echo "==> Signing ${APP_NAME}.app (identity: ${SIGN_IDENTITY}) with App Sandbox entitlements..."
codesign --force --deep \
  --entitlements "${ROOT_DIR}/Sources/App/CPH.entitlements" \
  --options runtime \
  --sign "${SIGN_IDENTITY}" \
  "${APP_PATH}" 2>/dev/null || \
codesign --force --deep \
  --entitlements "${ROOT_DIR}/Sources/App/CPH.entitlements" \
  --sign "${SIGN_IDENTITY}" \
  "${APP_PATH}"

codesign --verify --deep --strict "${APP_PATH}"

echo "==> Creating macOS drag-and-drop DMG (${DIST_DIR}/CPH.dmg)..."
cp -R "${APP_PATH}" "${STAGE_DIR}/${APP_NAME}.app"
ln -s /Applications "${STAGE_DIR}/Applications"
rm -f "${DIST_DIR}/CPH.dmg"
hdiutil create \
  -volname "CPH — Competitive Programming Helper" \
  -srcfolder "${STAGE_DIR}" \
  -ov \
  -format UDZO \
  -imagekey zlib-level=9 \
  "${DIST_DIR}/CPH.dmg"

echo "==> Creating macOS GUI Installer package (${DIST_DIR}/CPH-Installer.pkg)..."
COMPONENT_PKG="${PKG_STAGE_DIR}/CPH-Component.pkg"
DIST_XML="${PKG_STAGE_DIR}/distribution.xml"

pkgbuild \
  --component "${APP_PATH}" \
  --install-location /Applications \
  --identifier "${BUNDLE_ID}" \
  --version "${VERSION}" \
  "${COMPONENT_PKG}"

cat > "${DIST_XML}" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<installer-gui-script minSpecVersion="2">
    <title>CPH — Competitive Programming Helper (${VERSION})</title>
    <options customize="never" require-scripts="false" hostArchitectures="arm64,x86_64"/>
    <domains enable_localSystem="true"/>
    <choices-outline>
        <line choice="default">
            <line choice="${BUNDLE_ID}"/>
        </line>
    </choices-outline>
    <choice id="default"/>
    <choice id="${BUNDLE_ID}" visible="false">
        <pkg-ref id="${BUNDLE_ID}"/>
    </choice>
    <pkg-ref id="${BUNDLE_ID}" version="${VERSION}" onConclusion="none">CPH-Component.pkg</pkg-ref>
</installer-gui-script>
EOF

rm -f "${DIST_DIR}/CPH-Installer.pkg"
if [[ -n "${PKG_SIGN_IDENTITY}" ]]; then
  productbuild \
    --distribution "${DIST_XML}" \
    --package-path "${PKG_STAGE_DIR}" \
    --sign "${PKG_SIGN_IDENTITY}" \
    "${DIST_DIR}/CPH-Installer.pkg"
else
  productbuild \
    --distribution "${DIST_XML}" \
    --package-path "${PKG_STAGE_DIR}" \
    "${DIST_DIR}/CPH-Installer.pkg"
fi

echo "==> Done! macOS artifacts written to ${DIST_DIR}:"
ls -lh "${DIST_DIR}/CPH.dmg" "${DIST_DIR}/CPH-Installer.pkg"
