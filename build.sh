#!/bin/zsh
# Builds build/Stay.app for this Mac. Run from anywhere.
# STAY_ARCHS="arm64 x86_64" builds for both kinds of Mac.
set -euo pipefail
cd "$(dirname "$0")"

app=build/Stay.app
rm -rf build
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/Info.plist"
cp brand/Stay.icns "$app/Contents/Resources/Stay.icns"

slices=()
for arch in ${=STAY_ARCHS:-$(uname -m)}; do
  swiftc -O -swift-version 5 -target "$arch-apple-macos13.0" Sources/*.swift -o "build/Stay-$arch"
  slices+=("build/Stay-$arch")
done
lipo -create "${slices[@]}" -output "$app/Contents/MacOS/Stay"
rm "${slices[@]}"

codesign --force --sign - "$app"
echo "Built $PWD/$app"
