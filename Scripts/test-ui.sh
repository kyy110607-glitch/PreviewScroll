#!/bin/bash
# Run with a logged-in macOS desktop. No Preview document or grant is needed.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
tmp=$(mktemp -d build/ui.XXXXXX)
app="$tmp/PreviewScrollUITests.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources"
cp -R Resources/*.lproj "$app/Resources/"
sed 's/app.previewscroll.PreviewScroll/test.previewscroll.PreviewScrollUITests/;s/<string>PreviewScroll<\//<string>PreviewScrollUITests<\//g' Resources/Info.plist > "$app/Info.plist"
xcrun clang -I Sources -fobjc-arc -Wall -Wextra -Werror -framework Cocoa \
    -framework ApplicationServices -framework ServiceManagement \
    Tests/UITests.m Sources/{Access,Setup,FactorControl,PreviewReader}.m -o "$app/MacOS/PreviewScrollUITests"
"$app/MacOS/PreviewScrollUITests" -AppleLanguages '(zh-Hans)'
DARK=1 "$app/MacOS/PreviewScrollUITests" -AppleLanguages '(en)'
