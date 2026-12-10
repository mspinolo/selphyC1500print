# SELPHY CP1500 Print — user guide

SELPHY CP1500 Print prepares photos for the Canon SELPHY CP1500 using the printer's ICC profile
from Farbenwerk: it converts each photo into the RGB numbers that, after the printer's own fixed
colour processing, should give the colours the photo is meant to have. The corrected copies are
ordinary sRGB-tagged files that you print as usual.

> The correction follows the profile's own model and was checked on real prints measured with a
> scanner: it brings the printed colours closer to the photo. The *Print validation assistant*
> (menu **Advanced**) lets you check it on your own printer.

## 1. Install and first launch

1. Download `SELPHY-CP1500-Print-<version>-macOS.zip` from the GitHub Releases page and unzip it.
2. The app is signed ad hoc and not notarised: the first time, right-click it and choose **Open**
   (or run `xattr -dr com.apple.quarantine "SELPHY CP1500 Print.app"` in Terminal).
3. The Farbenwerk profile of the CP1500 (`ICC-Profile165-CP1500c.icc`) is **included in the app**
   and used from the first launch: there is nothing to choose. **ICC profile provided by
   https://www.farbenwerk.com.** In **Settings** (⌘,) you can choose another profile with
   **Choose another profile…** or by dragging an `.icc` file onto the profile row; the app
   remembers it, and **Use the built-in profile** goes back to the included one. The report under
   the name tells you whether it looks like a printer profile with the tables the correction needs.

Requirements: macOS 27.0 or later. The printer is added in System Settings > Printers & Scanners;
it prints through AirPrint (USB or Wi-Fi), without a Canon driver.

## 2. The main window

Until there is something to preview, the window shows the three steps of the work — choose the
printer profile, add the photos, generate then print or save — with the one to do now in
evidence. Then it has three columns:

- **Photos** (left; hide or show it with the sidebar button or ⌃⌘S): add JPEG, JPEG XL, HEIC (as an iPhone
  takes them), AVIF, WebP, PNG or TIFF files with **+**, **File > Add Photos…** (⌘O) or by dragging them in, or send
  them from other apps (see *Photos from other apps and from the iPhone* below); ↑ and ↓ move through
  the list, ⌫ removes a photo (the trash button at the foot removes them all). Originals are never
  modified. Once the copies are made, each photo says *Copy ready*, or *Settings
  changed* when the rendering intent, the format or the profile changed after they were made.
- **Preview** (centre): choose what to look at in the view menu:
  - *Original* — the photo with its own colours (wide-gamut files keep their gamut);
  - *Without correction* — the expected print if the photo is sent as it is;
  - *With correction* — the expected print of the corrected copy;
  - *Compare* — the two expected prints with a draggable divider;
  - *ΔE map* — where the corrected print still deviates (adjustable scale);
  - *Dark zones* — shadows darker than the printer's deepest black;
  - *Out of gamut* — colours the print makes duller;
  - *Postcard layout* — the corrected copy on the 100 × 148 mm sheet; with two or four photos per
    sheet, the photo on screen in the first place and the places the next photos of the list fill.
  Zoom with the zoom control; the line under the image reads the colour under the pointer.
- **Inspector** (right; toolbar button or ⌥⌘I): the rendering intent (*Perceptual* by default;
  *Relative colorimetric* keeps in-gamut colours more exactly), the output format (PNG lossless by
  default, or JPEG), how many photos go on a sheet and the placement on the Postcard, the preview
  options and what the model predicts for the photo on screen.

The toolbar holds the work: **Generate corrected copies** (⌘R) converts every photo in the list
(the originals are not touched); **Print…** (⌘P) and **Save** (⌘S) act on the copies. A banner
under the preview says how the copies were made and that they are temporary (removed after 24
hours unless saved); Save goes to the remembered folder, and the banner offers another folder or
forgetting it. The line at the bottom of the window reports what is happening, with the progress
of a conversion and its **Cancel** button. **Help** opens this guide, the release notes and the
page to report a problem.

The preview is a soft proof: it uses the printer profile's model and your display's profile.
*Simulate paper white* and *Monitor black* (inspector) make it closer to the look of a print on
paper; they change only what you see, not the copies. *Neutral grey behind the photo* (inspector,
or Settings > General; on by default) keeps the same middle grey (L* 50) around the photo in every
theme.

**Themes** (Settings > General): *Neutral grey* is the default — mid-grey panels and a middle grey
(L* 50) around the photo, controls without the accent colour, so that colours and brightness are
judged against a neutral surround, as in darktable. *Light* and *Dark* follow the system's
colours; the photo keeps the middle grey around it, but the light or dark window around the preview
still changes how its colours look, so judge them in the neutral grey theme or in the full-screen
view.

### Photos from other apps and from the iPhone

- **Share menu.** In Photos, the Finder, Preview, Safari (an image, not a page) and the other apps
  with a **Share** button or menu, choose **SELPHY CP1500 Print**: the app opens (or comes to the
  front) with the photos added to the list, as if they had been dropped on it. The photos arrive
  exactly as the sharing app hands them over (Photos gives the original, HEIC included, unless
  its own sharing options say otherwise); the app never changes them. If the entry is missing,
  turn it on in **System Settings > General > Login Items & Extensions > Sharing** (it appears
  after the app has been opened once from the Applications folder).
- **Open With and the Dock.** In the Finder, **right-click a photo > Open With > SELPHY CP1500
  Print**, or drop photos on the app's icon in the Dock. The app is only offered: it never becomes
  the default app for your photos.
- **AirDrop from the iPhone.** The photos AirDrop receives go to the **Downloads** folder (macOS
  does not let you change that). To have them added by themselves, turn on **Settings > Files > AirDrop >
  Add the photos received with AirDrop** and choose Downloads once: while the app is open, every
  photo that arrives there *with AirDrop* joins the list within a couple of seconds. The other
  downloads and the files already there are left alone, and nothing in the folder is moved or
  deleted. With the option off (the default), or with the app closed, open them from Downloads:
  the Finder shows them selected, so **Share > SELPHY CP1500 Print**, Open With, the Dock icon or
  a drag into the window.
- The status line says how many photos were added; files that are not photos the app reads are
  left out, and it says so.
- Originals stay read-only. A photo that another app only lends for a moment (Photos and the Share
  menu hand over temporary files) is copied first into the app's own folder of received photos,
  which is emptied at the next launch; a photo in your folders (Downloads, Pictures, a disk) is
  used where it is.

## 3. Full-screen view

Toolbar button with four arrows, **View > Full-screen view** or **⇧⌘F**. The photo is shown at full
resolution on darktable's middle grey (L* 50); the reduced preview appears at once and is replaced
when the full resolution is ready (the view on screen is computed first).

| Key | Action |
|---|---|
| 1 / 2 / 3 / 4 | Original / Without correction / With correction / Compare |
| S | compare side by side |
| Z | fit ↔ 100 % (one image pixel per screen pixel) |
| + / − , pinch | zoom; drag or scroll to move |
| ← / → | previous / next photo (or click a thumbnail at the bottom) |
| I | hide / show the indications |
| Esc | close |

## 4. Statistics

Toolbar button with the bar chart. A separate window that follows the photo in the preview:

- deviation statistics (mean, median, 95th and 99th percentile, maximum ΔE00) with a histogram
  coloured like the ΔE map, and the deviation by lightness zone;
- **ΔE00 distribution** — a waveform-like plot of the deviation along the image width or height,
  or against lightness L* (which tones print worst) or hue (which colours); hovering a strip in
  the width/height plots marks it on the preview;
- **colours and printer gamut** — the a*-b* outline of what the printer can reach against sRGB,
  with the photo's colours and the ones the print makes duller. Seen from above, lightness is
  flattened; **click a hue** (or choose it with the slider) to see the **slice at that hue**:
  lightness against chroma, with the printer's and sRGB's boundaries and the photo's colours of
  that hue, so that you see whether a colour is out of reach because it is too saturated, too
  light or too dark. **Arrows** lead from a colour to the one the model predicts in print, with
  or without the correction: with the Perceptual intent the colours move a little everywhere,
  with Relative colorimetric only the ones outside. The selected hue — and, if you **drag over
  the slice**, a region of lightness and chroma — stays bright on the main window's preview while
  the rest is dimmed; the badge on the preview, **Clear selection** or closing the Statistics
  window clears it;
- the three rendering intents compared on the selected photo, with a suggestion and **Use**;
- a sortable table of all loaded photos (click a row to preview it) and CSV / PDF export.

All figures are predictions of the profile's model computed on a reduced copy, not measurements.

## 5. Printing

**Print…** opens the macOS print dialog for the corrected copies. The app proposes the SELPHY and
its **borderless Postcard (100 × 148 mm)**, and remembers the printer and paper you choose there
for the next time; leave scaling and any colour option off. On the printer, switch **Image
Optimize** off (Setup > Print settings): it is on by default and **returns to on when the printer
switches off**, so consider setting Auto power off to Off. Whether Image Optimize acts on AirPrint
jobs at all is one of the questions the validation assistant answers.

What the app sends is the printer's own raster: the SELPHY prints at 300 dpi only, so each copy is
made into 1181 × 1748 dots for the borderless Postcard (fewer with a border), placed on whole dots,
and only resampled when its size differs (once, with Lanczos in linear light); a landscape picture
is turned a quarter turn without resampling. macOS then has nothing left to scale or convert.
A photo is never stretched: *Fit the whole image* (default) leaves white margins where its
proportions differ from the paper's; *Fill the paper* covers the sheet by cropping the edges.
With *Fill the paper*, drag the photo in the **Postcard layout** view to choose which part stays
on the sheet (the dimmed part is cut off); **Centre** puts the crop back in the middle. Only the
crop moves: the photo keeps its size and proportions. The position is kept for each photo until
it is removed from the list, and the print uses it.

**Photos per sheet** (inspector): 1, 2 or 4. With two or four, the photos of the list go on the
sheets in order (a last sheet with fewer photos leaves its other places white). The **Postcard
layout** view (shown by itself once the corrected copies are generated) then shows every sheet as it will print; drag a photo onto another place to swap
them, also between sheets, or onto an empty place to move it there — the sheets print as shown,
in that order. **Back to the list order** undoes it; a photo removed from the list leaves its
place empty, and a photo added takes the first empty place. Each is scaled whole
into its part of the sheet — turned if it lies the other way, never cropped or stretched — with a
2 mm white border between the photos and around them; *Image placement* applies to one photo per
sheet only. For the sharpest result, give each photo at least the dots of its place: 1133 × 838
with two per sheet, 554 × 838 with four (1181 × 1748 for a whole borderless Postcard).

Before printing, the app looks at the printer's queue: a paused queue, no paper, an empty ink
cassette or a printer that cannot be reached are reported, and you can still print anyway. After
sending, the status line follows each copy until it has come out, or says why it stopped. If the
state of the queue cannot be read, printing works as before, without these checks.

## 6. Print validation assistant (Advanced menu)

A guided version of [`PHYSICAL_VALIDATION.md`](PHYSICAL_VALIDATION.md), for anyone who wants to
check the correction on their own printer. It takes three sessions, on different days if you like:
the scanner, the printing, and the measuring at least 24 hours after printing (without a scanner:
printing and comparing). The sidebar groups the steps by session, and a saved session reopens at
its first open step; if the saved session ever cannot be read, it is kept aside (not overwritten)
and the assistant says so.

1. **Introduction** — with a flatbed scanner (measured) or without (visual comparison).

*Session 1 · Scanner, any day before printing*

2. **Reference chart** — the edition of your physical ColorChecker: Classic made before November
   2014 (default), from November 2014, the 2005 and 1976 data, the BabelColor average, ColorChecker
   SG before / from November 2014, or your own values (CSV or CGATS).
3. **Scanner check** — scan the ColorChecker, click its four corner patches. The error of the
   scanner chain sets how small a difference between prints can be trusted. The assistant also
   says what the patches tell about the settings (a cast in the greys, white and black too light
   or too dark, colours too saturated or too dull, clipped channels, an 8-bit file), lists every
   patch, and checks the scanner profile itself: an ArgyllCMS profile carries the patches it was
   made from, and one that cannot reproduce them (such as a matrix-only profile made from a TIFF)
   is flagged. **How to set up the scanning software** gives the settings for VueScan 9.8 and the
   ArgyllCMS commands for the profile. The scanner profile you choose is remembered and proposed
   in every new session (it can also be chosen or removed in **Settings > Colour**); the
   report records its name and SHA-256, so that it is clear which profile measured the prints.

*Session 2 · Printing*

4. **Files to print** — the step says how many sheets you will print and what each is for.
   The **test chart**, measured from the scans: V0 as it is (the starting point), V1 corrected
   Perceptual (the main result), V2 corrected Relative colorimetric (which intent works better),
   V3 corrected Perceptual with Image Optimize ON (whether the printer's own processing still acts)
   and V4 as it is with Image Optimize ON (the control for V3); without a scanner only V0 and V1,
   compared by eye. Then up to five **photographs**, one sheet each, with the original and the copy
   corrected Perceptual side by side (which half is which is drawn at random and kept in the key):
   each has a role — what it tests — and is either the test picture that comes with the app or
   one of yours (**Replace…**); **Don't print** leaves a sheet out. The sheets are exported with
   blind codes (P01, P02, …) in random order, plus the print order and a sealed key.
5. **Print session** — **Print the sheets…** prints them from the assistant one at a time, P01
   first, each prepared exactly as the Print button of the main window prints a photo. Before each
   sheet a prompt says how to set Image Optimize on the printer (and when it changes); before the
   first one it also asks to set Auto power off to Off and to use one paper and ink pack; after
   each one it tells you to write its code, and nothing else, on its back. It goes on only once
   the sheet has come out; an interrupted session continues from the first sheet not printed.
   The borderless Postcard is always proposed. If a sheet comes out on another paper (such as the
   Postcard with a border), you choose to go on with that paper — the measurements are not
   affected as long as every sheet is on the same paper, and the report notes it — or to print it
   again on the borderless Postcard; sheets on different papers stop the printing. When the sheets
   are printed, **Print the selected sheets again** reprints any that came out wrong (streaks, a
   jam, Image Optimize set wrong). The step also says until when the prints must rest before
   scanning, and keeps a free record of the conditions for the report.

*Session 3 · Measuring, 24 h after printing* (at least 24 hours)

6. **ColorChecker again** — the same chart scanned again before the prints, with the settings you
   will use for them: compared with the scanner check, it shows whether a setting of the scanning
   software, or the scanner, has changed since.
7. **Chart scans** — choose the scan of each chart print, TIFF or PNG (or a folder with files named
   by code; the charts carry their code, small, in the bottom margin); the corner marks are found
   automatically, whatever the orientation. A scan saved differently from the ColorChecker scan
   (bit depth, embedded profile) is flagged. The resolution written in the file is not compared:
   scanning software derives it from its "printed size" (VueScan: *Output > Printed size*), not from
   the scan; the assistant measures the real resolution from the corner marks instead and flags a
   scan below 150 dpi. After **Analyse**, *Details* under each sheet shows, still without naming the
   variant: mean, median, 95th percentile and maximum ΔE00 with a plain verdict (below 2 very close,
   2–4 close, 4–6 clearly visible, above 6 far; these include the scanner's own error), the mean and
   maximum per patch group, the five patches furthest from their intended colour (intended and
   measured side by side), neutrality of the greys, near-black steps told apart, sheet uniformity,
   paper white and resolution; **Show the alignment** draws the marks found and the measured area
   of every patch on the scan.
8. **Photographs** — which half of each sheet looks closer to the screen. Each photo is shown in
   the step on the preview's middle grey (#777777); **Full screen on grey** opens it on the whole
   screen, on the same grey.
9. **Report** — first a **summary**: the settings for the most faithful prints (pre-correction,
   rendering intent, the printer's Image Optimize), each with its numbers, and what limits the
   measurements (the scanner's error, the shadows it cannot see, the difference from the
   profile's own prediction, sheet uniformity). The comparisons are made **patch by patch between
   two sheets** (the scanner's own error largely cancels), on the patches the scanner can measure:
   those darker than its floor plus 4 L\* are left out. Then the tables of the variants with what
   the model predicted, the pass/fail criteria declared beforehand (G1–G4), and **In depth**: the
   paired comparisons, the measurements against the profile's prediction, the mean per patch
   group, sheet uniformity and the worst patches of each sheet. Export as `REPORT.md` with results
   in the format of the Python tools in `validation/`. **For an AI**: one Markdown file
   (`SELPHY validation for AI.md`, also written by the export) with everything an AI needs to
   interpret the session on its own — what to answer (first a summary with the settings for the
   most faithful prints, then a detailed report), the context and the key of the print order,
   the method, the rules for reading the numbers, the app's own conclusions to be checked, and
   every measurement (each patch of each sheet with its intended, measured and predicted colour,
   the two ColorChecker checks, the photos' verdicts and the session notes). Numbers only: no
   scans, photographs or names of your pictures. Save it or copy it and give it to the AI.

Scan settings that matter: all automatic corrections off, a 48-bit (16 bits per channel) TIFF or
PNG, 300 dpi (150 at least; more brings nothing for a dye-sublimation print), the output colour space embedded, and the scanner profile applied once. The
route checked on the owner's scanner (Canon 8800F, VueScan 9.8): VueScan with Scanner color space
**Built-in**, Color balance **None**, Output color space **ProPhoto RGB** embedded; the scanner profile
made with ArgyllCMS from such a scan (`colprof -as`) and chosen in the assistant (ColorChecker
check 2.8 ΔE00). A profile applied inside VueScan works only if VueScan made it (Profile scanner).
Let prints rest 24 hours before scanning.

## 7. Settings

Three tabs:

- **Colour**: the printer profile (the included Farbenwerk one, or another you choose), rendering
  intent and black point compensation (BPC is always on for Perceptual and Saturation with a v4
  profile, as the ICC specification requires), and the scanner profile of the validation assistant.
- **Files**: the folder for the temporary copies (the system one by default; a chosen folder gets
  a subfolder "SELPHY CP1500 Print temporary", and only the app's own sessions older than 24 hours
  are ever removed from it) and the photos received with AirDrop (off by default; see *Photos
  from other apps and from the iPhone*).
- **General**: language (English / Italiano), interface theme (**neutral grey**, the default —
  darktable's grey, recommended when judging colours — light or dark), the neutral grey behind the
  photo in the preview, the reminder shown before printing, and **Updates**: the daily check for a
  new version (on by default) and *Check Now*.

### Updates

Once a day, when the app starts, it asks GitHub whether a new version has been published (only
the list of releases is requested; nothing about you or your photos is sent). You can also ask at
any time with **SELPHY CP1500 Print > Check for Updates…** or **Check Now** in Settings > General.
When there is a new version, a window shows its number and what changed (the release notes, in
English). **Download** saves the new zip to your Downloads folder, checked against its published
checksum; **Show in Finder** then shows it. Nothing is installed by itself: quit the app, open the
zip and move the new app to Applications, replacing the old one (your settings are kept; the first
time, right-click it and choose **Open**). **Skip This Version** stops the daily check from
showing that version again; **Later** asks again the next day. To stop the daily check, switch it
off in Settings > General.

## 8. Limits

- The colour model is the profile's own prediction; prints can differ (paper batch, ink ribbon,
  printer unit, ageing). Only the validation tells how close it gets on your printer.
- The preview depends on your display's profile; an uncalibrated screen limits what it can show.
- Copies are 8-bit files (the printer receives 8 bits); conversions run at 16 bits.
- Very large photos take a few seconds at full resolution (full-screen view, export).

## 9. Troubleshooting

| Problem | What to do |
|---|---|
| "can't be opened because Apple cannot check it" | right-click → Open, or the `xattr` command above |
| no preview, message about the profile | the profile you chose may have moved: choose it again, or **Use the built-in profile** in Settings |
| thumbnails stay grey | the file cannot be decoded by macOS; check it opens in Preview |
| *SELPHY CP1500 Print* missing from the Share menu | open the app once from the Applications folder, then turn it on in System Settings > General > Login Items & Extensions > Sharing |
| prints look washed out or too contrasty | check Image Optimize on the printer (it turns itself back on) |
| scanner check far above 5 ΔE00 | read the findings under the result: profile applied twice / not at all, a profile that misses its own patches, wrong chart edition, an automatic scan correction on |
| "ColorChecker again" differs from the scanner check | a setting of the scanning software changed: compare it with the help in the scanner check before scanning the prints |
