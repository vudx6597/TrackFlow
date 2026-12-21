# TrackFlow

[English](README.md) · [Tiếng Việt](docs/vi.md) · [简体中文](docs/zh-Hans.md) · [日本語](docs/ja.md)

TrackFlow is a small macOS menu bar app that turns trackpad gestures into actions. Swipe with three fingers to switch browser tabs, tap with four to toggle full screen, or give any gesture its own shortcut, for all apps, for browsers or for one app.

[Download for Apple silicon and Intel](https://github.com/vudx6597/TrackFlow/releases/latest) · [Build from source](#build-from-source) · [Report a problem](https://github.com/vudx6597/TrackFlow/issues)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/en-dark.png">
  <img src="docs/en.png" width="640" alt="TrackFlow settings listing the default gestures for browsers and all apps">
</picture>

## Requirements

- macOS 14 or later. Intel builds have not been runtime tested.
- Tested on macOS 26.7.3 with a built-in MacBook trackpad. External trackpads are detected but have not been verified.
- TrackFlow reads touches through Apple's private MultitouchSupport framework, so a macOS update may affect it.

## Get started

1. Download the DMG or ZIP from [Releases](https://github.com/vudx6597/TrackFlow/releases/latest), open it and move TrackFlow.app to Applications. Release builds are self-signed and have not been notarized. If macOS blocks the app, you can [build it yourself](#build-from-source).
2. Open TrackFlow. The hand icon in the menu bar opens the settings. Choose **Settings → Language** to change the language.
3. Quit Multitouch if it is running. TrackFlow pauses actions while it runs so no gesture is handled twice.
4. Choose **Grant Accessibility access**, or go to **System Settings → Privacy & Security → Accessibility**, and turn on TrackFlow. TrackFlow restarts by itself once the permission takes effect.
5. Try a few gestures in the live preview. Nothing is sent while the settings window is in front.
6. Switch on **Enable gestures**, open two tabs in your browser and swipe left or right with three fingers. Actions run when you lift your fingers.

## Default gestures

| Gesture | Browser in front | Other apps in front |
|---|---|---|
| Tap the top-right corner with one finger | New tab | — |
| Three-finger tap | Address bar (⌘L) | — |
| Swipe left with three fingers | Next tab | — |
| Swipe right with three fingers | Previous tab | — |
| Swipe down with three fingers | Close tab (⌘W) | — |
| Four-finger tap | Toggle full screen (⌃⌘F) | Toggle full screen (⌃⌘F) |
| Place four fingers, lift three, then swipe down with the last one | **Quit the app** (after confirmation) | — |

Browsers are Safari, Chrome, Arc, Dia, Brave, Edge, Firefox, Vivaldi, Opera, Orion, Zen and Chromium, including their beta builds.

### Quitting apps safely

The quit action affects only the app in front, and only while the pointer is over its window. A notice with **Cancel** appears for 1.5 seconds first; touching the trackpad also cancels. Terminal, iTerm, Warp, Ghostty, Xcode and VS Code are never quit. Edit that list under **Settings → Never quit**, or turn off the countdown with **Confirm before quitting apps**.

## Customize

- **Add a gesture.** Choose **Add gesture**, then a finger count (1–5), a motion, a scope and an action. One finger supports a top-right tap. Two to five fingers support tap, hold, four swipe directions, pinch and spread. Four fingers also support the four-to-one swipe.
- **Scope.** **All apps**, **Browsers** or one app. Running apps are listed, and **Other app…** picks any app. An app rule wins over a browser rule, which wins over the all-apps rule. **Disable in this app** or **Disable in browsers** blocks the general action there. **Remove rule** deletes a rule.
- **Custom shortcut.** Choose **Custom shortcut**, press **Record** and type a key combination with at least one modifier. Escape cancels.
- **Timing.** Actions run when you lift your fingers. A hold needs at least 0.55 seconds. **Swipe distance** sets how far a swipe must travel.
- **Overlaps with macOS.** TrackFlow does not block system gestures. A rule that macOS also uses, according to your Trackpad settings, shows an orange warning. Change one of the two in TrackFlow or in **System Settings → Trackpad**, or click **Give 3 fingers to TrackFlow** below the rule list. It asks first, then moves the macOS three-finger swipes to four fingers (or turns them off if TrackFlow uses those four-finger swipes), turns off three-finger Look Up, and restarts the Dock. It writes both places macOS keeps these settings, which can disagree. If macOS still reacts, log out and back in.
- **Scrolling during a swipe.** With its own three-finger swipe off, macOS sends a three-finger swipe to apps as scrolling, and browsers turn horizontal scrolling into back and forward. While three or more fingers that a rule uses rest on the trackpad, TrackFlow drops scroll events, including the momentum after you lift. Two-finger scrolling and swiping between pages are unchanged.
- **Notices.** **Show a notice for each action** briefly shows the action and its shortcut at the bottom of the screen.
- **Export and import.** **Export…** saves rules, shortcuts and options as JSON. **Import…** loads such a file; it never switches gestures on by itself.
- **Reset.** **Reset…** restores the default gestures and options, clears custom shortcuts and turns gestures off.

Changes are saved automatically. Upgrading from 1.0 or 1.1 keeps your rules, except two risky old defaults, which are removed even if you set them yourself: quitting the app under the pointer with a three-finger downward swipe, and ⌘L on a three-finger tap outside browsers.

## Troubleshooting

- **Nothing happens.** Check that **Enable gestures** is on and that the line under the preview does not mention a missing permission. If Accessibility is on but actions are still not sent, quit TrackFlow from the menu and open it again.
- **The preview works but an action does not.** Shortcuts depend on the receiving app and keyboard layout. The line under the preview shows what was sent and to which app.
- **Gestures stop.** TrackFlow reconnects by itself when a trackpad is connected or removed and when the Mac wakes. Otherwise choose **Reconnect** in the menu or in Settings.
- **An action runs twice.** Quit Multitouch, or change the overlapping gesture in TrackFlow or in System Settings → Trackpad.

When reporting a problem, choose **Settings → Copy diagnostics** and paste the result into the issue, then describe the gesture, the active app and what the preview showed. The text lists versions, permissions and your rules; remove anything private first.

## Privacy

Everything runs on your Mac. TrackFlow has no account, analytics or network access. The trackpad callback drops ordinary pointer movement before anything else sees it, and when gestures are off and Settings is closed, TrackFlow stops listening to the trackpad entirely. The settings window runs in a separate process that exits when you close it.

## Build from source

You need a current Swift toolchain and the Xcode Command Line Tools. There are no package dependencies and no developer account is needed.

```sh
git clone https://github.com/vudx6597/TrackFlow.git
cd TrackFlow
Tools/make-local-cert.sh   # once: a self-signed identity so rebuilds keep Accessibility access
./build.sh
open TrackFlow.app
```

Without a signing identity the build is ad hoc signed, and macOS asks for Accessibility access again after every rebuild. `Tools/make-local-cert.sh` creates a self-signed "TrackFlow Local Signing" identity in your login keychain; `build.sh` uses it automatically, so permission survives rebuilds. That certificate is trusted only on your Mac.

| Variable | Effect |
|---|---|
| `TRACKFLOW_SIGN_ID` | Signing identity to use instead of the default. A Developer ID also enables the hardened runtime. |
| `TRACKFLOW_NOTARY_PROFILE` | With a Developer ID, notarizes and staples the app and writes `TrackFlow.zip`. Create the profile once with `xcrun notarytool store-credentials`. |
| `TRACKFLOW_VERSION` | Version string. Otherwise a `v*` tag on the current commit is used, otherwise `VERSION`. The build number is the commit count. |
| `TRACKFLOW_BUNDLE_ID` | Bundle identifier. Default: `io.github.vudx6597.TrackFlow`. |

### Tests

| Command | Covers |
|---|---|
| `./test.sh` | Input filter, gesture detector, action table, rule routing, settings migration, import validation, macOS overlap detection, trackpad start and stop |
| `./test.sh --settings` | Layout in four languages and both appearances, every form combination, app rules and translations |
| `./test.sh --stream` | Preview updates and cancellation of stale queued gestures |
| `./test.sh --all` | All of the above |
| `./test.sh --browser` | Real key events in a throwaway Chrome profile; needs Accessibility |
| `./replay.sh` | CPU use for synthetic 120 Hz touch samples, with actions off |

A failing check prints its file and line.

## How it works

| File | Role |
|---|---|
| `Pad.c` | Loads MultitouchSupport, filters frames and keeps state for up to eight trackpads |
| `Detector.c` | Recognizes taps, holds, swipes, pinch, spread, the corner tap and the four-to-one swipe |
| `Rules.swift` | Actions, rule keys, routing, migration, macOS overlap detection and the settings file format |
| `TrackFlow.swift` | Runs actions and applies the safety checks |
| `Panel.swift` | Menu bar app, settings process, device hot-plug and permission handling |
| `Settings.swift` | Settings window |
| `HUD.swift` | Notices and the quit countdown |

Rules are stored with stable IDs such as `web:3-left → tab.next` or `com.apple.TextEdit:2-pinch → custom`, so new actions and languages never change saved settings.

On an M-series MacBook the menu bar process uses about 10 MiB of memory and close to 0% CPU when idle. Handling a continuous three-finger touch costs about 0.3% of one core. To measure on your Mac:

```sh
./compare.sh 15              # sample running TrackFlow and Multitouch processes for 15 s
./compare.sh 30 1234 5678    # or give the duration and exact PIDs
```

This builds `Tools/compare.c` locally and samples once per second. It never starts or stops the apps it measures. CPU is relative to one core; physical footprint and resident memory are reported separately in MiB. The settings window has its own PID, so close it for an idle measurement.

Use `./Tools/package.sh` to build, test and package a committed revision as a universal DMG and ZIP with SHA-256 checksums.
