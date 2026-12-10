# SELPHY CP1500 Print

**Better colour from your Canon SELPHY CP1500, straight from your Mac.**

The SELPHY reads every photo as plain sRGB and applies its own fixed colour processing: skies,
greens and skin tones come out different from what you see on screen. SELPHY CP1500 Print uses
the printer's own ICC profile, measured by Farbenwerk, to pre-correct each photo for that
processing, shows you on screen what the print will look like, and sends it to the printer
at the printer's native 300 dpi, without rescaling or converting it again.

[**Download the latest version**](https://github.com/mik12358/selphyC1500print/releases) ·
[User guide](Documentation/USER_GUIDE.md)

<a href="https://buymeacoffee.com/mich12358"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy me a coffee" height="50"></a>

The app is free. If it gives you better prints, a coffee helps keep it going. ☕

![The main window: the predicted print of a landscape without correction (left) and with correction (right)](Documentation/images/main-window.png)

## What you get

- **Colours closer to your photo.** Each photo is converted from its own profile (sRGB,
  Display P3, Adobe RGB, ProPhoto…) through the CP1500's Farbenwerk profile, at 16 bits per
  channel. The profile is included in the app: there is nothing to set up.
- **See the print before you print.** A soft proof shows the expected print without and with
  the correction, side by side or full screen, on a neutral grey; maps show where the colours still
  differ, which shadows the printer cannot reach and which colours it makes duller.
- **Sharp, undistorted prints.** Each sheet is sent as the printer's own 300 dpi raster. A photo is
  resized at most once, and its proportions never change.
- **Photos from other apps and from the iPhone.** Send them from the Share menu of Photos, the
  Finder, Preview or Safari, open them with the app from the Finder, or let the photos you AirDrop
  from the iPhone join the list by themselves (Settings > Files > AirDrop).
- **One, two or four photos per sheet.** Drag them to the place you want; empty places stay white.
- **Your originals stay untouched.** The app only reads them and writes corrected copies, which
  you can also save as PNG or JPEG.
- **Check it on your own printer.** The *Print validation assistant* prints a test chart and photos
  in a blind order, measures the prints from scanner scans and tells you which settings give the
  most faithful prints.

![Full-screen comparison of a portrait: without correction on the left, with correction on the right](Documentation/images/full-screen-compare.png)

| Photos on the sheets | Statistics of the colour deviation |
|---|---|
| ![Three photos arranged two per sheet](Documentation/images/sheets.png) | ![Statistics window with the colour deviation of every photo](Documentation/images/statistics.png) |

*Screenshots made by the automated tests in the dark theme, with the test pictures of the validation
assistant: "Tuscan Landscape 6" by Martin Falbisoner (CC BY-SA), "Mother Nature, Summer" by Autumn
Goodman (CC0) and a copyright-free portrait among leaves (details and licences in `Packaging/TestPhotos/CREDITS.md`).*

## Get started

1. **Download** `SELPHY-CP1500-Print-<version>-macOS.zip` from
   [Releases](https://github.com/mik12358/selphyC1500print/releases) and unzip it. The app needs
   **macOS 27** or later. It is free, signed ad hoc and not notarised, so the first time
   right-click it and choose **Open**.
2. **Add the printer** in System Settings > Printers & Scanners. It prints through AirPrint over
   USB or Wi-Fi, with no Canon driver. On the printer, switch **Image Optimize** off
   (Setup > Print settings): it would correct the colours a second time.
3. **Add your photos**, check the preview, then **Generate corrected copies** (⌘R) and
   **Print…** (⌘P).

The interface is in English or Italian (Settings > General > Language). Everything is explained
step by step in the [user guide](Documentation/USER_GUIDE.md).

## Good to know

- **Checked on real prints.** Corrected and uncorrected prints were measured with a scanner: the
  correction brings the colours closer to the photo. The preview remains the profile's prediction,
  not a print proof. The evidence is in the [roadmap](Documentation/ROADMAP.md) (track P).
- For the best results, give the app the photo as it leaves your editor (16 bits, profile
  embedded), judge colours on a calibrated display, and print from the app rather than from
  the saved copies. More tips in [How it works](Documentation/HOW_IT_WORKS.md).
- Nothing about you or your photos is sent over the network. Once a day the app asks GitHub
  whether a new version is out (you can turn it off in Settings > General); if there is one it
  shows what changed and downloads the new zip when you ask. Nothing is installed by itself.

## ☕ Support the project

SELPHY CP1500 Print is free, with no ads and no subscriptions. If it gives you better prints and
you would like to support its development, **[buy me a coffee](https://buymeacoffee.com/mich12358)**.
Thank you!

<a href="https://buymeacoffee.com/mich12358"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy me a coffee" height="50"></a>

## Credits

- **ICC profile provided by https://www.farbenwerk.com.** The Farbenwerk profile of the SELPHY
  CP1500 (`ICC-Profile165-CP1500c.icc`) is included in the app and in this repository with
  Farbenwerk's written permission, for as long as the app is free and not offered commercially. A
  fork that wants to sell the app needs its own agreement with Farbenwerk.
- Colour engine: [LittleCMS](https://www.littlecms.com) 2.20 (MIT), vendored in `Sources/CLittleCMS`.
- Test pictures of the validation assistant: see `Packaging/TestPhotos/CREDITS.md`.

## For developers

A native SwiftUI app (Swift 6), with a portable colour core in C on LittleCMS that also builds and
is tested on Linux.

```sh
swift build && swift run
SELPHY_TEST_PRINTER_PROFILE="$PWD/ICC-Profile165-CP1500c.icc" swift test
scripts/make-app.sh     # sandboxed, ad-hoc signed .app
```

Building needs Xcode 27.2 (Swift 6.4). For the colour pipeline, the tests, the build and the
files the app writes, see [How it works](Documentation/HOW_IT_WORKS.md). Releases are described
in [RELEASE.md](Documentation/RELEASE.md), and the history is in [CHANGELOG.md](CHANGELOG.md).
