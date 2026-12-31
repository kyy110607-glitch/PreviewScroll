#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
xcrun clang -std=c11 -Wall -Wextra -Werror Tests/MotionTests.c -o build/MotionTests
build/MotionTests
xcrun clang -std=c11 -Wall -Wextra -Werror Tests/AccessTests.c -o build/AccessTests
build/AccessTests
xcrun clang -I Sources -fobjc-arc -framework Cocoa -framework ApplicationServices \
    -Wall -Wextra -Wno-unused-parameter -Werror Tests/ReaderTests.m -o build/ReaderTests
build/ReaderTests
plutil -lint Resources/Info.plist Resources/*.lproj/Localizable.strings
for f in Resources/*.lproj/Localizable.strings; do
    diff -u <(grep -hEo 'L\(@"[a-zA-Z]+"\)' Sources/*.m | cut -d'"' -f2 | sort -u) <(cut -d'"' -f2 "$f" | sort)
done
