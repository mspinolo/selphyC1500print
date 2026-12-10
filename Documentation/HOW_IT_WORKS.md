# SELPHY CP1500 Print — how it works

The details behind the [README](../README.md): what the app does to the colours and to the size of
each photo, what you can do for the best prints, the files it writes, and how it is tested and built.
For a step-by-step guide to the app, see [USER_GUIDE.md](USER_GUIDE.md).

## The best quality: what the app does, and what you can do

### Colour

What the app does:

- Each photo is converted from its own embedded profile (sRGB when there is none) to the printer profile, at 16 bits per channel. Wide-gamut profiles (Adobe RGB, Display P3, ProPhoto RGB, linear RGB) are honoured, not reduced to sRGB first; greyscale and CMYK photos are converted; the EXIF orientation is applied.
- Rendering intent: **Perceptual** (default), **Relative colorimetric** or **Saturation**. Black point compensation follows the ICC rules (always on for Perceptual and Saturation with a v4 profile, as the specification requires; a choice for Relative colorimetric).
- The copies are written as 8-bit files, which is what the printer receives: PNG, lossless (default), or JPEG. They are tagged sRGB, because the SELPHY's fixed processing reads every file as sRGB.
- The preview is a soft proof from the printer profile's model and your display's profile, with *Simulate paper white* and *Monitor black* available. A middle grey (L* 50) surrounds the photo in every theme (an option, on by default), and the full-screen view shows it at full resolution on the same grey.

What you can do:

- Give the app the photo as it leaves your editor, at 16 bits with its profile embedded, rather than converted to 8-bit sRGB first: the colours outside sRGB that the printer can still reach are kept.
- Judge colours on a calibrated display, in the neutral grey theme or in the full-screen view: a white or dark interface around the photo changes how its colours look.
- Compare the intents in the Statistics window on your own photos: Relative colorimetric keeps the colours the printer can reach more exactly; Perceptual compresses the ones it cannot more gently.
- Keep Image Optimize off on the printer, and leave scaling and every colour option off in the print dialog.

### Scaling

What the app does:

- The corrected copies keep the full resolution of the photo: the image is scaled once only, when printing.
- The SELPHY prints at 300 dpi only. The app makes each sheet into the printer's own raster (1181 × 1748 dots for the borderless Postcard, 100 × 148 mm; fewer with a border), so macOS has nothing left to scale or convert.
- A photo is resampled only when its size differs from its place on the sheet: once, with Lanczos in linear light, so that fine detail is not darkened as it is when gamma-encoded values are averaged. A photo that lies the other way is turned a quarter turn, which needs no resampling, and placed on whole dots.
- The proportions of a photo never change: nothing is ever stretched. With one photo per sheet, *Fit the whole image* (default) leaves white margins where the photo's proportions differ from the paper's, and *Fill the paper* covers the sheet by cropping the edges, by default equally on both sides; dragging the photo in the Postcard layout view chooses which part is kept (the same offset, on whole dots, in the printed raster; turned with the photo when it lies the other way). With two or four photos per sheet, each photo is scaled whole into its part of the sheet, never cropped, with a 2 mm white border between the photos and around them.

What you can do:

- Give the app at least as many pixels as the photo's place on the sheet: 1181 × 1748 for a whole borderless Postcard, 1133 × 838 for each of two photos, 554 × 838 for each of four. A larger photo is reduced once; a smaller one is enlarged, and looks softer.
- Do not resize or sharpen for print in another app first: that would add a second resampling.
- To print borderless without white margins and without cropping, crop the photo to the paper's proportions (100 × 148 mm) in your editor.
- Print from the app. The saved copies are ordinary sRGB files, but another app prints them through the macOS scaling instead of the raster described here.

## Features

- Pre-correction through the Farbenwerk profile with LittleCMS (16-bit internally), from the photo's embedded profile (sRGB when absent); BPC per the ICC rules. PNG (default, lossless) or JPEG output, tagged sRGB.
- Soft-proof preview (original, without/with correction, compare, ΔE map, dark zones, out of gamut, postcard layout) on a middle grey in every theme, and a full-screen view at full resolution on the same grey.
- Statistics window: ΔE00 statistics and histogram, ΔE00 distribution scope (image width/height, lightness, hue), a*-b* gamut plot, intent comparison, CSV/PDF export.
- Printing through the macOS print dialog (AirPrint): the SELPHY and its borderless Postcard proposed, one, two or four photos per sheet, each sheet sent as the printer's own 300 dpi raster (resampled only if needed, Lanczos in linear light; never stretched), the queue checked before printing and each sheet followed until it has come out.
- Print validation assistant: test chart, blind print order, scanner check on a ColorChecker (all editions; default: Classic before November 2014), scanner profile remembered between sessions (and its SHA-256 in the report), sheet codes printed on the charts, automatic analysis of the chart scans (alignment from the corner marks, measured scan resolution, details per sheet), photos to judge shown on neutral grey, gates and a report that starts with the settings for the most faithful prints (paired, patch-by-patch comparisons), plus a self-contained file for an AI to interpret the session.
- A standard Mac window: photo sidebar with the state of each copy, preview, inspector with the settings and the analysis, actions in the toolbar and in the File menu (⌘O, ⌘R, ⌘S, ⌘P); a welcome screen with the three steps.
- English and Italian; neutral grey theme by default (for judging colours), light and dark on request.
- Inputs: JPEG, JPEG XL, HEIC/HEIF, AVIF, WebP, PNG, TIFF (8/16 bit; HDR — PQ/HLG — refused, any embedded RGB profile, greyscale/CMYK converted); EXIF orientation applied; originals never modified.
- Photos from other apps: a **Share extension** (the macOS Share menu of Photos, Finder, Preview, Safari…), the Finder's **Open With** and the Dock icon (the app is only offered, never made the default), so also the photos AirDrop received from an iPhone; optionally (Settings > Files > AirDrop) the photos AirDrop saves in Downloads join the list by themselves while the app is open.

## Color workflow: important caveat

Farbenwerk describes the CP1500 profile as a way to pre-adjust the image file to better match the printer's fixed internal color management. The app therefore uses the printer profile as the destination of a ColorSync conversion, then writes the resulting RGB numbers with an sRGB tag so the normal SELPHY path can interpret them.

This is a compensation workflow, not a conventional fully colour-managed print pipeline. The corrected copies are printed from the app through the macOS print dialog (AirPrint; switch the printer's Image Optimize off). Corrected and uncorrected prints were compared on real sheets measured with a scanner (track P in the roadmap): the correction brings the printed colours closer to the photo; what remains (greens a little duller, the deepest shadows) is listed there.

## Files and privacy

- Source images are never modified; the app only reads them.
- **Received photos**: a photo another app only lends (Photos and the Share menu hand over temporary files) is copied into the app's own folder of received photos (in its sandbox caches), emptied at every launch. The Share extension copies the shared photos, byte for byte, into its own temporary folder before opening them with the app. Photos opened from your folders (Downloads, where AirDrop puts them, Pictures, a disk) are used where they are.
- **AirDrop option** (Settings > Files > AirDrop, off by default): the app gets read-only access to the folder you choose (Downloads) and, while it is open, looks at it every two seconds for new photos that macOS marks as received with AirDrop (the quarantine attribute names the sharing service); a photo file that appears empty, as AirDrop creates them, is followed until it is complete and marked. It never moves, renames or deletes anything there.
- **Temporary copies**: "Generate corrected copies" writes the corrected files to a session folder, by default in the system temporary folder. In **Settings > Files** you can choose another folder (for example on a larger disk): the app then uses a subfolder named "SELPHY CP1500 Print temporary" inside it. Sessions older than 24 hours are removed when new copies are made; only the app's own session folders in that subfolder are removed, never anything else.
- **Saving**: "Save" (toolbar, ⌘S) copies the corrected files to a folder you choose. Files already there are never overwritten or deleted (a number is added to the name). The save folder is remembered between launches.
- A running conversion shows progress and can be cancelled (no files are left behind).
- The preview is a model-based soft proof computed from the printer profile's forward model and the display's ColorSync profile: a simulation, not a print proof. It keeps its decoded and corrected data in memory, so changing a display option or going back to a photo is fast.
- The Farbenwerk profile is included in the app (`Contents/Resources/ICC-Profile165-CP1500c.icc`, the same file as at the repository root, used by the tests) and used unless you choose another one in Settings. A chosen profile, folders and photos are remembered with sandbox security-scoped bookmarks.
- The print validation assistant keeps its session (choices, results, notes) in the app's Application Support folder; scans and photos stay where you keep them. The scanner profile is remembered in the app's settings (Settings > Colour) with a security-scoped bookmark.
- **Updates**: once a day at launch (unless turned off in Settings > General) and on *Check for Updates…*, the app asks GitHub's REST API for the project's releases (`api.github.com/repos/mik12358/selphyC1500print/releases`); no other information is sent and nothing about the photos ever leaves the Mac. Drafts and pre-releases are ignored. When a newer release carries the app's zip, the Software Update window shows the notes of every newer release; *Download* saves the zip to the Downloads folder (a number is added to the name if the file exists), after checking it against the `.sha256` file published with it. Nothing is installed or replaced by the app: you quit it and replace it with the new one. For this the sandbox allows outgoing connections (`network.client`) and the Downloads folder (`files.downloads.read-write`).
- App bundle: `scripts/make-app.sh` builds a sandboxed, ad-hoc signed `.app` (CI publishes it as an artifact); see [`RELEASE.md`](RELEASE.md).

## Automated validation

Three suites, all using the Farbenwerk profile from the repository root:

```sh
# Portable colour core (Linux or macOS): seconds, no macOS APIs
cmake -S . -B build && cmake --build build && ctest --test-dir build --output-on-failure

# Physical-validation tools, and the app's chart-scan analysis (C core) against them
SELPHY_CORE_LIB="$PWD/build/libselphy_core_shared.so" python3 -m unittest discover -s validation/tests   # .dylib on macOS

# Whole application (macOS)
SELPHY_TEST_PRINTER_PROFILE="$PWD/ICC-Profile165-CP1500c.icc" swift test
```

The core tests check error handling (truncated/garbage/wrong-class profiles), BPC semantics, that the optimised transform matches the exact pipeline (DeltaE2000), that the printer's own forward model reproduces the intended appearance for neutrals and skin tones, tone-curve monotonicity, 8-bit/16-bit consistency and honouring of wide-gamut source profiles. The macOS suite covers ICC inspection, buffer handling, PNG output (dimensions, sRGB tag), source immutability, batch failure cleanup, end-to-end appearance, 16-bit / linear / Display P3 inputs, the preview and full-screen pipelines, the statistics, the validation assistant (chart identical to the Python one, analysis of synthetic scans, report), window snapshots, and the **interface**: every window (main, Settings, Statistics, full screen, assistant, software update) is opened in a real window and used as a person would, through its accessibility tree — buttons pressed, switches toggled, menus opened and items picked — checking what the window then shows and that the settings change; further tests check, from what each window draws, that it follows changes made elsewhere (language, profile, theme, preview options, selection), and that the models notify exactly the views that read them. The Python suite checks the validation tools on synthetic scans and that the app's C implementation finds the same corner marks and samples.

These checks establish that the software does what the colour model says. They do **not** establish that the model produces more accurate physical prints; that is the optional track P in the roadmap.

## Build

Requirements:

- **macOS 27.0 or later** to run the app.
- **Xcode 27.2** (Swift 6.4 toolchain, macOS 27.2 SDK) to build. The package uses `swift-tools-version: 6.4` and the **Swift 6 language mode**, so data races are checked at compile time.
- No Homebrew packages: LittleCMS is vendored in `Sources/CLittleCMS`.

```sh
swift build
swift run
swift test              # macOS suite
scripts/make-app.sh     # sandboxed, ad-hoc signed .app with its Share extension (see RELEASE.md)
```

The portable colour core also builds and tests on Linux with CMake (see Tests above).

The Share extension is the SwiftPM executable `SELPHYShareExtension` (it starts in `NSExtensionMain`, set as the linker's entry point); `scripts/make-app.sh` puts it in `Contents/PlugIns/SELPHYShare.appex` with `Packaging/ShareExtension/Info.plist` and its own sandbox entitlements. What it shares with the app (formats, copies of lent photos) is the library `PhotoImport`.

The interface tests drive the windows through the macOS accessibility API. To run them on your Mac, give the app you run `swift test` from (Terminal, Xcode) access in **System Settings > Privacy & Security > Accessibility**; without it they are skipped (in CI they must run, and fail instead).

## Physical validation
The procedure for validating the corrections with real prints (test chart, scanner-based measurement, report and acceptance gates) is in [`PHYSICAL_VALIDATION.md`](PHYSICAL_VALIDATION.md). The app guides you through it (**Advanced > Print validation assistant**); the reference tools are in `validation/`, with the ColorChecker reference values of every edition in `validation/references/`, and are self-tested in CI with synthetic scans. The five test pictures the assistant offers are in `Packaging/TestPhotos`, with their sources and licences in `CREDITS.md`: four free photographs (a portrait among leaves in Adobe RGB, a portrait with flowers, a Tuscan landscape, a market stall; the last three cropped and scaled from their originals by `scripts/make-test-photos.py`) and a pattern rendered by `scripts/make-pattern-chart.py` (hue ramps to the most saturated colours, skin and sky gradients, neutral ramp and wedge, shadow and highlight steps, the ColorChecker; 16-bit linear ProPhoto RGB). Both scripts need Python 3 with NumPy and Pillow.
