#!/bin/bash
# Rule 49: one runner and one Xcode, chosen explicitly. Never macos-latest.
# The runner image names Xcode "Xcode_<version>.app"; the fallback picks the newest
# Xcode 26 on the image so a runner that ships 26.7 does not break the build.
set -euo pipefail

WANT="${XCODE_VERSION:-26.6}"
PREFERRED="/Applications/Xcode_${WANT}.app"

if [ -d "$PREFERRED" ]; then
  CHOSEN="$PREFERRED"
else
  echo "Xcode ${WANT} is not on this runner; picking the newest Xcode 26 instead."
  CHOSEN="$(ls -d /Applications/Xcode_26*.app 2>/dev/null | sort -V | tail -1 || true)"
fi

if [ -z "${CHOSEN:-}" ] || [ ! -d "$CHOSEN" ]; then
  echo "No Xcode 26 found on this runner. Installed:"
  ls -d /Applications/Xcode*.app 2>/dev/null || true
  exit 1
fi

sudo xcode-select -s "$CHOSEN"
echo "Using $CHOSEN"
xcodebuild -version
