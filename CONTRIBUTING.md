# Contributing · 参与开发

For a scrolling bug, open a bug report with the macOS version, processor, pointing device, layout, multiplier, page count and a short reproduction using a non-private PDF. Use [private reporting](SECURITY.md) for vulnerabilities. English and Chinese are both welcome.

1. Build on macOS with Xcode or Command Line Tools. Run `bash Scripts/test.sh` and `bash Scripts/build.sh`.
2. Run `bash Scripts/test-ui.sh` on a logged-in desktop for UI changes. Update both localizations. To export the native controls and the synthetic comparison after building, use `bash Scripts/screenshots.sh` on the current per-app permission UI.
3. Keep changes scoped to Preview. Describe any new data access. Include regression tests and [manual results](TESTING.md) for motion, focus or permission changes. Document skipped checks and remaining limitations.
4. Submit a focused pull request. Exclude builds, binaries, personal paths, credentials and private PDFs. See [release instructions](Docs/RELEASING.md) for packaging.

欢迎使用中文提交问题和改进建议。请用公开或自制文稿复现，注明设备、系统、手势和倍率。提交改动时同步维护中英文文案，列出已测和未测场景。安全漏洞请按 [安全报告说明](SECURITY.md) 私下反馈。
