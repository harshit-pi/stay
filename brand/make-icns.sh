#!/bin/zsh
# Builds brand/Stay.icns from brand/app-icon-1024.png.
set -euo pipefail
cd "$(dirname "$0")"

set=$(mktemp -d)/Stay.iconset
mkdir -p "$set"
for s in 16 32 128 256 512; do
  sips -z $s $s app-icon-1024.png --out "$set/icon_${s}x${s}.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) app-icon-1024.png --out "$set/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$set" -o Stay.icns
rm -rf "$(dirname "$set")"
echo "Wrote $PWD/Stay.icns"
