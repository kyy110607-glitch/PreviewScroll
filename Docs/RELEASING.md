# Release procedure · 发布流程

## Local candidate

Run from the repository root on a Mac with Apple command line tools and Python 3. Keep the same bundle ID across upgrades. The short version and beta number come from `Resources/Info.plist`. Update the two READMEs, release notes and changelog when changing them.

```sh
bash Scripts/package.sh
bash Scripts/test-ui.sh
python3 Scripts/verify-release.py
python3 Tests/PackageTests.py
(cd dist && shasum -a 256 -c SHA256SUMS.txt)
```

The UI tests need a logged-in desktop. Packaging runs the noninteractive tests, builds both slices, checks the allowlist and hashes and creates a source archive plus a locally signed app archive. Review the manifest and the actual files before publishing. Scanning common path and credential patterns cannot prove a file is safe.

Unpack the source archive into a new directory and rerun the build there. Compare the reviewed source with the tag. Check the app after extracting the ZIP. On a Mac with `syspolicy_check`, use `syspolicy_check distribution PreviewScroll.app` and `spctl --assess -vv --type execute PreviewScroll.app`. Expect rejection for an ad-hoc package. Complete the [manual checks](../TESTING.md) and record any gaps.

## Optional Developer ID release

A maintainer needs a valid Developer ID Application certificate and private key, a notarytool Keychain profile and authorization to submit the app to Apple. Keep credentials out of this repository. Check [Apple’s notarization guide](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) before distributing.

Set `PS_SIGN_IDENTITY` to the full signing identity and `PS_NOTARY_PROFILE` to the profile name in your shell. Only when ready to send a build to Apple, run `bash Scripts/notarize.sh --submit`. This rebuilds a temporary copy with hardened runtime, timestamps the signature, waits for acceptance, staples the ticket and checks the re-extracted archive. It writes to a new directory under `dist/notarized/` after verification. It never publishes to GitHub.

Use only the verified notarized ZIP and its matching checksum for this channel. Include the MIT license. Update the download name and signing statements in both READMEs and release notes before tagging a signed release. Recheck permission retention and login behavior using the signed artifact.

## GitHub pre-release

1. Use a dedicated repository containing only the reviewed source tree, including the hidden `.github` directory. Keep the parent workspace, builds, backups, local logs and signing files private.
2. Enable private vulnerability reporting or add a verified private contact. Confirm the workflow results on both runners. Neither workflow runs a signing service or publishes anything.
3. Draft a pre-release at the reviewed commit. For this candidate use `v0.1.0-beta.6`. Adapt [the release notes](RELEASE-NOTES.md) for the chosen channel and replace relative document links in the release body with actual links to the tagged files.
4. For an ad-hoc release clearly state that Gatekeeper may reject the app. Prefer a source-only preview if users need a trusted installer. Attach only the reviewed artifacts and matching checksums. GitHub's generated source downloads differ from the packaged ZIP.
5. Verify the published links from a separate account and repeat the fresh-download check. Keep the release marked as a pre-release while compatibility testing is incomplete.

中文提示：只上传审核过的源码目录。发布时标记为预发布，区分临时签名和已公证版本。脚本不会替你创建仓库或发布。苹果公证命令会向 Apple 发送构建产物，请在具备证书、钥匙串配置并确认提交后使用。
