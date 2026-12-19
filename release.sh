#!/bin/zsh
# Builds build/Stay.dmg: both Mac kinds, Developer ID signed, notarised by Apple.
# Needs:
#   SIGN_IDENTITY   e.g. "Developer ID Application: Your Name (TEAMID)"
#   NOTARY_KEY      path to an App Store Connect API key (.p8)
#   NOTARY_KEY_ID   that key's ID
#   NOTARY_ISSUER   its issuer ID
set -euo pipefail
cd "$(dirname "$0")"
: "${SIGN_IDENTITY:?}" "${NOTARY_KEY:?}" "${NOTARY_KEY_ID:?}" "${NOTARY_ISSUER:?}"

STAY_ARCHS="arm64 x86_64" ./build.sh
codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" build/Stay.app
codesign --verify --strict build/Stay.app

stage=build/dmg
mkdir -p "$stage"
cp -R build/Stay.app "$stage/Stay.app"
ln -s /Applications "$stage/Applications"
hdiutil create -quiet -volname Stay -srcfolder "$stage" -ov -format UDZO build/Stay.dmg
rm -rf "$stage"
codesign --force --timestamp --sign "$SIGN_IDENTITY" build/Stay.dmg

xcrun notarytool submit build/Stay.dmg --key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER" --wait
xcrun stapler staple build/Stay.dmg
echo "Built $PWD/build/Stay.dmg"
