# PreviewScroll

[简体中文](README.zh-CN.md) · 0.1.0-beta.6 · macOS · [MIT](LICENSE)

**Swipe slowly to read a paragraph. Flick to move through a long PDF in Apple Preview.**

PreviewScroll is a menu bar utility for people who read textbooks, lecture slides and long reports. It leaves macOS scroll settings alone. Open a PDF in Preview, choose **View → Continuous Scroll**, then swipe over the document.

[![Install Beta 6](Docs/Images/get-en.svg)](#install)

[Permissions](#access) · [Performance](#performance) · [Changelog](CHANGELOG.md)

![One simulated flick at 1× and 6×](Docs/Images/scroll.gif)

*The animation runs a synthetic input through the app’s motion curve. Actual distances vary with the gesture, PDF and zoom.*

| Gesture or setting | Behavior |
| --- | --- |
| Slow scroll | Keeps small movements precise. |
| Fast flick | Adds distance up to the selected peak multiplier. The distance threshold grows above 4×. Native momentum may carry you farther. |
| Peak multiplier | Drag the menu bar slider from 1× to 12×. Click − or + for 0.1× steps. Select 4× Default to restore the original feel. |
| 1× | Pauses acceleration. Use the menu to resume at the multiplier you had before clicking Pause or dragging to 1×. |
| Switch to another app | Stops both sampling timers. They resume when Preview returns to the foreground. |

Start at 4×. For longer flicks, try 6× and fine-tune with the buttons. Changes are saved immediately. The peak applies to fast flicks. Through 4× the app stops adding distance at about six estimated pages. At 6×, 8× and 12× the thresholds are about 9, 12 and 18 pages. Native momentum can continue beyond the estimate.

<img src="Docs/Images/factor-en.png" width="300" alt="Menu bar control set to 6×">

<a id="install"></a>

## Get the beta

> **Pre-release candidate.** The local build has an ad-hoc signature and no Apple notarization. Gatekeeper may block it. Review the source and [build locally](#build) if you prefer. Grant access only to a copy you trust.

Once published, look under **Releases → v0.1.0-beta.6 → Assets** on the repository home page. If this tag is missing, use the source build instructions.

The build targets macOS 13 or later and includes both Apple silicon and Intel binaries. The permission examples follow macOS 27.3 on Apple silicon. Beta 6 has local build, simulated motion and bilingual UI coverage. Fresh accounts, older systems, Intel hardware and multiple displays still need hands-on tests.

1. Download `PreviewScroll-0.1.0-beta.6-universal.zip` from **Releases**. Choose a source archive only if you plan to compile the app.
2. Quit any older copy of PreviewScroll. Unzip the download, drag **PreviewScroll.app** to **Applications**, then open it there. Look for a document icon and multiplier in the menu bar.
3. On a fresh install, check the status at the top of the guide. If Preview access is confirmed, skip to the scrolling test. Otherwise, click **Open System Settings** and leave the guide open. Reopen it from the menu bar icon → **Setup & Access…**. In-place upgrades from Beta 5 preserve your multiplier and skip onboarding if already seen.

**If macOS blocks the app**, check where the file came from. This beta is ad-hoc signed and has no Developer ID signature or Apple notarization. Stop if the source is unclear or macOS detects malware. See [Apple’s safe opening guide](https://support.apple.com/en-us/102445) or inspect and build the source yourself.

Before extracting, run this command in your download folder and compare the result with the matching line in the release’s `SHA256SUMS.txt`. This detects file damage but cannot establish who made the app.

```sh
shasum -a 256 PreviewScroll-0.1.0-beta.6-universal.zip
```

<a id="access"></a>

## Allow control of Preview only

**The two + buttons select different apps.** First choose the utility, then choose the app it may control. Each step has a **Copy Path** button. Labels vary by macOS version.

<img src="Docs/Images/setup-en.png" width="480" alt="Setup window with both permission steps and the access duration">

**① Main list + → PreviewScroll.app　→　② Details + → Preview.app　→　③ Choose duration → Done**

| Where to click + | Select | Press ⌘⇧G in the picker, paste this path and press Return |
| --- | --- | --- |
| Main list in System Settings | PreviewScroll.app with the teal icon | `/Applications/PreviewScroll.app` |
| Sheet for PreviewScroll | Apple’s Preview.app | `/System/Applications/Preview.app` |

1. Go to **System Settings → Privacy & Security → System & App Protection Override**. If the current copy of PreviewScroll is already listed, click ⓘ. If its target list is empty, go to step 3. If Preview.app is already a target, go to step 4.
2. Click **+** below the main list, select **PreviewScroll.app** and click **Add**. When asked which apps it can control, click **Choose Apps**. Leave system protections in place for the rest of your Mac.
3. If the new sheet shows an empty list, click the **second +** before clicking Done. Select **Preview.app** and click **Add**. PreviewScroll is greyed out here because you are choosing its target. Authenticate with Touch ID or your password if prompted.
4. Check that Preview.app is the only target. Use the menu beside it to choose how long to allow access.
   - **Ask First** prompts when access is needed. **Allow Until Tomorrow** is temporary, so the prompt may return.
   - **At Any Time** (始终) allows ongoing access to Preview. This covers content and actions in Preview beyond scrolling. You can return here and switch back to **Ask First** at any time.
5. Click **Done**. Look for **1 app** under PreviewScroll and click ⓘ to check the saved target and access setting. If you keep getting temporary prompts, check that setting before adding the app again.

If you only see **Privacy & Security → Accessibility**, add and enable PreviewScroll there. Older systems may grant broader access. Proceed only if you accept that scope. Labels vary by OS version.

## Read the access check

The guide checks about once a second while open and refreshes when you return. Click **Check Again** for an immediate update. Closing the window stops the timer. The check never grants access or moves the page. Temporary access can pass the check. **Check the duration in System Settings.**

| Status | Next step |
| --- | --- |
| Access pending, denied or unavailable | Check the settings above. If you chose Ask First, switch to Preview and respond to macOS. Let the document finish loading. |
| macOS reports access or asks you to open Preview | Open a multipage PDF in Preview to check live access. |
| Access confirmed or document scrollbar found | Try a flick as described below. |
| Scroll adjustment verified | Preview returned the adjusted position. Return to the open guide to see the result while access remains confirmed. |
| Couldn’t adjust the scrollbar | Check access, Continuous Scroll and the multiplier, then try again. |

## Check scrolling and set up login

1. Open a long PDF in Preview. Select **View → Continuous Scroll**. Start near the middle and point at the main page, away from the sidebar and scrollbar.
2. Select **1×** in the menu bar and flick once. Then select **4×** and repeat at a similar speed in the same direction. If prompted, check that PreviewScroll is requesting control of Preview before deciding whether to allow it.
3. Check that you travel farther at 4×. With Preview still in front, open the menu and look for **Scroll adjustments this session**. The count increases only after a matching readback. Switching documents or apps and pausing reset the count.
4. **Launch at Login** is off by default. Enable it in the menu if desired. If macOS requests approval, review it in **General → Login Items**. Quitting stops the app for this session.

<a id="performance"></a>

## Performance

These are **Beta 5** measurements on one Apple silicon Mac. Beta 6 retains the same reader and motion code and has no separate benchmark yet. Both runs used 6× and the same 73-page test document. CPU uses one logical core as 100%. Memory is the mean physical footprint of the utility alone.

| Scenario | Beta 4 CPU | Beta 5 CPU | Beta 5 memory |
| --- | ---: | ---: | ---: |
| Stationary reading, 44 seconds total | 2.55% | 0.42% | 14.85 MiB |
| 24 automated scrolls, about 20.5 seconds | 2.00% | 0.72% | 14.85 MiB |

A separate background sample of about 16 seconds averaged 0.022% CPU on Beta 5. Results depend on the device and input.

<a id="build"></a>

## Build from source

Install Apple's Command Line Tools or Xcode with a macOS SDK supporting ServiceManagement on macOS 13. Use the macOS 27.3 SDK or later for target-specific checks on supported systems. Older SDKs and systems may require bringing Preview to the front to confirm access. Run these commands from the project root.

```sh
bash Scripts/test.sh
bash Scripts/build.sh
```

The app is written to `build/PreviewScroll.app`. The scripts use the macOS toolchain and require no external packages, network access or administrator privileges. Building does not install the app or change login items. Packaging also needs Python 3. To package the beta in `dist/`, run `bash Scripts/package.sh`.

## How it works and what it can access

PreviewScroll checks the focused Preview window and reads the document area's scrollbar, geometry and page count through Accessibility. It estimates speed from consecutive position changes, then writes an adjusted scrollbar value. It reads back that position to avoid accelerating its own output. While Preview is active and acceleration is enabled, a serial worker samples at up to 60 Hz. It checks the window and document again before writing, waits for confirmation and backs off if Preview is busy.

After about half a second without movement, the worker checks for activity at 45 Hz and probes the scrollbar about once every 0.09 seconds. It asks macOS how long it has been since the last scroll in the current session without reading event contents. Recent scrolling or a change in the scrollbar position restores 60 Hz sampling. Pointer and modifier checks run only when the position changes. Input without a system scroll signal can take until the next scrollbar probe to register.

The app does not inspect PDF text, save file paths, install a global scroll hook, upload data or contact a server. It stores the current multiplier, the multiplier before pausing and the first-run flag in local preferences. The adjustment counter is in memory. macOS manages the optional login item separately.

## Known limits

- A continuous PDF with a visible, adjustable document scrollbar works best. Single-page layouts and different versions of Preview may expose different controls. If the sidebar scrolls instead, try hiding it.
- The app infers motion from the scrollbar. A mouse, repeated keyboard navigation or animated jumps may also trigger it. A large jump, reversal, drag or held modifier normally suppresses acceleration.
- Changing the zoom level, mixing page sizes or scrolling near the document ends affects the distance. Page thresholds are estimates.
- **Missing entry after setup?** Reopen the settings pane. Check that you added Preview.app in the second sheet and clicked Done. If only an older copy appears, select the current one in Applications.
- **No acceleration?** Check access, layout and multiplier. Switch away from Preview and back, then relaunch PreviewScroll if needed. After replacing an ad-hoc build, macOS may ask you to grant access again. Avoid running two scrolling utilities together.

## Remove

Turn off **Launch at Login**, quit PreviewScroll, remove its access in **Privacy & Security**, and move the app to the Trash. To clear its saved preferences after quitting, optionally run `defaults delete app.previewscroll.PreviewScroll`.

[Compatibility and tests](TESTING.md) · [Contributing](CONTRIBUTING.md) · [Report a security concern privately](SECURITY.md)
