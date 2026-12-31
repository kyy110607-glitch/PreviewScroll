#!/bin/bash
# Capture only our own AppKit views. No desktop capture or AX authorization.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build Docs/Images
dir=$(mktemp -d build/screenshots.XXXXXX)
app="$dir/PreviewScrollDocs.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources"
sed 's/app.previewscroll.PreviewScroll/test.previewscroll.PreviewScrollDocs/;s/<string>PreviewScroll<\//<string>PreviewScrollDocs<\//g' Resources/Info.plist > "$app/Info.plist"
cp -R Resources/*.lproj "$app/Resources/"
cp build/PreviewScroll.app/Contents/Resources/PreviewScroll.icns "$app/Resources/PreviewScrollDocs.icns"
xcrun clang -I Sources -fobjc-arc -Wall -Wextra -Werror -framework Cocoa \
    -framework ApplicationServices Scripts/Screenshots.m Sources/{Setup,FactorControl,PreviewReader}.m -o "$app/MacOS/PreviewScrollDocs"
for lang in en zh-Hans; do
    "$app/MacOS/PreviewScrollDocs" -AppleLanguages "($lang)" -localeTag "$lang"
done
xcrun clang -I Sources -fobjc-arc -Wall -Wextra -Werror -framework Cocoa -framework ImageIO Scripts/Demo.m -o "$dir/demo"
"$dir/demo"
