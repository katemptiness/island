# 🏝️ Island

A little **Dynamic Island for macOS**, built with SwiftUI and AppKit.
Hover over the notch to check the calendar or weather, control Apple Music,
or put a file aside while you find somewhere to drop it.

<p align="center">
  <img src="screens/3.png" width="568" alt="Island playing Sadistic by Anya Nami, with the cover art, elapsed and remaining time, and playback controls">
</p>

## Soft Light · 1.3.1

At rest, Island is transparent. As it opens, the sides curve into the top
edge of the display. We call this shape **Tide**. The smoked glass stays
black around the camera and lets the colours of your desktop show through
near the bottom. Move the pointer along the rim and a glint follows it,
fading in place when you leave.

Click a tab or **swipe left or right with two fingers** over the open island.
A single glass lens slides to the selected tab, and the panel changes height
to fit its contents. Each swipe moves one visible tab and stops at either
end. Vertical scrolling still works inside lists.

The lens uses Liquid Glass on macOS 26 or later when built with the macOS 26
SDK or newer. Other builds use a shaded capsule. **Reduce Motion** keeps
the glint still, and **Reduce Transparency** gives the panel a solid backing.

## Inside the island

### 🎵 Music

The cover art sets the tint of the glass. See what's playing and how much
time is left, pause or resume playback, or skip a track. The first time
Island connects to Apple Music, macOS asks for **Automation** permission.

### 📅 Calendar

The week starts on the day you chose in macOS. Today has a circle around it,
and weekends appear in peach. Browse with the arrows and click the month
name to return to the current month.

<p align="center">
  <img src="screens/1.png" width="568" alt="December 2026 calendar with the 17th highlighted and weekends in peach">
</p>

### 🌤️ Weather

Search for a city to see current conditions, what it feels like outside and
a five-day forecast from [Open-Meteo](https://open-meteo.com). Island
remembers your city and tints the glass to match the weather. Use the
refresh button for a fresh reading at any time. No API key is required.

<p align="center">
  <img src="screens/2.png" width="568" alt="Example forecast for Riga with partly cloudy skies, 22 degrees and five days of highs and lows">
</p>

### 🗂️ Files

**Drag a file to the notch** and the shelf opens to catch it. When you
drag it out again, Island folds away so you can see your drop target.

The shelf stores links to your files for the current session. Drag the same
file out as often as you like. You can remove individual links or use
**Clear** to empty the shelf. Quitting Island also empties the shelf.
Your files stay on disk.

<p align="center">
  <img src="screens/4.png" width="568" alt="Files shelf with three sample files, individual remove buttons and a Clear button">
</p>

## Build & run

Island runs on **macOS 14 or later**. On a Mac without a notch, hover at the
top centre of the main display. The Xcode Command Line Tools include the
Swift toolchain you need. Install them with `xcode-select --install` if needed.

From the project directory, choose one of these commands.

```sh
./run.sh          # Build and launch a development copy
./build.sh        # Build the .app bundle only
./install.sh      # Build a release, install it in /Applications and launch it
```

Island lives in the menu bar and has no Dock icon. Open **Settings…** from
its menu to choose visible tabs and how long weather data stays fresh.
Island checks for stale data when you open Weather. Once installed in
`/Applications`, Island also offers **Launch at Login**.

## Development

After building, use Swift 6 or later to run the tests for tab navigation,
swipe gestures, the curved outline and the motion of the glint.

```sh
SDKROOT="$(tail -n 1 .build/sdk-choice)" swift test
```

If Command Line Tools reports a missing `TestingMacros` plugin, point Swift
at the bundled plugin directory.

```sh
SDKROOT="$(tail -n 1 .build/sdk-choice)" swift test \
  -Xswiftc -plugin-path -Xswiftc "$(xcode-select -p)/usr/lib/swift/host/plugins/testing"
```

To regenerate the app icon, run `swift Tools/make-icon.swift`.

## License

MIT — see [LICENSE](LICENSE).

Made by **katemptiness**, **Claude** & **Chatty** 💙
