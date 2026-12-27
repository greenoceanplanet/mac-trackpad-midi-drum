> This is an improved fork of [Dev1an/Trackpad-Drummer](https://github.com/Dev1an/Trackpad-Drummer).

# Magic Drumpad

Magic Drumpad turns your Mac's trackpad into a MIDI drum pad. Tap the trackpad to play drums in GarageBand or any other app that accepts MIDI input.

<img src="Art/drumpad-window.png" width="640" alt="The Magic Drumpad window split into 8 pads">

## What's different from the original

- Runs natively on Apple silicon, without Rosetta.
- Offers 3, 4, 6, 8, 12 or 16 pads instead of a fixed 3.
- Lets you assign any General MIDI drum sound (notes 35–81) to each pad.
- Saves pad counts and sounds in five slots.
- Puts the main controls in a bar at the top of the window.
- Sends MIDI by default.
- Has a new app icon.

## Installation

You need a Mac with Apple silicon and macOS 12 or later.

1. Download `Magic-Drumpad-1.3.zip` from the [latest release](https://github.com/greenoceanplanet/Trackpad-Drummer/releases/latest) and unzip it.
2. Move `Magic Drumpad.app` to your Applications folder and open it.
3. The app isn't notarized by Apple, so macOS blocks it the first time. Go to **System Settings > Privacy & Security** and click **Open Anyway**.

## Using it with GarageBand

1. Open Magic Drumpad.
2. In GarageBand, create a **MIDI (Software Instrument)** track and choose a drum kit from the Library.
3. Keep that track selected, switch back to the Magic Drumpad window and tap the trackpad.

The more of your finger touches the trackpad, the louder the hit.

## Controls

| To | Do this |
|---|---|
| Switch slots | Click 1–5 at the top of the window, or press `⌘1`–`⌘5` |
| Change the number of pads | Click the grid icon |
| Change a pad's sound | Right-click the pad |
| Lock the mouse while playing | Click the lock icon; press `esc` to unlock |
| Open the settings | Click the gear icon, or press `⌘,` |

Changes are saved to the selected slot right away. macOS can read a two-finger tap as a right-click, so lock the mouse while you play.

## Building

You need Xcode and [CocoaPods](https://cocoapods.org).

```sh
pod install
xcodebuild -workspace "Magic Drumpad.xcworkspace" -scheme "Magic Drumpad" \
  -configuration Release -derivedDataPath build -destination 'generic/platform=macOS' \
  ARCHS=arm64 CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= \
  ENABLE_HARDENED_RUNTIME=NO build
```

The app is created at `build/Build/Products/Release/Magic Drumpad.app`. It is ad hoc signed, which is enough to run it on the Mac that built it.

## License

[MIT License](License). Magic Drumpad was originally created by Damiaan Dufaux.
