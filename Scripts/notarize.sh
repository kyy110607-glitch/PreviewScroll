#!/bin/bash
# Explicit maintainer-only action. Neither package.sh nor CI calls this.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "${1:-}" != --submit || $# != 1 ]]; then
    echo "Usage: bash Scripts/notarize.sh --submit (see Docs/RELEASING.md)" >&2
    exit 2
fi
: "${PS_SIGN_IDENTITY:?Set the full Developer ID Application identity}"
: "${PS_NOTARY_PROFILE:?Set the name of a notarytool Keychain profile}"
[[ "$PS_SIGN_IDENTITY" == "Developer ID Application: "* ]] || exit 2
security find-identity -v -p codesigning | grep -F "\"$PS_SIGN_IDENTITY\"" >/dev/null || {
    echo "Cannot find that signing identity" >&2
    exit 2
}
for t in notarytool stapler; do xcrun --find "$t" >/dev/null; done
bash Scripts/build.sh
stage=$(mktemp -d build/notary.XXXXXX)
app="$stage/PreviewScroll.app"
ditto build/PreviewScroll.app "$app"
codesign --force --sign "$PS_SIGN_IDENTITY" --options runtime --timestamp "$app"
codesign --verify --strict --all-architectures "$app"
ditto -c -k --keepParent "$app" "$stage/submission.zip"
xcrun notarytool submit "$stage/submission.zip" --keychain-profile "$PS_NOTARY_PROFILE" \
    --wait --timeout 30m --output-format json > "$stage/result.json"
test "$(plutil -extract status raw "$stage/result.json")" = Accepted || {
    echo "Not accepted. Check $stage/result.json" >&2
    exit 1
}
xcrun stapler staple "$app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
build=$(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist")
file="PreviewScroll-$version-beta.$build-notarized.zip"
mkdir -p "$stage/distribution"
ditto "$app" "$stage/distribution/PreviewScroll.app"
cp LICENSE "$stage/distribution/"
ditto -c -k "$stage/distribution" "$stage/$file"
ditto -x -k "$stage/$file" "$stage/check"
check="$stage/check/PreviewScroll.app"
codesign --verify --strict --all-architectures "$check"
xcrun stapler validate "$check"
spctl --assess -vv --type execute "$check"
if command -v syspolicy_check >/dev/null; then syspolicy_check distribution "$check"; fi
(cd "$stage"; shasum -a 256 "$file" > SHA256SUMS.txt)
mkdir -p dist/notarized
out=$(mktemp -d dist/notarized/verified.XXXXXX)
mv "$stage/$file" "$stage/SHA256SUMS.txt" "$out/"
echo "Verified archive and checksum in $out"
