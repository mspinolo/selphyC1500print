# Changelog

Versioning: `0.0.x` pre-releases while verification is incomplete; `1.0.0` only once the
checklist in `Documentation/RELEASE.md` is fully ticked.

## [Unreleased]
- Merged 1.0.3 from `main`: the repository moved to `github.com/mik12358/selphyC1500print` (update check, Help menu links, documentation).
- CI (from `next`, 2026-12-10): a commit already verified on `next` is reused again on `main` and
  by the release; the window snapshots are rendered in the job `windows` with its build (one macOS
  runner less per run). Same checks as before.

## [1.1.0] - 2026-12-09
Photos from other apps and from the iPhone: Share menu, Open With, AirDrop added by itself, and the crop of *Fill the paper* moved by dragging. Pre-release from the 1.1 branch (includes 1.0.2), not yet on main.

### Added
- **Share menu**: a Share extension, *SELPHY CP1500 Print* in the Share menu of Photos, the
  Finder, Preview, Safari and the other apps that share images. The shared photos, copied byte
  for byte, open in the app and join the list as if dropped on it.
- **Open With, Dock icon and AirDrop**: the app declares the photo formats it reads (as a viewer,
  rank *Alternate*: it never becomes their default app), so it is offered in the Finder's Open
  With menu and takes photos dropped on its Dock icon, also those AirDrop received from an iPhone
  (in Downloads).
- **AirDrop, automatically** (Settings > Files > AirDrop, off by default; owner's choice 2026-12-07):
  with Downloads chosen once (read-only access), the photos that arrive there with AirDrop while
  the app is open join the list by themselves. Only new photos, only those macOS marks as
  received with AirDrop (quarantine agent of the sharing service), only once each and when
  complete; nothing in the folder is moved or deleted. Settings shows the time of the last check
  and the photos added, or why the folder cannot be read; the watch logs what it sees (subsystem
  `it.spinolo.selphycp1500print`, category AirDrop). It restarts only when the folder is chosen
  or the option turned off, not when its bookmark is renewed (first test on the owner's Mac: the
  photo was not picked up). AirDrop first creates the received file empty and without its mark,
  then fills it (seen in the log on the owner's Mac): a new photo file first seen empty is taken
  as an AirDrop transfer (owner's rule) and followed for as long as the app is open, then handed
  over once complete and marked by AirDrop (the mark checked right before, as a second safety);
  a photo that appears whole needs the mark within 120 seconds (AirDrop can be slow), or it is left alone.
- **Move the crop with *Fill the paper*** (owner request, 2026-12-08): in the Postcard layout
  view, drag the photo to choose which part stays on the sheet; **Centre** puts it back. Only the
  crop moves (size and proportions unchanged, the sheet still filled); the printed raster uses the
  same position, for each photo, also when it is turned to lie like the sheet. The middle prints
  exactly as before. Tests on the raster, the preview and the drag.
- Photos that another app only lends (temporary files, other apps' containers) are copied into
  the app's own folder of received photos, emptied at every launch; the originals are only read.
  The status line says how many photos were added and how many files were left out.
- Tests: formats agreed between the app, the extension and the Info.plist; copies never
  overwrite and the same photo is not copied twice; which files are lent; the app's inbox; the
  AirDrop watch (new, complete, AirDrop-only, once; the option remembered and turned off).
  `scripts/verify-app.sh` checks the extension in the bundle (extension point, version,
  executable, entry point, principal class, signature, sandbox). The colour pipeline is not
  touched.

### Changed
- The release workflow can publish from a branch other than `main`: such a release is always a
  pre-release and never the latest, so the update check of 1.0.x (full releases only) does not
  offer it.

## [1.0.3] - 2026-12-09
The project moved to github.com/mik12358/selphyC1500print: the update check and the app's links now point there.

### Changed
- **New repository address** (owner, 2026-12-09): the owner's GitHub account was renamed from
  `mspinolo` to `mik12358`. The update check, the Help menu links, the README and the
  documentation now use `github.com/mik12358/selphyC1500print`. GitHub redirects the old address
  for now, but only until someone else takes the old name, so 1.0.2 should be updated.

## [1.0.2] - 2026-12-09
The scanner profile is in Settings > Colour, and the app tells you when a new version is out, with its release notes and a button that downloads it.

### Changed
- **Scanner profile in Settings > Colour** (owner, 2026-12-09): the scanner profile of the print
  validation moved from the Files tab to the Colour tab, next to the printer profile.

### Added
- **Check for updates** (owner, 2026-12-09): once a day at launch (Settings > General, on by
  default, can be turned off) or with *SELPHY CP1500 Print > Check for Updates…*, the app asks
  GitHub for the published releases. When there is a newer one, a window shows its version and the
  release notes of every newer release, with a button that downloads the new zip to the Downloads
  folder (checked against its published SHA-256; never over an existing file) and *Show in
  Finder*. Nothing is installed by itself: you replace the app. *Skip This Version* stops the
  automatic check from showing that release again. Only the list of releases is requested; nothing
  about the user or the photos is sent. The app gains the sandbox entitlements
  `network.client` and `files.downloads.read-write` for this.

## [1.0.1] - 2026-12-08
The Settings window fits the screen again: its settings are in three tabs (Colour, Files, General).

### Fixed
- **Settings window too tall** (owner, 2026-12-08): the one long form did not fit the screen. The
  settings are now in three tabs (Colour, Files, General), each only as tall as its own content.

## [1.0.0] - 2026-12-08
First official release: every physical check and every check on a real Mac passed; the
"experimental" label is dropped. Ad-hoc signed and not notarised, as before.

### Towards 1.0: the physical checks are done (owner, 2026-12-08)
- Every physical check (track P: correction, Image Optimize, route, borderless border,
  black-and-white) and every check on a real Mac passed. The "experimental" wording is gone from
  the app (Settings, print notice, preview note, About window), the README and the guides.
- `Documentation/PRINT_SETTINGS.md`: the printer settings the app relies on (Image Optimize off,
  borderless Postcard, no scaling or colour options in the print dialog, Perceptual).
- README screenshots made by the CI in the dark theme, with the two portraits and the landscape of
  the validation assistant's test pictures; a more visible "Buy me a coffee" button.

## [0.0.23] - 2026-12-08
Twenty-third pre-release: the Farbenwerk profile is included in the app with Farbenwerk's
permission (nothing to choose in Settings); the validation report puts a summary first and writes a
self-contained file for an AI; a shorter README with screenshots and a support link. Conversions are
unchanged. Not verified on physical prints.

### README and support link (owner request, 2026-12-08)
- **A shorter README** with a new introduction, what you get, screenshots of the app (made by the
  CI with synthetic pictures), getting started in three steps and credits. The details (colour and
  scaling, features, files, tests, build) moved to `Documentation/HOW_IT_WORKS.md`; nothing was
  dropped.
- **Support link** ("Buy me a coffee", https://buymeacoffee.com/mich12358) in the README and in the
  About window.

### The Farbenwerk profile is included in the app (owner request, 2026-12-08)
- Farbenwerk gave written permission to include its SELPHY CP1500 profile, in the version
  `ICC-Profile165-CP1500c.icc` updated on 2026-12-08, as long as the app is free and not offered
  commercially. The app now ships it and uses it from the first launch: nothing to choose in
  Settings. **Choose another profile…** still accepts another `.icc` file, remembered as before;
  **Use the built-in profile** goes back to the included one.
- The new file replaces the old one at the repository root (tests and CI). Its colour data are
  byte-identical to the previous file (every A2B/B2A table, gamut, white point, measurement data):
  only the internal description, the copyright (now farbenwerk.com) and therefore the profile ID
  differ. Conversions, previews and prints are unchanged; a validation session records the new
  file's SHA-256.
- Credit "ICC profile provided by https://www.farbenwerk.com" in the README, in the About window
  and under the profile in Settings.

### Validation assistant: a clearer report, and a file for an AI (owner request, 2026-12-07)
- **Summary first** in the Report step and in `REPORT.md`: the settings for the most faithful
  prints (pre-correction, rendering intent, Image Optimize), each with its numbers, and what
  limits the measurements.
- **Paired comparisons**: sheets are compared patch by patch (the scanner's own error largely
  cancels); a verdict needs twice as many patches one way as the other and a mean change of at
  least 0.2 ΔE00. Patches below the scanner's floor (the near-blacks it reads all alike) plus 4 L*
  are left out of the comparisons.
- **In depth**: paired comparisons, measurements against the profile's own prediction (patch by
  patch), mean per patch group, sheet uniformity, worst patches per sheet.
- **File for an AI** (`SELPHY validation for AI.md`; saved, copied, or written by the export): one
  self-contained Markdown file with the instructions for the answer (summary with the settings
  for the most faithful prints first, then a detailed report), context, key of the print order,
  method, rules for reading the numbers, the app's conclusions to be checked and every
  measurement. Numbers only.

### Maintenance
- **First physical session recorded** in the roadmap (track P): the correction helps on two
  independent pairs of sheets, Perceptual stays the default, Image Optimize must stay off; open
  findings on shadows (below the scanner's floor), the warm cast of corrected greys, near-whites,
  greens and sheet uniformity.

## [0.0.22] - 2026-12-07
Twenty-second pre-release: the validation assistant fixed and made more informative after the
owner's first measuring session (no false resolution warning, sheet codes on the charts, analysis
details, photos judged on neutral grey); the colour pipeline is unchanged. Not verified on physical prints.

### Validation assistant (owner requests from the first measuring session, 2026-12-07)
- **No more false "saved differently" warning on resolution**: chart scans scanned like the
  ColorChecker at 300 dpi were flagged "141 dpi instead of 287". The check compared the
  resolution written in the file, which VueScan derives from *Output > Printed size* (a large
  ColorChecker and a small print get different values), not the scan resolution. It is no
  longer compared (bit depth and embedded profile still are); the real resolution of each chart
  scan is measured from the corner marks, shown, and flagged below 150 dpi.
- **Scan resolution in the instructions**: 300 dpi, 150 at least (scanner check, chart scans,
  user guide).
- **Sheet code on the charts**: new print sets write "P01", "P02"... small, in mid-grey, in the
  bottom margin of each chart, after the correction and outside every patch, mark and white
  sample (the pixels elsewhere are unchanged, tested on 8- and 16-bit files; the mark finder
  still finds the four marks). Photo sheets carry no text. The colour pipeline is unchanged.
- **Analyse tells more** (Chart scans, *Details*, still blind): ΔE00 mean, median, 95th
  percentile and maximum with a plain verdict, per-group means, the five worst patches with
  intended and measured colour, grey neutrality, near-black steps, uniformity, paper white, the
  measured resolution, and the scan with the marks found and the measured areas drawn on it.
- **Photographs step on neutral grey**: each photo to judge is shown on the preview's middle
  grey, with a button for the full-screen view (original, same grey).

### Maintenance
- **Roadmap tidied up**: the project's state brought up to date, a summary of the open items
  (checks on a Mac, print day, input from the owner), the milestones in order (the second
  "M3.4" is now M3.3b), the printer's native raster marked as done.
- **Dropped by the owner**: raising the minimum to macOS 27.2 (the minimum stays macOS 27.0;
  the README, the user guide and the CI notice no longer announce it) and the idea of showing
  the scanner target's patches against the printer's gamut.
- **Future releases planned** in the roadmap: 1.0 after the physical checks (README with
  screenshots), 1.1 photos from other apps and the iPhone (Share menu, AirDrop), 1.2 captions,
  dates, stamp and Christmas frames, print queue and history, paper and ink left; non-goals
  written down (no photo corrections, collages or passport format, nothing that changes colours,
  crop or proportions).

## [0.0.21] - 2026-12-06
Twenty-first pre-release: the working rules of the project written down for Claude sessions; no
change to the app. Not verified on physical prints.

### Maintenance
- **`CLAUDE.md`**: how the project is worked on — branches, local checks, CI, releases only on
  request, conventions (languages, translations, colour, scaling, documentation, tests, visual
  review) and the limits of Claude's cloud sessions — so that any Claude session that opens the
  repository, such as one in a Claude project, follows the same rules.

## [0.0.20] - 2026-12-06
Twentieth pre-release: HEIC/HEIF, AVIF and WebP photos; HDR images refused with a message. Not
verified on physical prints.

### Added
- **HEIC and HEIF photos** (as an iPhone takes them): added to the list, previewed, corrected and
  printed like the other formats, from the file's primary image (not its depth or gain maps), with
  its embedded profile (usually Display P3).
- **AVIF and WebP photos**, read like the other formats (AVIF up to 12 bits per channel, with its
  profile). An **HDR** image (PQ or HLG encoding, as an HDR AVIF can be) is refused with a message
  that says so: it cannot be printed as it is, without a tone mapping the app does not do.

## [0.0.19] - 2026-12-06
Nineteenth pre-release: every sheet of several photos in the Postcard layout view, with the photos
arranged by drag and drop. Not verified on physical prints.

### Added
- **Every sheet in the Postcard layout view** with two or four photos per sheet: all the sheets as
  they will print, each photo whole in its place (thumbnails of the originals).
- **Choose where each photo goes**: drag a photo onto another place to swap them, also between
  sheets, or onto an empty place; the sheets print as shown, in that order. **Back to the list
  order** undoes it. A click on a photo shows it in the preview.

### Changed
- **After generating the corrected copies** the preview turns to the Postcard layout view, to see
  how the copies go on the sheets before printing.

## [0.0.18] - 2026-12-06
Eighteenth pre-release: a sheet printed again matches the paper of the others. Not verified on
physical prints.

### Fixed
- **A sheet printed again matches the others**: the print dialog now proposes the paper every
  sheet printed so far is on — the Postcard with a border too, also for sheets printed with an
  earlier version — instead of always the borderless Postcard, which mixed papers and stopped the
  printing.

## [0.0.17] - 2026-12-06
Seventeenth pre-release: a clearer print validation assistant (what is printed and why, steps in
order, no checklist to tick, paper handling, sheets printed again). Not verified on physical prints.

### Changed
- **Print validation assistant, Files to print**: the step now says how many sheets you will print
  and what each one is for — a table of the test chart's sheets (V0 … V4: what is printed, the
  Image Optimize setting, what it is for) and of the photographs (one sheet each, original and
  corrected side by side, half drawn at random), with column headings for the photographs' roles
  and clearer buttons (**Replace…**, **Don't print**). Below them, what to do in three numbered
  steps (check the photographs, make the print order, export the files), each ticked when done;
  **Next** is available only once the files are exported.
- **Print session without a checklist to tick**: each instruction now comes when it is needed —
  Auto power off and the single paper and ink pack before the first sheet, the code to write on
  the back after each sheet, and the time until which the prints must rest (24 hours after the
  last sheet) in the print step and on measuring day. The step is done when every sheet is
  printed on the same paper.
- **Paper**: the assistant always proposes the borderless Postcard. A sheet that comes out on
  another paper asks whether to go on with that paper (the measurements are not affected as long
  as every sheet is on it; the report notes the paper) or to print it again on the borderless
  Postcard; sheets on different papers stop the printing and are pointed out.
- **Print sheets again**: once printed, any sheet that came out wrong can be selected and printed
  again, with the same prompts.

## [0.0.16] - 2026-12-06
Sixteenth pre-release: the gamut slice at a hue with the selection shown on the preview and the
arrows to the predicted print; a faster CI with the same checks. Not verified on physical prints.

### Added
- **Gamut slice at a hue** (Statistics window): click a hue in the a*-b* plot, or choose it with
  the slider, to see lightness against chroma at that hue, with the printer's and sRGB's
  boundaries and the photo's colours of that hue, and the share of them out of reach at their own
  lightness.
- **The selection on the preview**: the selected hue sector — and a region of lightness and
  chroma dragged over the slice — stays bright on the main window's preview while the rest of the
  photo is dimmed; a badge on the preview shows it and clears it.
- **Where the print puts each colour**: arrows from a sample of the photo's colours to the
  colours the model predicts in print, with or without the correction. The analysis now also
  predicts the print of the uncorrected sRGB numbers for every analysed pixel.

### Changed
- The a*-b* outlines come from a denser sampling (the cube's edges, where the most saturated
  colours are, at 513 points each): no more jagged sRGB outline in the cyans and blues.

### Maintenance
- **Faster CI with the same checks**: the Swift tests that compute run in parallel (those that
  open windows still one after another, in a job of their own, and every listed test must have
  run exactly once); the app and the window snapshots are built in two more macOS jobs beside them; a commit already
  green on `next` is not built again on `main`, and its release publishes the app that was built
  and verified for it; documentation-only pushes run the Linux checks only. The very large image
  tests run at 2400 × 1600 on `next` and at full camera size (24 MP) before every release. The heaviest new
  sheet test renders a quarter-size sheet (same code, same checks).

## [0.0.15] - 2026-12-05
Fifteenth pre-release: two or four photos per sheet, the neutral grey behind the preview in every
theme, the scanner profile remembered. Not verified on physical prints.

### Added
- **Two or four photos per sheet** (inspector > Printing): the photos of the list go on the sheets
  in order, each scaled whole into its part of the sheet (turned if it lies the other way), never
  cropped or stretched, with a 2 mm white border between the photos and around them. The Postcard
  layout view shows the sheet; the status line counts sheets.
- **Neutral grey behind the photo in every theme**: the preview keeps the same middle grey
  (#777777, L* 50) around the photo in the light and dark themes too; an option in the inspector and
  in Settings > General, on by default. The neutral grey theme and the full-screen view use the
  same grey.
- **Scanner profile remembered**: the profile chosen in the validation assistant is proposed in
  every new session and can be chosen or removed in **Settings > Scanner profile**; the report
  records its name and SHA-256.

### Changed
- README: the beginning now explains the whole workflow and what the app does, and what you can
  do, for the best quality in colour and in scaling.

## [0.0.14] - 2026-12-05
Fourteenth pre-release: the interface redesigned. Not verified on physical prints.

### Changed
- **Interface redesigned** around the standard Mac layout: a sidebar with the photos (each says
  whether its corrected copy is ready or must be made again after a change of settings), the
  preview in the centre and an **inspector** on the right with the conversion, print and preview
  settings and the analysis of the photo; the actions are in the **toolbar** (Add, Generate,
  Print, Save, full screen, statistics, inspector).
- A **welcome screen** with the three steps replaces the empty preview until there is a profile
  and photos.
- **Menus and shortcuts**: File > Add Photos (⌘O), Generate Corrected Copies (⌘R), Save (⌘S),
  Print (⌘P); Help with the user guide, the release notes and a link to report a problem.
- **Themes**: neutral grey is now the default; Light and Dark are the alternatives ("Follow the
  system" is retired: a stored choice of it opens in neutral grey).
- One status line with a symbol for each kind of message (progress, done, warning, error); the
  conversion progress and Cancel are there, the toolbar stays still.
- Validation assistant: before each sheet a sheet of the window shows the Image Optimize setting
  in large type (ON in orange, OFF in grey) and says when it changes; the print order shows ON/OFF
  badges; shorter session titles; the session record follows the theme.
- Statistics: the mean and 95th-percentile labels of the histogram no longer overlap; table
  columns sized to their content. Settings: the profile row no longer squeezes its buttons.

### Maintenance
- CI renders the windows in the three themes and publishes them to the `ui-snapshots` branch on
  every push of `next`, for design review; the interface tests read the whole window, toolbar
  included.

## [0.0.13] - 2026-12-05
Thirteenth pre-release. Not verified on physical prints.

### Changed
- **Printing sends the printer's own raster.** The CP1500 reports a single resolution, 300 dpi,
  and takes 8-bit sRGB raster: each copy is now made into exactly that before it reaches macOS —
  1181 × 1748 dots for the borderless Postcard, placed on whole dots from the top-left corner,
  resampled only when its size differs (once, Lanczos in linear light), turned a quarter turn
  without resampling when it lies the other way, and tagged with the sRGB profile macOS uses for
  the printer. The print system has nothing left to scale or convert; a test prints a sheet to PDF
  and renders it at 300 dpi as the printer's filter does, and every dot is the picture's own.
- **The SELPHY and its borderless Postcard are proposed** in the print dialog, and the printer and
  paper chosen there are remembered for the next time.
- **The queue is checked before printing** (paused queue, no paper, ink cassette, printer not
  reachable, not accepting jobs; you can print anyway), and **each copy is followed** in the status
  line until it has come out, or the reason it stopped is shown. If the state cannot be read, printing
  works as before.
- **The validation assistant prints the sheets itself** (Print session > Print the sheets), in code
  order and through the same path as the Print button, so what is measured is what the app prints.
  Before each sheet it says how to set Image Optimize (and when it changes); it goes on only once
  the sheet has come out; the print order shows the printed sheets and an interrupted session
  continues from the first one not printed. Sheets printed another way can be marked as printed.
- The photograph sheets are made at the Postcard's own size (1181 × 1748) with the same resampler,
  so they are printed dot for dot.

### Fixed
- The files step still described the black-and-white photograph retired in 0.0.12.

## [0.0.12] - 2026-11-29
Twelfth pre-release. Not verified on physical prints.

### Changed
- **New test pictures in the validation assistant.** The four synthetic pictures are replaced by
  real photographs, which the eye judges against what it knows, and by a pattern that shows the
  problems objectively:
  - portrait among leaves (kept): light skin and greens, Adobe RGB;
  - portrait with flowers: deep skin, saturated reds and pinks;
  - Tuscan landscape: a sky from storm grey to deep blue, cloud highlights, wheat;
  - market: reds, oranges and yellows beyond the printer's gamut;
  - pattern: hue ramps from grey to the most saturated colours, skin and sky gradients, neutral
    ramp and wedge, shadow and highlight steps, the 24 ColorChecker patches; 16-bit linear
    ProPhoto RGB, rendered by `scripts/make-pattern-chart.py`.

  Sources and licences in `Packaging/TestPhotos/CREDITS.md` (also inside the app, and in the
  About window). A saved session that used the old pictures moves to the new ones, unless its files
  were already exported: then it is finished as it was printed.
- **One sheet per photograph: 10 sheets instead of 15.** The original and the corrected copy of
  each picture are printed in two halves of the same sheet (top and bottom, or left and right for
  an upright picture), so they share ribbon, head pass and paper and are compared side by side;
  which half is which is drawn at random and kept in the key, and the visual step asks which half
  is closer to the screen. The chart sheets stay as they were. A plan not yet exported is made
  again this way.

### Maintenance
- Work is checked on a `next` branch before it reaches `main`, so `main` is always green and a
  manual release is refused on any other branch (`Documentation/RELEASE.md`).
- `scripts/check-local.sh` runs what needs no Mac before pushing: the colour core and its tests,
  the Python tools, the translation table (`scripts/check-translations.py`) and the facts kept in
  more than one place (`scripts/check-consistency.py`: photo roles, chart variants, number of
  sheets, test pictures shipped, checked and credited); the last two also run in CI.
- Tests derive sheet counts from the roles and variants, read the pattern's layout from the file
  its script writes, and say where their empirical thresholds come from.
- The two largest source files are split, with no change in behaviour: the assistant's view by
  session (scanner, printing, measuring), and the session file into data, model and print set.

## [0.0.11] - 2026-11-28
Eleventh pre-release. Not verified on physical prints.

### Changed
- **Validation assistant, the scanner first.** The steps follow three sessions, grouped in the
  sidebar: the scanner (reference chart, scanner check), on any day before printing; the printing;
  and the measuring, at least 24 hours after printing. A saved session reopens at its first open
  step.
- Scan texts corrected: a 48-bit (16 bits per channel) TIFF **or PNG**, 300 dpi is enough, the
  output colour space embedded, the scanner profile applied once; the route verified on the owner's
  scanner (VueScan with its built-in conversion and ProPhoto RGB embedded, an ArgyllCMS
  curves-and-matrix profile chosen in the app) in the assistant, the user guide and
  `PHYSICAL_VALIDATION.md`. 15 sheets.

### Added
- **PNG scans** in the scanner check and the chart scans (also picked up from a folder by code).
- **ColorChecker again** (measuring day): the chart scanned again before the prints and compared
  patch by patch with the scanner check; above 1 ΔE00, or with the file saved differently, the
  assistant says that a setting of the scanning software or the scanner has changed.
- Each chart scan is compared with the ColorChecker scan (bits per channel, embedded profile,
  resolution) and flagged when it was saved differently; also in the report.
- **Diagnosis of the scanner check**: a cast in the greys, white and black too light or too dark,
  colours too saturated or too dull, clipped channels, an 8-bit or untagged file, each with the
  setting to look at; a table of every patch (measured and reference Lab, ΔE00).
- **Scanner profile self-check**: a profile that carries the patches it was made from (ArgyllCMS
  keeps them in the profile) is applied to them; one that cannot reproduce them, such as a
  matrix-only profile made from a TIFF, is flagged before any scan is measured.
- **How to set up the scanning software**: VueScan 9.8 settings (Input, Filter, Color, Output) and
  the ArgyllCMS commands for a scanner profile, in the scanner check.

### Fixed
- Preview, **Postcard layout**: the image placement control (Fit the whole image / Fill the paper)
  was squeezed into a slot narrower than itself, so it spilled past the left edge of the row and
  over the explanation next to it. It now takes its own width and the explanation wraps beside it.

## [0.0.10] - 2026-11-28
Tenth pre-release. Not verified on physical prints.

### Added
- **Built-in test pictures** for the physical validation, four synthetic ones: skin tones (six tones from
  light to deep, softly lit), foliage and sky, a low-key still life, a neutral grey still life with
  a 21-step wedge. Synthetic (rendered by `scripts/make-test-photos.py`, deterministic): free of
  rights, every tone known. 1800 x 1200 px (6 x 4 in at 300 ppi), sRGB PNG. In the assistant:
  **Use the built-in test pictures**; your own photographs can still be chosen.
- **A fifth photograph in the validation**: a real, copyright-free portrait among leaves, for skin
  and greens together in a real photograph. It comes with the app (667 x 1000 px, Adobe RGB, so it
  also exercises a source wider than sRGB, and a portrait-oriented sheet). The validation now prints
  15 sheets; sessions saved by earlier versions keep their photographs and get the new verdict row.

### Changed
- Full screen: each full-resolution layer computes only what it needs (no statistics; the sRGB copy
  only for the view without correction). The corrected view of a 24-megapixel photo appears about a
  third sooner (CI, 3 cores: 8.2 s -> 5.4 s); switching views reuses what was computed.

## [0.0.9] - 2026-11-28
Ninth pre-release. Not verified on physical prints.

### Fixed
- **The validation session could be lost without notice**: a session file that could not be read
  (damaged, or written by a later version) was replaced by a new session at the first change, and
  failed saves were silent. Now fields missing from an older file keep their defaults, a file that
  cannot be read is kept aside under a dated name and reported, and a failed save is reported
  until saving works again.
- The validation assistant renews the references (bookmarks) of files and folders that were moved
  or renamed, so that it keeps finding them.
- VoiceOver: completed steps were announced as "Selected"; gate results, the best intent, a photo
  that cannot be read and the full-screen close button now have labels; decorative icons are hidden.

### Changed
- Faster previews of photos with their own profile: the sRGB copy (the "without correction"
  simulation) is made from the pixels already decoded, on all cores, instead of decoding the file
  a second time (1400-pixel preview: 0.47 s -> 0.12 s for this step on the CI runner; at most one
  8-bit step of difference, in the comparison layer only).
- The full-screen view no longer decodes and keeps a second full-resolution copy of the original.
- Thread-safe caches use Swift's `Mutex`: their thread safety is now checked by the compiler.
- The profile is read in one place (`AppSettings.readProfile`); sandbox access to files goes
  through one helper.

### Tests
- Session storage (unreadable, older and future files, failed saves, moved files), the in-memory
  sRGB conversion (matches decoding again; strips do not change the result), VoiceOver labels,
  timings of the full-screen path by stage. 171 tests.

## [0.0.8] - 2026-11-28
Eighth pre-release. Not verified on physical prints.

### Fixed
- **Generating the corrected copies did nothing useful in the app**: the conversion started before
  access to the bookmarked printer profile was opened, so in the sandbox it could not read the
  profile and stopped with an error shown only in the status line. Access is now opened before the
  conversion (and by the conversion itself), and a failure is shown in an alert.

### Added
- Settings > **Temporary copies**: choose the folder for the generated copies (default: the system
  temporary folder). The app writes to a subfolder "SELPHY CP1500 Print temporary" there; if the
  folder cannot be reached, the system one is used and the status line says so.

### Changed
- The 24-hour clean-up removes only the app's own session folders (UUID-named) in its subfolder,
  nothing else.
- README brought up to date (printing, files and privacy, language setting, test suites).
- **Requires macOS 27.0 or later** (was 14). Built with Xcode 27.2 and Swift 6.4 in the Swift 6
  language mode (data races checked at compile time); deprecated APIs replaced. The minimum will
  move to macOS 27.2 once the CI runner can test on it.
- App state uses Swift **Observation** (`@Observable`) instead of `ObservableObject`: each window
  redraws only for what it shows. The interface language is observable too, so every open window
  changes language at once.

### Tests
- **Interface tests**: each window is opened in a real window and used through its accessibility
  tree (buttons, switches, radio groups, menus opened and items picked), checking what it shows
  and that the settings change; drawing-based checks that windows follow changes made elsewhere;
  observation tests for every model. 163 tests in all.
- "Generate test copies" is now **Generate corrected copies**, with a tooltip saying what it does
  and how many photos it converts; when it is disabled, the reason (no profile, no photos) is shown
  next to it.

## [0.0.7] - 2026-11-27
Seventh pre-release. Not verified on physical prints.

### Added
- **Print validation assistant** (menu Advanced): the physical test of
  `Documentation/PHYSICAL_VALIDATION.md` step by step, with or without a scanner. Test chart
  generated in the app (identical to `validation/charts/selphy_chart_v1.png`), files to print
  named by blind codes in random order with a separate key, print checklist and session record,
  scanner check on a clicked ColorChecker, automatic analysis of the chart scans (corner marks
  found in any orientation), blind visual verdicts on the photographs, report with the gates
  G1-G4 and the model's prediction, export compatible with the Python tools. The session is saved
  between launches.
- ColorChecker reference editions: Classic before November 2014 (default), from November 2014,
  2005, 1976, BabelColor average; SG before / from November 2014; import of your own values
  (CSV, CGATS / IT8 with LAB or XYZ). Also used by `validation/check_scanner.py`.
- Chart-scan analysis in the portable C core (`selphy_chart.c`), cross-checked against the Python
  reference on synthetic scans in CI.
- Statistics: a*-b* plot of the printer's gamut against sRGB with the photo's colours.
- Settings: drag an `.icc` file onto the profile row.
- `Documentation/USER_GUIDE.md`; README brought up to date.

### Changed
- Full-screen view: the view on screen is computed first at full resolution, then the others; the
  Original needs no correction and comes straight from the file.
- The preview's Original view shows the photo in its own colour space (wide-gamut files are no
  longer clipped to sRGB).
- Statistics histogram rebuilt (explicit bars and axes) to avoid the two Charts log warnings.

### Tests
- Input matrix: 16-bit precision, linear 16-bit input, Display P3 sources, 24-megapixel export
  timing.

## [0.0.6] - 2026-11-25
Sixth pre-release. Not verified on physical prints.

### Added
- Statistics: "ΔE00 distribution" scope for the selected photo, like a waveform. Each vertical
  line is the distribution of the predicted ΔE00 of the pixels in one strip, brighter where
  there are more pixels (log scale), coloured by ΔE00 band, with median and 95th-percentile
  lines and guides at 1, 3 and 6. The horizontal axis can be the image width, the image height,
  the lightness L* (which tones print worst) or the hue (which colours; pixels without a
  definite hue are left out). With width or height, the strip under the pointer is marked on
  the preview in the main window.

## [0.0.5] - 2026-11-25
Fifth pre-release. Not verified on physical prints.

### Added
- Interface theme in Settings: follow the system, light, dark, or neutral grey. The neutral grey
  theme takes its values from darktable 5.6's "elegant grey" theme: panels #6A6A6A, a middle grey
  #777777 (L* 50, no chroma) behind the photo, grey controls without the accent colour; it
  applies to all windows and to the system dialogs.

- Full-screen view (toolbar button, View menu, Shift-Command-F; off until called): the photo at
  full resolution on darktable's middle grey (#777777, L* 50), with the same soft-proof as the
  preview. Keys 1-4 for Original / Without / With correction / Compare, S side by side, Z fit or
  100% (one image pixel per screen pixel), +/- and pinch to zoom, drag or scroll to move, left and
  right arrows for the previous/next photo, I to hide the indications, Esc to close. At the bottom,
  thumbnails of the loaded photos to jump to one; the indications hide themselves after 2 seconds.
  The reduced preview appears at once and is replaced by the full resolution when ready; only the
  last two photos are kept at full size, and everything is freed on closing.
- The preview options (paper white, monitor black) are remembered and shared with the full-screen
  view.

### Fixed
- The Statistics window had no background of its own: its light-mode snapshot came out dark.

## [0.0.4] - 2026-11-25
Fourth pre-release. Not verified on physical prints.

### Changed
- Statistics is now a window of its own instead of a sheet: resizable, it can stay open next to
  the preview and follows the previewed photo; a click in its table selects the photo in the
  main window. Sortable columns, histogram coloured by dE00 band with mean and 95th percentile
  marked, best rendering intent highlighted with a "Use" button, progress counter, tooltips on
  the metrics.
- Settings: the rendering intent is also shown next to black point compensation (same setting
  as the main window); "Show in Finder" for the profile.
- About window: credits and the full LittleCMS licence text (also included in the app bundle).

### Performance
- Moving the pointer over the preview redraws only the readout line (in the Dark zones and Out
  of gamut views the highlighted share was recomputed over every pixel at each move).
- The analysis computes the Lab values once (new core function `selphy_analyze_photo_lab`):
  about a third less work per photo and per intent change; results are identical.
- Statistics: each photo is decoded once for the three intents, several photos are analysed at
  the same time, and results are kept while the app is open (reopening the window is instant).
- Thumbnails are cached.

### Fixed
- Preview caches identified ICC profiles by length and first 80 bytes only: two different
  profiles with the same header could share cached results. They now use a SHA-256 digest.

## [0.0.3] - 2026-11-25
Third pre-release. Not verified on physical prints.

### Added
- Statistics window: deviation distribution of the selected photo (histogram, median and
  percentiles, shares above thresholds, split by lightness zone), table of all loaded photos,
  comparison of the three rendering intents with a suggestion, CSV and PDF export.
- Preview views: Dark zones (shadows the printer cannot reproduce, adjustable margin), Out of
  gamut (adjustable chroma loss), Postcard layout (Fit/Fill with the cut part dimmed); adjustable
  dE scale with a colour legend; zoom 100/200/400%; readout of the colour under the pointer
  (original and predicted Lab, dE00).

### Fixed
- The Settings button in the toolbar did nothing (macOS 14+).
- Thumbnails stayed on the placeholder for some photos: access to listed photos is now held,
  with fallbacks and a warning icon on failure.

### Changed
- CI: actions/checkout and actions/setup-python updated to v7 (Node 24).
- CI: actions/upload-artifact v7, actions/download-artifact v8 and softprops/action-gh-release v3 (Node 24; removes the Node 20 deprecation warning). Note: the release job with these versions is first exercised by the next release.

## [0.0.2] - 2026-11-24
Second pre-release. Not verified on physical prints.

### Added
- Print… button: sends the generated copies to the macOS print dialog (AirPrint), fit/fill
  placement, one sheet per image, notice about printer-side Image Optimize.
- New window layout: photo list with thumbnails (hideable, drag and drop) next to a large
  preview; choose which photo the preview shows; bottom bar with the main options; Settings
  window (Cmd-,). Default size 980 x 680.
- App icon.
- Dark mode: the main pane now has its own appearance-aware background (it rendered white under
  light text in the dark-mode snapshot).
- App quits when its window is closed (it no longer stays running in the background).

## [0.0.1] - 2026-11-24
First pre-release. Not verified on physical prints and not yet checked by the owner on a Mac.

### Added
- Colour pre-correction of photos for the Canon SELPHY CP1500 through the Farbenwerk ICC
  profile (vendored LittleCMS 2.20); the corrected values are tagged sRGB.
- Inputs: JPEG, JPEG XL, PNG, TIFF (embedded profiles honoured; greyscale, CMYK and Lab
  converted to sRGB first). Output: PNG (lossless, default) or JPEG.
- Print preview: original, predicted print without and with correction, split comparison,
  ΔE map, paper-white simulation, per-photo checks (not reproducible colours, shadows,
  black-and-white tint). In-memory cache for fast option changes.
- Saving corrected copies to a remembered folder (never overwrites or deletes), progress and
  cancellation, profile report restored at launch.
- Sandboxed `.app`, ad-hoc signed, not notarised.
- Interface in English (default) or Italian, selectable in the app.

### Known limitations
- Preview and corrections are model-based; no physical print has validated them yet.
- Printing from the app is not available yet; copies are saved and printed by other means.
- No app icon.
