# TrackFlow

[English](README.md) · [Tiếng Việt](docs/vi.md) · [简体中文](docs/zh-Hans.md) · [日本語](docs/ja.md)

A lightweight macOS menu bar app for trackpad gestures. Swipe with three fingers to move between browser tabs, tap with four to toggle full screen, or record a shortcut of your own.

[Download for Apple silicon](https://github.com/vudx6597/TrackFlow/releases/latest) · [Build from source](#build-from-source) · [Report a problem](https://github.com/vudx6597/TrackFlow/issues)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/en-dark.png">
  <img src="docs/en.png" width="640" alt="TrackFlow settings showing three-finger gestures for Safari and Chrome">
</picture>

## Get started

The release targets **Apple silicon and macOS 14 or later**. Tested on macOS 26.7.3 with a built-in MacBook trackpad. External trackpads and other OS versions have not been verified. TrackFlow uses Apple's private MultitouchSupport framework, so a macOS update may affect compatibility.

1. Download the ZIP from [Releases](https://github.com/vudx6597/TrackFlow/releases/latest), extract it and move TrackFlow.app to Applications. The binary is ad hoc signed and **not notarized**. If macOS blocks it, you can inspect and build the source locally instead.
2. Launch TrackFlow. Click the hand in the menu bar to reopen settings. Choose Settings → Language.
3. Try gestures in the preview. No action is sent while the settings window is active. Quit Multitouch if it is running, as TrackFlow pauses actions to prevent duplicates.
4. In **System Settings → Privacy & Security → Accessibility**, allow TrackFlow to send shortcuts and interact with windows. If needed, quit and reopen TrackFlow.
5. Review the defaults below, then switch on **Enable gestures**. Start with two blank tabs in Safari or Chrome. Lift your fingers to trigger the action.

> **Two defaults can quit an entire app.** The target is the app under the pointer, which may differ from the frontmost app. To disable them, choose **Remove rule** for the three-finger downward swipe in All apps and for the four-to-one gesture in Safari / Chrome.

## Default gestures

| Gesture | Safari / Chrome in front | Other apps in front |
|---|---|---|
| Tap the upper-right corner with one finger | New tab | — |
| Three-finger tap | ⌘L | ⌘L |
| Swipe left with three fingers | Next tab | — |
| Swipe right with three fingers | Previous tab | — |
| Swipe down with three fingers | Close tab (⌘W) | **Quit app under pointer** |
| Four-finger tap | Toggle full screen (⌃⌘F) | Toggle full screen (⌃⌘F) |
| Place four fingers, lift three, then swipe down with the remaining finger | **Quit app under pointer** | — |

## Customize

- Choose **Add gesture**, pick **1–5 fingers** and a motion, then **All apps** or **Safari / Chrome**. A browser action overrides the general rule. Use **Disable in browsers** to block the general action in Safari and Chrome. **Remove rule** removes an override and restores any general rule.
- One finger supports a top-right tap. Two to five fingers support taps, holds, swipes, pinch and spread. Hold for at least 0.55 seconds. **Swipe distance** adjusts the movement threshold.
- Select **Custom shortcut** on a row, press **Record** and enter a combination with a modifier. Escape cancels recording. Changes save automatically.
- TrackFlow does not suppress macOS gestures. If both actions run, change one mapping in TrackFlow or in System Settings → Trackpad. **Reset** restores the defaults, clears custom shortcuts and turns off execution.
- When the hand icon remains but gestures stop, use **Reconnect**. If the preview works but shortcuts do not, check Accessibility and the active app. Shortcuts depend on the receiving app and keyboard layout.

## Build from source

Use a Mac with a current Swift toolchain and Xcode Command Line Tools. No package dependencies or developer account are required.

```sh
git clone https://github.com/vudx6597/TrackFlow.git
cd TrackFlow
./build.sh
open TrackFlow.app
```

The default build uses an ad hoc signature. Rebuilding may require granting Accessibility access again. To use your own signing identity, set `TRACKFLOW_SIGN_ID` before building. The default bundle identifier is `io.github.vudx6597.TrackFlow`.

| Command | Purpose |
|---|---|
| `./test.sh` | Input filter, detector, shortcut mappings, rule routing and device reconnect |
| `./test.sh --settings` | Four languages, light and dark appearances, both scopes, five finger counts |
| `./test.sh --stream` | Preview updates and cancellation of stale queued gestures |
| `./replay.sh` | Synthetic 120 Hz samples with actions disabled |

## Privacy and implementation

Gesture recognition and preferences stay on the Mac. No account, analytics or network service is required. The trackpad callback filters ordinary movement before passing samples to the detector. Only changes in finger count and gesture completion reach the interface. The settings window runs in a separate process that exits on close.

When reporting a problem, include the macOS version, trackpad model, gesture, active app and preview result. Please leave private content out of screenshots.

## C gesture engine and resource monitor

`Pad.c` filters input and keeps independent state for up to eight devices. `Detector.c` recognizes taps, holds, directional swipes, pinch, spread, corner taps and the four-to-one gesture. Swift and AppKit handle the menu, settings, app rules and actions. Python is not required to build, run or measure TrackFlow.

```sh
./compare.sh 15              # sample running TrackFlow and Multitouch processes
./compare.sh 30 1234 5678    # or specify the duration and exact PIDs
```

This builds `Tools/compare.c` locally and samples once per second. It never starts or stops the measured apps. CPU usage is relative to one core. Physical footprint and resident memory are reported separately in MiB. The settings window has its own PID. Close it for an idle measurement and compare under the same workload.
