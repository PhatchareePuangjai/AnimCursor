#!/bin/bash
# Builds build/AnimCursor.app.
#
#   scripts/build-app.sh             ad-hoc signed, for this Mac
#   SIGN_IDENTITY="Developer ID Application: …" scripts/build-app.sh
#
# UNIVERSAL=1 builds for Apple silicon and Intel.
set -euo pipefail
cd "$(dirname "$0")/.."

identity="${SIGN_IDENTITY:--}"
version="$(cat VERSION)"
app="build/AnimCursor.app"

flags=(-c release --product AnimCursor)
[[ "${UNIVERSAL:-0}" == 1 ]] && flags+=(--arch arm64 --arch x86_64)
swift build "${flags[@]}"
bin="$(swift build "${flags[@]}" --show-bin-path)"
sparkle="$(find .build/artifacts -type d -path '*macos-arm64_x86_64/Sparkle.framework' | head -1)"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Frameworks" "$app/Contents/Resources"
cp "$bin/AnimCursor" "$app/Contents/MacOS/"
cp Support/AppIcon.icns LICENSE "$app/Contents/Resources/"
ditto "$sparkle" "$app/Contents/Frameworks/Sparkle.framework"

plist="$app/Contents/Info.plist"
cp Support/Info.plist "$plist"
plutil -replace CFBundleShortVersionString -string "$version" "$plist"
plutil -replace CFBundleVersion -string "${BUILD_NUMBER:-$(git rev-list --count HEAD 2>/dev/null || echo 1)}" "$plist"
# Without a key the app leaves updates out, so local builds never replace themselves.
if [[ -s Support/sparkle-public-key.txt ]]; then
  plutil -insert SUPublicEDKey -string "$(cat Support/sparkle-public-key.txt)" "$plist"
fi

sign=(codesign --force --sign "$identity")
[[ "$identity" != "-" ]] && sign+=(--options runtime --timestamp)
framework="$app/Contents/Frameworks/Sparkle.framework"
# Nested code first: a signature covers what is inside it.
"${sign[@]}" "$framework/Versions/B/XPCServices/Installer.xpc"
"${sign[@]}" --preserve-metadata=entitlements "$framework/Versions/B/XPCServices/Downloader.xpc"
"${sign[@]}" "$framework/Versions/B/Autoupdate"
"${sign[@]}" "$framework/Versions/B/Updater.app"
"${sign[@]}" "$framework"
"${sign[@]}" "$app"
codesign --verify --deep --strict "$app"
echo "Built $app ($version)"
