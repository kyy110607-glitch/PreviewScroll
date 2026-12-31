#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash Scripts/test.sh
mkdir -p build/Icon.iconset
xcrun clang -fobjc-arc -framework Cocoa Scripts/Icon.m -o build/icon
build/icon
stage=$(mktemp -d build/stage.XXXXXX)
app="$stage/PreviewScroll.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Resources/Info.plist "$app/Contents/"
cp -R Resources/*.lproj "$app/Contents/Resources/"
iconutil -c icns build/Icon.iconset -o "$app/Contents/Resources/PreviewScroll.icns"
xcrun clang -arch arm64 -arch x86_64 -mmacosx-version-min=13.0 -O2 -fobjc-arc -Wall -Wextra \
  -framework Cocoa -framework ServiceManagement -framework ApplicationServices \
  Sources/main.m Sources/FactorControl.m Sources/PreviewReader.m Sources/Access.m Sources/Setup.m -o "$app/Contents/MacOS/PreviewScroll"
xcrun lipo "$app/Contents/MacOS/PreviewScroll" -verify_arch arm64
xcrun lipo "$app/Contents/MacOS/PreviewScroll" -verify_arch x86_64
codesign --force --sign - "$app"
codesign --verify --strict --all-architectures "$app"
if [[ -e build/PreviewScroll.app ]]; then
    mv build/PreviewScroll.app "$stage/previous.app"
fi
mv "$app" build/
echo "Built build/PreviewScroll.app"
