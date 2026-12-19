#!/bin/zsh
# Builds Stay, puts it in /Applications (or $STAY_DEST) and opens it.
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v swiftc >/dev/null; then
  echo "Stay needs Apple's command line tools. Run: xcode-select --install" >&2
  exit 1
fi

./build.sh

dest="${STAY_DEST:-/Applications}"
mkdir -p "$dest"
# Quit a running copy only once the new build exists.
pkill -x Stay 2>/dev/null && sleep 1 || true
rm -rf "$dest/Stay.app"
cp -R build/Stay.app "$dest/Stay.app"
open "$dest/Stay.app"
echo "Stay is in $dest and running. Look for the cup in the menu bar."
