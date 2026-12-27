> This is an improved fork of [Dev1an/Trackpad-Drummer](https://github.com/Dev1an/Trackpad-Drummer).

# Trackpad MIDI Drum

**Mac trackpad MIDI drum controller**

Trackpad MIDI Drum turns your Mac's trackpad into a MIDI drum pad. Tap the trackpad to play drums in GarageBand or any other app that accepts MIDI input.

<img src="Art/drumpad-window.png" width="640" alt="The Trackpad MIDI Drum window split into 8 pads">

## What's different from the original

- Runs natively on Apple silicon, without Rosetta.
- Offers 3, 4, 6, 8, 12 or 16 pads instead of a fixed 3.
- Lets you assign any General MIDI drum sound (notes 35–81) to each pad.
- Saves pad counts and sounds in five slots.
- Puts the main controls in a bar at the top of the window.
- Shows a picture of the drum on each pad, with adjustable strength and name size.
- Can keep its window on top of other apps, and remembers the window's size and position.
- Sends MIDI by default.
- Has a new name and app icon.

## Installation

You need a Mac with Apple silicon and macOS 12 or later.

1. Download `Trackpad-MIDI-Drum-1.5.zip` from the [latest release](https://github.com/greenoceanplanet/mac-trackpad-midi-drum/releases/latest) and unzip it.
2. Move `Trackpad MIDI Drum.app` to your Applications folder and open it.
3. The app isn't notarized by Apple, so macOS blocks it the first time. Go to **System Settings > Privacy & Security** and click **Open Anyway**.

## Using it with GarageBand

1. Open Trackpad MIDI Drum.
2. In GarageBand, create a **MIDI (Software Instrument)** track and choose a drum kit from the Library.
3. Keep that track selected, switch back to the Trackpad MIDI Drum window and tap the trackpad.

The more of your finger touches the trackpad, the louder the hit.

## Controls

| To | Do this |
|---|---|
| Switch slots | Click 1–5 at the top of the window, or press `⌘1`–`⌘5` |
| Change the number of pads | Click the grid icon |
| Change a pad's sound | Right-click the pad |
| Keep the window on top of other apps | Click the pin icon |
| Lock the mouse while playing | Click the lock icon; press `esc` to unlock |
| Change the name size, or fade or hide the drum pictures | Open the settings |
| Open the settings | Click the gear icon, or press `⌘,` |

Pad counts and sounds are saved to the selected slot right away. The other settings apply to all slots. macOS can read a two-finger tap as a right-click, so lock the mouse while you play.

## Building

You need Xcode and [CocoaPods](https://cocoapods.org).

```sh
pod install
xcodebuild -workspace "Magic Drumpad.xcworkspace" -scheme "Magic Drumpad" \
  -configuration Release -derivedDataPath build -destination 'generic/platform=macOS' \
  ARCHS=arm64 CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= \
  ENABLE_HARDENED_RUNTIME=NO build
```

The app is created at `build/Build/Products/Release/Trackpad MIDI Drum.app`. It is ad hoc signed, which is enough to run it on the Mac that built it.

## License

[MIT License](License). Based on Magic Drumpad by Damiaan Dufaux.

The drum pictures are based on [Qlementine Icons](https://github.com/oclero/qlementine-icons), also under the [MIT License](License-Qlementine-Icons.txt).
