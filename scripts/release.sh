#!/bin/bash
# Builds, signs and notarizes build/release/AnimCursor-<version>.dmg and its appcast.
# It uploads the app to Apple for notarization. It does not publish anything.
# One-time setup is in docs/RELEASING.md.
set -euo pipefail
cd "$(dirname "$0")/.."

: "${SIGN_IDENTITY:?Set SIGN_IDENTITY to your Developer ID Application identity}"
profile="${NOTARY_PROFILE:-AnimCursor}"
version="$(cat VERSION)"
out="build/release"
dmg="$out/AnimCursor-$version.dmg"

[[ -s Support/sparkle-public-key.txt ]] || { echo "Support/sparkle-public-key.txt is missing. See docs/RELEASING.md." >&2; exit 1; }
[[ -z "$(git status --porcelain)" ]] || { echo "Commit your changes first." >&2; exit 1; }

UNIVERSAL=1 scripts/build-app.sh

rm -rf "$out" build/dmg
mkdir -p "$out" build/dmg

# The app gets its own ticket, so the first launch works offline once it leaves the disk image.
ditto -c -k --keepParent build/AnimCursor.app build/AnimCursor.zip
xcrun notarytool submit build/AnimCursor.zip --keychain-profile "$profile" --wait
xcrun stapler staple build/AnimCursor.app
rm build/AnimCursor.zip

ditto build/AnimCursor.app build/dmg/AnimCursor.app
ln -s /Applications build/dmg/Applications
hdiutil create -volname AnimCursor -srcfolder build/dmg -format UDZO -ov "$dmg"
codesign --sign "$SIGN_IDENTITY" --timestamp "$dmg"

xcrun notarytool submit "$dmg" --keychain-profile "$profile" --wait
xcrun stapler staple "$dmg"
spctl --assess --type open --context context:primary-signature --verbose "$dmg"

.build/artifacts/sparkle/Sparkle/bin/generate_appcast \
  --download-url-prefix "https://github.com/noomz/AnimCursor/releases/download/v$version/" "$out"
echo "Ready to publish: $dmg and $out/appcast.xml"
