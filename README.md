# Twisty Timer for iOS

Twisty Timer for iOS is an **unofficial**, independent SwiftUI speedcubing timer
port based on the Android app
[Twisty Timer](https://github.com/aricneto/TwistyTimer), by Ariovaldo Neto. It is
not affiliated with, maintained by, or endorsed by the original author. This
repository contains the unofficial iOS port and a reusable Swift core.

## Features

- Touch timer with inspection and solve penalties
- Scrambles and visual previews for 2×2 through 7×7, Skewb, Megaminx,
  Pyraminx, Square-1, and Clock
- Solve history, statistics, charts, and custom categories
- OLL and PLL training
- Import and export of solve data
- Appearance and timer settings

## Scramble status

Scrambles are generated locally by replaceable Swift implementations. They are
intended for practice and **are not a substitute for the current official WCA
scramble program**. In particular, this app's 4×4 generator currently uses
random turns, while TNoodle's 4×4 event generator uses a specialized
random-state solver. Do not use this app to generate competition scrambles.

The generator interfaces in
[`ScrambleGenerating.swift`](TwistyTimerCore/Sources/TwistyTimerCore/Scramblers/ScrambleGenerating.swift)
separate puzzle and trainer generation from the app. They include seeded
random-number-generator entry points to support repeatable tests and future
implementation benchmarking or compatibility work.

- [WCA scrambling regulations](https://www.worldcubeassociation.org/regulations/full/#4b3)
- [Official WCA scramble program](https://www.worldcubeassociation.org/regulations/scrambles/)

## Build and test

### iOS app

Requirements: macOS, Xcode with the iOS 17 SDK or later, and an iOS Simulator
or device.

1. Open `TwistyTimer.xcodeproj` in Xcode.
2. Select the `TwistyTimer` scheme and a simulator or connected device.
3. Build and run.

### Core tests

The core package uses Swift Package Manager and can be tested independently:

```sh
swift test --package-path TwistyTimerCore
```

## Privacy

See [`PRIVACY.md`](PRIVACY.md) for what the app stores locally and how
user-initiated exports and sharing work.

## Project layout

- `TwistyTimerApp/` — SwiftUI app and app state
- `TwistyTimerCore/` — timer state machine, data, statistics, import/export,
  scramble generation, puzzle state, and tests
- `android_reference/` — optional local checkout of the Android upstream
  (ignored by this repository)

## License and attribution

This project is distributed under the **GNU General Public License, version 3
or (at your option) any later version**. See [`LICENSE`](LICENSE) for the full
license text.

The original Android Twisty Timer is copyright © 2016 Ariovaldo Neto and is
licensed under GPL version 3 or later. This iOS port is based on and adapts that
project; its original attribution and license are retained. The Android
upstream is available at [aricneto/TwistyTimer](https://github.com/aricneto/TwistyTimer).

Third-party components and assets may have their own notices and license terms;
retain and follow those notices when redistributing the corresponding material.
