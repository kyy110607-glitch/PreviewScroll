#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export COPYFILE_DISABLE=1
bash Scripts/build.sh
mkdir -p dist
version=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
build=$(plutil -extract CFBundleVersion raw Resources/Info.plist)
name="PreviewScroll-$version-beta.$build"
tmp=$(mktemp -d build/package.XXXXXX)
mkdir -p "$tmp/$name" "$tmp/app"
# The explicit manifest also controls which files go into the app ZIP.
while read -r kind f; do
    [[ "$kind" == source || "$kind" == both ]] && [[ "$f" != /* && "/$f/" != */../* ]] || exit 2
    test -f "$f" && test ! -L "$f" || { echo "Missing file or symlink: $f" >&2; exit 1; }
    mkdir -p "$tmp/$name/$(dirname "$f")"
    cp "$f" "$tmp/$name/$f"
    if [[ "$kind" == both ]]; then
        mkdir -p "$tmp/app/$(dirname "$f")"
        cp "$f" "$tmp/app/$f"
    fi
done < Scripts/manifest.txt
cp -R build/PreviewScroll.app "$tmp/app/"
(cd "$tmp"; zip -q -X -r "$name-source.zip" "$name")
(cd "$tmp/app"; zip -q -X -r "../$name-universal.zip" .)
(cd "$tmp"; shasum -a 256 "$name-source.zip" "$name-universal.zip" > SHA256SUMS.txt)
python3 Scripts/verify-release.py "$tmp"
mv "$tmp/$name-source.zip" "$tmp/$name-universal.zip" "$tmp/SHA256SUMS.txt" dist/
(cd dist; shasum -a 256 -c SHA256SUMS.txt)
echo "Ad-hoc build only. No Developer ID signature or notarization."
