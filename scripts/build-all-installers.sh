#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="${ROOT_DIR}/dist"

chmod +x "${ROOT_DIR}/scripts/build-macos-installer.sh" "${ROOT_DIR}/scripts/build-ipados-installer.sh"

echo "=================================================="
echo "  CPH — Building macOS & iPadOS Installers"
echo "=================================================="

"${ROOT_DIR}/scripts/build-macos-installer.sh"

if xcodebuild -version >/dev/null 2>&1; then
  "${ROOT_DIR}/scripts/build-ipados-installer.sh"
else
  echo ""
  echo "Note: Skipping local iPadOS .ipa build because full Xcode (iPhoneOS.sdk) is not installed on this Mac."
  echo "      Run ./scripts/build-ipados-installer.sh on a Mac with Xcode, or trigger GitHub Actions CI."
fi

echo ""
echo "==> Generating SHA-256 checksums..."
(
  cd "${DIST_DIR}"
  shasum -a 256 CPH.dmg CPH-Installer.pkg $( [[ -f CPH-iPadOS.ipa ]] && echo CPH-iPadOS.ipa ) > SHA256SUMS.txt
  cat SHA256SUMS.txt
)
