# Beta checklist

Run `bash Scripts/test.sh` for motion, lifecycle conditions, access states and scroll readback, then `bash Scripts/build.sh` to verify both executable slices and the ad-hoc signature. A successful build does not test the GUI or permissions.

Run `bash Scripts/test-ui.sh` from a logged-in macOS desktop for isolated AppKit checks in English and Simplified Chinese. The reader tests in `Scripts/test.sh` use a simulated AX tree, delayed writes, blocked calls and a controlled clock. A real document is still needed to judge scrolling feel.

## Coverage for Beta 6

| Area | Available evidence | Remaining work |
| --- | --- | --- |
| Local Apple silicon, macOS 27.3 | Native build, simulated AX tree and clock, English and Chinese AppKit tests | Fresh download, login and real gestures on Beta 6 |
| Intel and older macOS | Universal executable, x86_64 motion, access and reader tests passed under Rosetta, native CI jobs configured | Review CI results and test actual Preview windows on Intel and on macOS 13 |
| Performance and feel | Beta 5 compared with Beta 4 on a 73-page document at 6× | Measure the new artifact separately before quoting Beta 6 figures |
| Distribution | ZIP integrity, checksums and ad-hoc signing | Developer ID, notarization, Gatekeeper and clean-account download |

Record a separate result for each combination of OS build, CPU, device and layout. Mark each case pass, fail or untested. Include version, display count, multiplier, zoom, estimated page count, observed behavior and reproduction steps. Do not share private PDFs. Use the same non-private test document throughout.

| Device or condition | Check in Preview |
| --- | --- |
| Built-in trackpad, Magic Mouse, wheel mouse | Wait 15 seconds, flick, read slowly, then reverse. Compare 1×, 4× and 6×. |
| Two displays including a display above the primary | Move the window, then the pointer. Verify the other window stays still. |
| 500+ pages, scanned pages, mixed sizes, sidebar | Switch tabs and zoom while moving. Check the original scrollbar is left alone. |
| Sleep, screen lock, app switch, login | Check no background movement and verify the first scroll on return. |
| Clean account and upgrade from Beta 5 | Test the downloaded ZIP with normal security settings. Check 6× survives upgrade and verify permission status. |

## Manual checks before a public release

- [ ] At 6× leave the pointer over the document for 15 seconds. Flick, stop, then try a light movement and a reversal. Repeat after a tab change and when returning from another app.
- [ ] Measure per-process CPU time, physical footprint and wakeups separately for background, stationary reading and movement. Verify the idle cadence releases immediately on a trackpad gesture. Test inputs without a system scroll signal separately.

- [ ] Compare Beta 5 and Beta 6 at 6× with the same PDF and zoom. Try a slow scroll, a flick with natural momentum, an abrupt switch to precision reading and an immediate reversal.
- [ ] Switch between tabs and overlapping windows while the old document is still moving. Confirm no extra distance is added to the old scrollbar.
- [ ] While opening a large PDF, verify that the menu responds and recovery does not replay the last movement.
- [ ] Drag to 1× from 6×. Resume and confirm 6× is restored. Confirm the setting survives relaunch.

- [ ] Upgrade from Beta 5 with a saved 2.5× setting. Confirm the value is retained. Check access without resetting privacy permissions.
- [ ] Drag to a fractional value, step up and down by 0.1× without reopening the menu, pause, resume, relaunch and verify persistence. Test both endpoints and the 4× default.
- [ ] Compare the same long document at 4×, 6× and 12×. Test slow reading, flicks in both directions and changes near the edges. The displayed threshold limits the added movement only.

- [ ] On a clean account, check initial guidance in English and Simplified Chinese, including the option to defer permission.
- [ ] Follow both README guides on a clean account. Use the first + for PreviewScroll and the second + for Preview. Check that the utility is disabled in the target picker.
- [ ] Save only Preview. Reopen the details and check the target and duration. Test Ask First with temporary access, then At Any Time, revocation and re-granting.
- [ ] Verify each Copy Path button in its own picker. Close and reopen Setup & Access, then try Check Again. Check that the setup timer stops on close.
- [ ] Leave the guide open while granting, revoking and restoring access. Test with Preview closed, open with no PDF, then showing a continuous PDF. Check that no access duration is inferred.
- [ ] Try a fast flick at 4×. Confirm the result persists when returning to the open guide, clears on denial and never appears for a paused or unreadable scrollbar alone.
- [ ] Check what happens if the user closes the second sheet with an empty list. Repeat with a previous build installed.
- [ ] In a long continuous PDF, compare 1× and 4×. Check precision at low speed and use a brisk swipe to check acceleration. Try a scanned book and a mixed-size PDF.
- [ ] Check direction changes, the first and last page, the outline, zoom, document switching, and a second display.
- [ ] Switch to a different PDF app. Confirm its scrolling remains unchanged and PreviewScroll idles. Return to Preview and try the first swipe.
- [ ] Check sleep, wake, logout and login. Enable and disable Launch at Login and verify the actual result after each login.
- [ ] Verify removal, replacement and duplicate launch behavior. Check Gatekeeper on a downloaded release.
- [ ] Repeat on another Apple silicon Mac, an Intel Mac and the oldest macOS version to be advertised.

For a bug report, include OS version, processor, layout, approximate page count, multiplier and steps. Avoid attaching private documents.
