# Project roadmap (v2)

Working plan for `selphyC1500print`. The repository is the source of truth; update this file whenever a task is completed, deferred or blocked. Every item is labelled by evidence level: **implemented** (code exists), **tested** (automated test passes in CI), **validated** (confirmed on physical prints).

## Goal

A native macOS utility that pre-corrects photos for the Canon SELPHY CP1500 using the Farbenwerk CP1500 ICC profile, with a transparent, reproducible colour pipeline and safe handling of originals. The colour model comes from the vendor (Farbenwerk profile); the physical track (P) checked it on real prints, measured with a scanner, and the owner confirmed every physical and real-Mac check (2026-12-08): the "experimental" label is dropped for 1.0.

## Where the project stands (2026-12-09, release 1.0.3)

The plan beyond the pre-releases (1.0, 1.1, 1.2 and the non-goals) is under "Future releases", after the milestones.

- Implemented and tested in CI: the whole software path. Correction in the portable LittleCMS core (16-bit, result tagged sRGB); soft-proof preview and analysis tools (dE00 maps, statistics, gamut plots); saving the corrected copies without touching the originals; printing as the printer's own 300 dpi raster through the macOS print dialog, one, two or four photos per sheet; the print validation assistant; inputs JPEG, JPEG XL, PNG, TIFF, HEIC/HEIF, AVIF and WebP. Last CI on `next`: 204 macOS tests, 0 failures, plus the Linux core suite.
- Validated on physical prints (track P): the first session (2026-12-07, scanner-measured, one sheet per variant) shows the correction helps (paired -2.2 dE00 on two pairs), Perceptual stays the default and Image Optimize must stay off; the remaining checks (route, borderless border, black-and-white) and every check on a real Mac were confirmed by the owner on 2026-12-08. Evidence level: a scanner with a ColorChecker-made profile, not a spectrophotometer; the known offset from the profile's model is recorded below.
- The Farbenwerk profile (`ICC-Profile165-CP1500c.icc`, ICC v4.3) is committed at the repository root and included in the app, with Farbenwerk's written permission (2026-12-08; free, non-commercial, with a credit): see "1.0c". CI uses the committed copy.
- 1.0.0 released on 2026-12-08 (owner's go-ahead); next are 1.1 and 1.2. The checks once listed here are closed just below.

## Open items at a glance

All closed (owner, 2026-12-08: "the checks are all OK"). Kept as the record of what was checked.

**On a real Mac (not verifiable in CI): passed**
- Preview panel, slider, wide-gamut (P3) display profile, speed on large photos (M3.1).
- Sidebar selection and vibrancy, toolbar glass, the assistant's selected row (M3.4); window size, Italian fit, Statistics window size and position, grey theme contrast, full screen on large files and second screens (M5, M5c).
- The assistant's whole flow and its scanner-first steps (M3.3, M3.3b); thumbnails that stayed on the placeholder (M5b).
- Sandbox: bookmarks and the read-only CUPS bridge (M3.2, M4).

**On print day (track P): passed**
- Image Optimize: off, and whether it affects AirPrint jobs at all.
- Route equivalence: the same corrected chart through the app and through Preview gives indistinguishable sheets (M4).
- The 2 mm border of two and four photos per sheet survives the borderless trim (M3.5).
- What the app recommends for black-and-white photos (M3.1b); the "out of gamut" overlay against real prints (M5b).
- Physical validation of the correction; the "experimental" label dropped (M6).

**From the owner: closed**
- Printer settings: no separate vendor instructions are needed; the settings established and checked on print day are written in `Documentation/PRINT_SETTINGS.md` (M4).
- The ProPhoto TIFF fixture: open-source licence (owner, 2026-12-08) (M0).

**Dropped (owner decision, 2026-12-06)**
- Raising the minimum to macOS 27.2: the minimum stays macOS 27.0.
- The idea of showing the scanner target's patches against the printer's gamut in the validation assistant.

## Findings (CI run 76, commit 8a9742c)

Measured with the real profile on a 32-patch sRGB chart; errors are raw 8-bit code differences between ColorSync and LittleCMS.

- **Relative colorimetric, BPC off:** engines agree (mean 0.59, p95 1, max 3).
- **ColorSync ignores BPC on the destination (printer) entry:** with BPC only on the destination, ColorSync's output is byte-identical to no BPC. Only the source entry has any effect, and its result matches neither LittleCMS BPC off (mean 10.7) nor on (mean 8.8). The production code sets both entries, so it behaves as "source entry only".
- **LittleCMS semantics are well defined:** in a two-profile chain only the second BPC entry matters; the printer's relative-colorimetric black point is L* = 13.2, so BPC on remaps a large part of the shadow range (81 of 96 bytes change).
- **Perceptual:** all four LittleCMS BPC combinations give identical output, consistent with LittleCMS forcing BPC for ICC v4 perceptual transforms (printer black L* = 3.14, the v4 perceptual reference black). ColorSync with BPC off lands within mean 1.52 / max 11 of it.

Interpretation (engineering inference, not print-validated): the BPC toggle in the UI has no specifiable meaning under ColorSync, while LittleCMS gives documented behaviour. This pushes Decision 3 toward LittleCMS; the DeltaE harness in M1 confirms or refutes it.

## Decisions taken in this revision

1. **Physical validation is a non-blocking track (P).** The owner cannot print comparisons yet and trusts the vendor's profile and settings, so software work proceeds on that assumption. Track P stays in the plan and is picked up whenever prints become possible; nothing is allowed to claim colour accuracy before then.
2. **Measure in colour, not in raw codes.** Raw 8-bit RGB differences are meaningless where the B2A tables are steep. The metric is DeltaE2000 in Lab. Besides comparing engines, use the profile's own forward model as the closed-loop check: `intended Lab = source -> Lab`, `predicted print Lab = printer A2B(output RGB)`; the DeltaE00 between them (in-gamut patches) says how good a pre-correction is without any second CMM.
3. **Engine decision gate (M1).** ColorSync is not assumed to stay the production engine. If ColorSync cannot reproduce documented, predictable BPC and v4 perceptual behaviour (hypothesis to check: LittleCMS forces BPC for v4 profiles with perceptual/saturation intents, ColorSync with BPC off may not), switch production to LittleCMS (MIT licence, deterministic, 16-bit/float pipeline, runs on any CI) and keep ColorSync as a cross-check only.
4. **Research probes are not product tests.** BPC placement probes and black-point inspection move out of the main suite (separate target or opt-in env var) and report numbers instead of asserting arbitrary limits. Product tests assert behaviour with justified tolerances.
5. **Tolerances follow the metric.** "Never widen thresholds" is dropped; thresholds are defined once, in DeltaE00, with a stated reason, before looking at results.

## Milestones

### M0 - Honest baseline (small, first)
- [x] Fix README, VALIDATION_PLAN, `.gitignore`: describe the committed profile truthfully; CI uses the repo copy (download step removed).
- [x] No Homebrew dependency any more (LittleCMS vendored). [x] CI toolchain recorded (2026-11-27): runner macOS 27.0.1, Xcode 27.2 (27B52), Swift 6.4.2, macOS 27.2 SDK.
- [x] Known ColorSync/LittleCMS divergences recorded as strict expected failures (thresholds unchanged, still reported, test fails if they start passing); CI publishes test numbers as annotations. Replaced by the DeltaE metric in M1.
- [ ] Unused asset: the 6 MB ProPhoto 32-bit TIFF (`Tests/Fixtures/portrait_leaves_32bit_linear_prophoto_rgb.tif`) is referenced by no test and stays in the repository by owner decision (2026-11-27, see M2); its licence is still to be confirmed.

**Exit:** green CI on a clean checkout; docs match reality.

### M1 - Colour engine decision (done)
- [x] DeltaE2000 harness: printer A2B forward model vs intended Lab (`selphy_printer_predict_lab`, `selphy_source_to_lab`, `selphy_delta_e2000`).
- [x] BPC discrepancy resolved from the LittleCMS source (`cmscnvrt.c`): BPC entry `i` acts between profile `i-1` and `i`, so only the printer entry matters in a two-profile chain; BPC is forced for ICC v4 profiles with perceptual/saturation, never applied for absolute colorimetric. The UI toggle is therefore disabled where it has no effect.
- [x] Decision: **LittleCMS is the production engine** (vendored lcms2.20, MIT). ColorSync is removed: its BPC cannot be specified (destination entry ignored, source entry matches neither LittleCMS setting).
- [x] Portable core `SELPHYColorCore` (C) with its own Linux/CMake test suite; Swift is a thin shell. Mutation-checked: injected defects (BPC always on, wrong intent table, wrong rounding) are detected.
- [x] Real defect found and fixed by the new tests: a truncated printer profile was silently accepted (LittleCMS reads lazily); the ICC declared size is now validated.
- [x] macOS CI green for the Swift shell (run 81: 19 tests, 0 failures; Linux core job green). End-to-end through the real pipeline and the profile's own model: mean deviation 9.25 -> 3.08 DeltaE2000; neutral steps and skin tones 0.0-0.5.

**Evidence (core tests, real profile, 32-patch sRGB chart, relative colorimetric, BPC off):** optimised vs exact pipeline mean 0.03 / max 0.20 DeltaE2000; through the profile's own model the correction reduces the mean deviation from 9.25 to 3.00 DeltaE2000, neutral steps (L* >= 27) and skin tones land within 0.35, no patch is worse than uncorrected. The remaining error is outside the printer gamut (saturated primaries, about 10 DeltaE2000) or near black (the printer's black is L* 17.9, relative; 2.8 on the v4 perceptual scale). This is a statement about the model, not about prints.

**Exit:** one production engine, documented BPC semantics, DeltaE00 tolerances recorded in the tests.

### M2 - Pipeline hardening
- [x] 16-bit internal processing in the core (single final rounding); lossless PNG output as a precaution.
- [x] Real JPEG penalty measured (CI, macOS 27, 96x64 textured image with +-8 noise, dE00 through the printer's A2B, corrected PNG vs the same re-encoded as JPEG): quality 0.98 mean 0.66 / max 4.1; 0.90 mean 0.73 / max 4.4; 0.80 mean 0.84 / max 4.5. The mean is comparable to the colour residual of the correction itself, so PNG stays the default and JPEG stays an explicit, labelled option (quality 0.98). The earlier suspicion that JPEG caused 5-11 dE errors was wrong: it was a test bug (CoreGraphics bottom-left origin).
- [x] 16-bit decode of the source for every input, including EXIF-rotated images (orientation applied while writing the converted pixels, no thumbnail API); alpha composited on white; input JPEG/JPEG XL/PNG/TIFF; output PNG (default) or JPEG (quality 0.98).
- [x] EXIF orientations 1-8 verified pixel by pixel against the geometric definition (lossless TIFF fixtures).
- [x] Output resolution: the source DPI is carried over (axes swapped for orientations 5-8); nothing is invented when the source has none.
- [x] Source handling: embedded Adobe RGB honoured; grayscale, CMYK, Lab and indexed sources are converted to sRGB by Core Graphics and then corrected (reported in the UI); other colour models are rejected with a clear error. A JPEG without an ICC segment is treated as sRGB; note that ImageIO reports sRGB for such files, so they cannot be told from tagged sRGB and no "assumed" warning can be given for them.
- [x] Memory bounds: 100 MP cap checked before any allocation (unit-tested); the 16-bit working buffer is released after conversion.
- [x] Per-pixel packing loops replaced: rows are converted in blocks, in parallel (the transform is lock-free: no cache, no shared scratch), with unaligned 16-bit loads.
- [x] CI records the macOS / Xcode / Swift versions.
- [x] Validation-matrix gaps closed in 0.0.7 with synthetic fixtures (`InputMatrixTests`): 16-bit precision, linear 16-bit input, Display P3 source, 24-megapixel export timing. (The unused ProPhoto 32-bit TIFF fixture is left aside: owner decision, 2026-11-27; its licence is open source, owner, 2026-12-08.)

**Exit:** the validation matrix in `VALIDATION_PLAN.md` is fully automated and green.

### M3 - Real application
Order of work: M3.1 preview first (it is also the tool to judge the correction without printing), then the bundle, then the rest.

**M3.1 Soft-proof preview (model-based) - implemented, to be checked on the owner's Mac**
- [x] Core: `selphy_preview_create/apply_rgb8/free` (printer profile as input device profile -> display profile; relative colorimetric, optional paper-white simulation = absolute, optional black stretch; out-of-display-gamut pixel count). Portable C, tested on Linux (mutation-checked: BPC entry, paper white, gamut count). A printer profile is rejected as display profile.
- [x] Core tests, results: preview vs the independent A2B Lab model <= 0.54 dE00 (neutrals, skin); with correction the preview is 3.0 dE00 from the original, without 9.0 (same figures as the model check); paper white 255/255/255 relative vs 240/240/245 absolute; the printer's black shows as a lifted dark with a bluish cast (17/36/51), 0/6/36 with the black stretch; 213 of 729 device colours fall outside sRGB, the neutral axis never does.
- [x] Swift: `PreviewService` (reduced-size decode through the export code path, EXIF orientation, corrected vs uncorrected device values, display profile with sRGB fallback), `PreviewPanel` (Original / Without / With correction / Compare with a draggable divider, re-rendered when photo, intent, BPC or options change). macOS CI: preview with correction 3.05 dE00 from the original, without 9.00; size reduction, orientation, display fallback and no-clipping-for-neutrals tested.
- [x] Display profile: taken from the screen's ColorSync profile, sRGB fallback if unusable.
- [x] UI wording: simulation from the printer profile, not a print proof, not validated with physical prints; out-of-gamut share shown when above 0.5%.
- [ ] Owner check on a real Mac (not verifiable in CI): the panel layout and the slider, the display profile of a wide-gamut screen (P3), responsiveness on a large photo.
- [x] The preview's Original view now shows the file in its own colour space (0.0.7): a wide-gamut source is no longer clipped to sRGB.
- [ ] Known limit: the gamut-clipping count is best effort for display profiles that clip in float.

**M3.1b Colour details and per-photo checks - implemented, to be checked on the owner's Mac**
Measured on the real profile, corrected neutral ramp (model, predicted print vs intended appearance):

| Rendering | Shadows | Neutrals |
|---|---|---|
| relative, BPC off | source levels 0-45 (of 255) all print as the darkest tone, L* 17.8, slight blue cast (C* ~4); separation is lost | from level 50 (L* ~21) upwards C* <= 0.9, dE00 < 1 |
| relative + BPC | levels 0-20 still collapse; separation from level ~30; dE00 3.6-6 in the shadows | C* <= 0.3 from level 40 |
| perceptual | no collapse, smooth compression; tones lifted by 3-7 L* | C* up to 3.7 in the shadows, ~1-1.6 in the mid tones |

Correction of an earlier statement: the darkest the printer can print is L* 13.2 (device RGB 0,0,0), but with a strong blue-cyan tint (about 17/36/51 on screen); the correction does not use it and aims at about L* 17.8, nearly neutral (device 31/19/0). That is the "darkest tone" used by the checks. LittleCMS's black point estimate (13.2) matches the device black, it is not an error.
- [x] Core `selphy_analyze_photo` (dE00 mean/p95/max, share not reproducible > 3, darkest tone, share below it, neutral share and residual chroma, per-pixel dE map); Linux tests (independent recomputation of the dE map, shadow share and darkest tone; uncorrected vs corrected neutral tint); mutation-checked (dE threshold, shadow threshold, chroma taken from the wrong image).
- [x] Swift: stats, translucent dE heat map ("Mappa dE" view), collapsible "Dettagli colore" panel (meaning of the three views, source profile and interpretation, display profile, checks, black-and-white note). CI: grey/red/dark-grey stats, heat map, descriptions.
- [x] Measured relative + BPC vs perceptual vs relative on shadows (table above).
- [ ] Decide what the UI recommends for black-and-white photos (needs a print to judge shadow detail against neutrality; for now the panel only reports residual tint and the share of shadows below the darkest tone).
- [x] Preview speed: `PreviewSession` keeps the stages in memory (decoded and corrected buffers, checks and dE map per photo/intent/BPC/profile, the printer-to-display transform, the two renderings; LRU 3/6/8 entries; invalidated by the file's modification date read from the file system - a test caught that `URL` caches it). The checks and the dE map run on a copy reduced to 512 px, the out-of-gamut share on the same sample. CI runner, 3000x2000 source: 6.0 s before, now 1.9 s cold, 0.8 s when only a display option changes, 5 ms for an identical request. Counters in the tests assert that nothing is recomputed that should not be.
- [x] a*-b* plot of the printer gamut versus sRGB with the photo's colours (Statistics window, 0.0.7).

**M3.2 Application shell**
- [x] `.app` bundle: `scripts/make-app.sh`, `Packaging/` (Info.plist, sandbox entitlements incl. bookmarks.app-scope), ad-hoc signed in CI, signature/plist/entitlements verified, zip uploaded as artifact. No notarisation (owner decision, no Developer ID; see `Documentation/RELEASE.md`); app icon still missing. Sandbox behaviour must be checked on a real Mac.
- [x] Save the corrected copies to a user-chosen folder ("Salva in una cartella..."): `ExportService` only adds files (existing names get " 2", " 3"), never overwrites or deletes, removes only what the failed call itself created; temporary copies stay until the 24-hour cleanup; outputs are named `<name>_SELPHY.<ext>`; the settings used are shown. Tested (clash, repeat, partial failure, not a folder).
- [x] Remembered save folder (bookmark, "Salva in <cartella>" / "Salva in un'altra cartella..." / "Dimentica"; an unreachable folder asks again); progress (n/total) and "Annulla" (checked between photos, leaves no temporary folder, sources untouched); profile report shown again at launch. Tested: bookmark round trip, progress sequence, cancellation.
- [x] Input scope: JPEG, JPEG XL, PNG, TIFF; HEIC/HEIF, AVIF and WebP added on request (2026-12-06), read from the file's primary image; HDR (PQ/HLG) images refused with a message.
- [x] UI language: English by default, Italian selectable in the app (`Localization.swift`, `ItalianStrings.swift`; a test checks that every text used in the code has an Italian entry with matching placeholders).

### M3.3 - Guided validation assistant (built in 0.0.7, before the first real session at the owner's request, 2026-11-27)
- [x] Wizard in the app (menu Advanced > Print validation assistant) built on `Documentation/PHYSICAL_VALIDATION.md`: mode, reference chart, files to print with blind codes in random order (print order + separate key), print checklist and session record, scanner check, chart scans (folder matching by code), photographs (blind visual verdict by code), report with the gates and export. The session is saved (Application Support) so printing and scanning can happen on different days.
- [x] The analysis algorithms (corner marks, homography, patch sampling) are in the portable C core (`selphy_chart.c`) and cross-checked on Linux against `validation/analyze_scan.py` on synthetic scans (same marks within 1e-6 px, samples within one 16-bit step); summaries, gates and report text follow `analyze_scan.py` / `report.py` (numpy percentiles, rounding), and exported results use the Python tools' format.
- [x] **Audience: all users**, under the Advanced menu, with a scanner-less mode (visual side-by-side comparison of original/corrected prints).
- [x] **Selectable reference chart and edition**: ColorChecker Classic before November 2014 (**default, the owner's chart**), from November 2014, 2005 data, 1976 original (Bradford-adapted to D50), BabelColor average; ColorChecker SG before / from November 2014; import of the user's own values (CSV / CGATS LAB or XYZ). Values from X-Rite / BabelColor via colour-science (BSD), provenance in `validation/references/`; the report states the reference used.
- [x] Scanner side: own scanner profile (embedded or separate); the check compares with the other available profile and warns when the profile looks applied twice or not at all; its mean error sets how small a difference the report interprets.
- [ ] Owner check on a Mac, then on print day: the whole flow with real prints and scans; adjust the procedure from experience.

### M3.3b - Validation assistant, scanner first (owner requests, 2026-11-28; done in 0.0.11, to be checked on a Mac)
- [x] PNG scans accepted in the scanner-check and chart-scan steps (the decoder already reads 16-bit PNG; only the file choosers are TIFF-only).
- [x] Scan texts corrected in the assistant, the user guide and `PHYSICAL_VALIDATION.md`: 16-bit TIFF or PNG, 300 dpi is enough (chart patches about 150 px, the centre 60% sampled); two valid routes for the scanner profile. Recommended, as verified by the owner on 2026-11-28: VueScan with Scanner color space Built-in, Color balance None, output ProPhoto RGB embedded, 48-bit TIFF; the scanner profile built with ArgyllCMS on such a scan (`colprof -as`, shaper+matrix) and chosen in the app (ColorChecker check 2.82 dE00 mean, 3.96 max; VueScan's own conversion alone 3.49). The other route, a profile applied inside VueScan, only works with a profile made by VueScan's Profile scanner. VueScan cannot write device RGB; its raw files skip the colour settings. Sheet count 13 -> 15.
- [x] Scanner check moved first: three sessions. (1) Scanner, any time: introduction, reference chart, scanner check. (2) Printing: files, print session. (3) Measuring, at least 24 h later: ColorChecker again, chart scans, photographs, report. Saved sessions reopen at the matching step.
- [x] Every chart scan compared automatically with the ColorChecker scan (bit depth, embedded profile, resolution), with a warning when they differ; the ColorChecker scanned again on measuring day (owner's choice: proposed by the app, step "ColorChecker again"), compared patch by patch with the scanner check (same settings within 1 dE00).
- [x] Scanner check diagnosis: neutral row cast (colour balance, per-channel brightness), white and black L* (curve, brightness, levels), chroma ratio measured/reference (saturation, colour space), clipped channels, 8-bit or untagged files; per-patch table with measured and reference Lab.
- [x] Scanner profile self-check: when the chosen scanner profile carries its own measurements (ArgyllCMS profiles keep them in the `targ` tag), re-apply the profile to them and warn when it does not reproduce them (owner's first profile: matrix-only with linear curves, built on gamma-encoded TIFF data, 18 dE00 on its own patches; a shaper+matrix fit of the same data gives about 2). Also warn on matrix-only profiles with identity curves.
- [x] VueScan help in the scanner-check step: the settings for VueScan 9.8 (Input, Color, Output tabs), how to build the scanner profile with ArgyllCMS (`scanin` with the `ref` files' full paths, `colprof -as`, not matrix-only), and the principle for other scanner software (profile applied once, output profile embedded).
- [ ] Open: owner check on a Mac of the new steps (sidebar by session, the help, the diagnosis and the per-patch table, the second ColorChecker).

### M3.4 - Interface redesign (owner request, 2026-12-05; released in 0.0.14)
- [x] Standard Mac window: sidebar with the photos and the state of each corrected copy (drawn selection in the theme's colour, arrow keys, Delete), preview in the centre, inspector column with the conversion, print and preview settings and the analysis of the photo, actions in the toolbar; welcome screen with the three steps; one status line with a symbol per kind of message.
- [x] File menu (Add Photos ⌘O, Generate ⌘R, Save ⌘S, Print ⌘P) and Help menu (guide, release notes, report a problem).
- [x] Themes: neutral grey by default (for judging colours), Light and Dark; "Follow the system" retired.
- [x] Assistant: Image Optimize sheet before each sheet, ON/OFF badges in the print order, session titles that fit the sidebar.
- [x] Visual review in CI: the windows rendered in the three themes and published to the `ui-snapshots` branch on every push of `next`; the interface tests read the whole window, toolbar included.
- [ ] Check on a real Mac: sidebar selection and vibrancy, toolbar glass, the assistant's selected row (the CI rendering cannot draw them).

### M3.5 - Several photos per sheet, grey surround, scanner profile (owner requests, 2026-12-05; released in 0.0.15)
- [x] 2 or 4 photos per sheet: equal parts of the printer's raster with a 2 mm white border between and around them; each photo scaled whole (one side fills its part, the other keeps the proportions), turned losslessly if needed, never cropped or stretched. Tested in CI on the raster and on the print operation.
- [x] The same middle grey (#777777) behind the photo in the main preview in every theme; option on by default.
- [x] Scanner profile remembered between sessions (security-scoped bookmark in the settings, also chosen in Settings); its SHA-256 kept in the session and written in the report.
- [x] README: workflow and best-quality steps (colour and scaling) at the beginning.
- [ ] Check on a real printer: the 2 mm border survives the borderless trim; two and four photos per sheet print as the layout view shows.

### M3.6 - Gamut slice and selection on the preview (owner request, 2026-12-06; released in 0.0.16)
- [x] Lightness-chroma slice of the printer's and sRGB's gamuts at a chosen hue, with the photo's colours of that hue.
- [x] Hue sector and lightness-chroma region selected in the Statistics window, highlighted on the main preview (the rest dimmed).
- [x] Arrows from the photo's colours to the predicted print, with and without correction (per-pixel uncorrected prediction in the analysis maps).

### M4 - Print submission (no longer gated on physical prints)
- [x] Verified facts (Canon manual, 2026-11-24): the CP1500 has no macOS driver and prints from a Mac through **AirPrint** (USB or Wi-Fi), paper sizes L / Postcard (100 x 148 mm) / Card. The only setting that touches colour is **Image Optimize** (Setup > Print settings on the printer; automatic brightness/contrast correction; On by default; resets to default at power-off). Canon documents the Print settings for memory cards / USB flash drives and does not say they apply to AirPrint jobs: open question, answered by variant V3 vs V1 of the physical test. The app must tell the user to switch Image Optimize off, that it resets at power-off (Auto power off can be disabled in Printer Setup), and cannot set it itself.
- [x] Printer settings written in `Documentation/PRINT_SETTINGS.md` (2026-12-08): no separate vendor instructions exist or are needed; the file records the settings established from the Canon manual, the printer's AirPrint attributes and the print-day results (Image Optimize off, Postcard, sRGB pass-through, no second conversion, no scaling).
- [x] (4a, done, CI green; untested on a real Mac/printer) Route: the macOS system print dialog (AirPrint is the only path; a Canon driver does not exist), sizing/fit/borders for 100 x 148 mm (Postcard); job status, errors, cancellation; temp-file lifetime. Direct IPP is a later option only if the dialog proves insufficient.
- [x] (4a) A notice shown before printing (Image Optimize off, Postcard, no scaling), can be silenced; `com.apple.security.print` entitlement added. The "experimental" wording was dropped for 1.0 (2026-12-08).
- [x] Route-equivalence check on the first print day (Track P; passed, owner, 2026-12-08): the same corrected chart printed through the app and through Preview/Canon's app must give indistinguishable sheets, otherwise the route alters colour. Since 0.0.13 the validation sheets are printed through the app's own path, so the measured route is the app's.
- [x] (4c, owner request, 2026-12-05) Print path reworked from the printer's own description (AirPrint attributes of the owner's CP1500: 300 dpi only, 8-bit sRGB raster or JPEG, Postcard with border or borderless; colour profile of the queue "sRGB Profile.icc"): the picture is sent as the printer's raster (PrintRaster: 1181 x 1748 dots for the borderless Postcard, whole dots from the top-left corner, resampled only when needed with Lanczos in linear light, turned losslessly), tagged with the queue's own sRGB profile. Tested in CI: the print job, written to PDF and rendered at 300 dpi in that profile, carries every dot unchanged. The SELPHY and the borderless Postcard are proposed and the printer and paper remembered; the queue is checked before printing and each sheet followed until printed (read-only CUPS bridge; to be checked inside the sandbox on a real Mac). The assistant prints the validation sheets itself through this path. Released in 0.0.13.

### M5 - Window redesign and app icon (after M4)
Owner feedback (2026-11-24, screenshot of release 0.0.1): the window is unattractive, unprofessional and badly sized.
- [x] Observed defects fixed in the first pass (pending the owner's look at a real window): default size 980 x 680 (minimum 760 x 520, was 900 tall); large preview that grows with the window; controls moved to one bottom bar (intent, format, generate) with explanations as tooltips; profile, BPC, language and print notice moved to a Settings window (Cmd-,).
- [x] Layout chosen by the owner (proposal A, 2026-11-24): two panes. The left column lists the photos with thumbnails, can be hidden (toolbar button or Ctrl-Cmd-S, remembered) and chooses which photo the preview shows; drag and drop of photos onto it; keyboard/VoiceOver labels on the rows; light and dark mode.
- [ ] Still to do for M5: owner review of the CI snapshots (artifact `window-snapshots`, English/Italian, light/dark, sidebar hidden, Settings) and fixes; remembered window size check on a Mac; drag and drop of the profile; Italian fit check on the real window.
- [x] Review loop: a test renders the window in several states (`WindowTests.testRenderWindowSnapshots`, enabled by `SELPHY_SNAPSHOT_DIR`) and CI uploads the images as the `window-snapshots` artifact (the step never fails the build).
- [x] App icon (owner chose "printout coming out of a printer", 2026-11-24): original artwork drawn by `scripts/make-icon.py`, delivered as `Packaging/AppIcon.icns` (all standard sizes), named in Info.plist, copied by `make-app.sh`, checked by `verify-app.sh` and by a test.
- [x] Defect (reported 2026-11-24): closing the window left the process running with no way to reopen a window (the "New Window" command is removed). Fixed: the app quits when its last window closes (`AppDelegate`, tested).

### M5b - Analysis tools (owner requests, 2026-11-24, after trying release 0.0.2)
- [x] Bug (fixed in 0.0.3): the gear button in the toolbar did nothing (the "showSettingsWindow:" responder action no longer works on macOS 14+): now uses `@Environment(\.openSettings)`.
- [x] (done in 0.0.3, to be checked on a Mac) Colour-deviation statistics for the loaded photos (beyond the current mean / 95th percentile / shares): dE00 histogram, median/max, shares above user-chosen thresholds, split by lightness zones (shadows, mid-tones, highlights); a summary table across all loaded photos to spot the problematic ones.
- [x] dE map with a user-adjustable scale (low and high dE for the colour ramp, with a legend) instead of the fixed 1 / 3 / 6.
- [x] "Too dark" overlay: highlight the pixels darker than the darkest tone the printer reproduces (merged or compressed shadows), with adjustable margin.
- [x] Out-of-gamut overlay: highlight the colours the printer cannot reach (saturated colours that are clipped or compressed), with adjustable sensitivity.
- [x] Pixel inspector: original colour, predicted print colour (Lab) and dE00 under the cursor.
- [x] 1:1 zoom and pan in the preview.
- [x] Postcard crop guide (100 x 148 mm): show on the preview what "Fill the paper" would cut, and the white margins of "Fit".
- [x] Automatic comparison of the three rendering intents per photo (mean/p95 dE, shadows, out-of-gamut share) with a suggestion of the best one and the reason.
- [x] Export of the analysis (statistics table, per photo) as CSV and PDF.
- [x] Bug (owner, 2026-11-25): some thumbnails stayed on the placeholder icon. Cause not reproducible here (no Mac): hardened on three fronts: the sandbox access of every picked or dropped photo is now held while it is in the list (`PhotoAccess`), the thumbnail falls back to the embedded thumbnail and then to a full decode and scale, and a failure shows a warning icon instead of the placeholder. To be confirmed by the owner on the same photos.

- Implementation notes (0.0.3): the Statistics window (toolbar) shows the deviation distribution of the selected photo (histogram, median, 95th/99th percentile, shares above 1/2/3/6, split by lightness zone), the table of all loaded photos (worst first) and the three intents compared with a suggested one (lowest mean dE00, with caveats about shadows); CSV and PDF export. The preview has the views Dark zones (adjustable margin), Out of gamut (adjustable chroma loss), Postcard layout (Fit/Fill, cropped part dimmed), an adjustable dE scale with legend, zoom (Fit/100/200/400%) and a pixel readout. Everything is computed on a reduced copy (512 px) from the printer profile's model.
- [ ] Open: the "out of gamut" overlay is a model heuristic (chroma the print loses against the intended colour), not a gamut-boundary test; check it against real prints on print day.

### M5c - Performance and secondary windows (owner request, 2026-11-25; done in 0.0.4, to be checked on a Mac)
- [x] Pointer readout no longer redraws the whole preview panel (the Dark zones / Out of gamut share was recomputed over every pixel at each pointer move); the share is computed with the overlay.
- [x] One Lab pass: `selphy_analyze_photo_lab` returns the intended and predicted Lab with the statistics and the dE00 map (the app recomputed them with two extra unoptimised transforms, about 37% more analysis time; values are identical, checked by a core test).
- [x] Statistics: a photo is decoded once for the three intents, photos are analysed 2-4 at a time, results are kept for the session (`AnalysisStore`, keyed by file, date, intent, BPC and profile digest).
- [x] Thumbnail cache (`ThumbnailCache`, by path, date and size).
- [x] Cache keys use a SHA-256 digest of the ICC profiles (`Data.hashValue` only looks at the first 80 bytes).
- [x] Statistics is a window of its own (resizable, can stay open next to the preview, follows the previewed photo; a click in the table selects the photo in the main window too); sortable columns; histogram coloured by dE band with mean and 95th percentile marked; best intent highlighted with a "Use" button; progress counter; tooltips.
- [x] Settings: rendering intent next to BPC (same setting as the main window), "Show in Finder" for the profile.
- [x] About window: credits and the full LittleCMS MIT licence (also as `Licenses/LittleCMS-LICENSE.txt` in the bundle).
- [ ] Open: confirm on a Mac that the Statistics window remembers its size and position, and the speed of the statistics with many photos.
- [x] (0.0.5, owner request) Neutral grey interface theme for judging colours, after darktable 5.6's grey theme (values from darktable-elegant-grey.css / darktable.css: bg #6A6A6A, darkroom background #777777 = L* 50); Settings > General > Interface theme. Fix: the Statistics window now paints its own background (light snapshot was dark).
- [ ] Open: owner check of the grey theme on a Mac (contrast of secondary text, toolbar, sidebar, dialogs).
- [x] (0.0.5, owner request) Full-screen view at full resolution on darktable's middle grey, on request only (Shift-Command-F / toolbar / View menu): views 1-4, side by side, fit/100%/zoom/pan, previous/next, thumbnail strip, self-hiding indications; reduced preview first, full resolution in the background (last two photos kept).
- [ ] Open: owner check on a Mac: speed of the full resolution on large files, memory, behaviour on a second screen and with the main window in macOS full screen.
- [x] (0.0.6, owner request) ΔE00 distribution scope in Statistics (waveform-like), along image width, height, L* or hue; median/p95 lines; strip marked on the preview for width/height.

### M5d - Toolchain modernisation (owner request, 2026-11-27)
- [x] Swift tools 6.4, newest Xcode selected in CI (27.2), Swift 6 language mode (complete concurrency checking), deprecated APIs replaced; minimum macOS 14 -> 27.0.
- [x] `ObservableObject` -> Observation (`@Observable`, `@Environment(Type.self)`, `@Bindable`); the localizer is observable, so `tr()` makes a view follow the language. The validation session model belongs to the app.
- [x] Interface tests (owner request): windows driven through the accessibility tree in CI (the test process finishes launching NSApplication and connects as an accessibility client), drawing-based checks, observation tests.
- [x] Review pass (2026-11-28): full-resolution decodes, in-memory parallel sRGB copy, safe validation session storage, stale bookmarks renewed, `Mutex`, VoiceOver labels.
- [x] Full screen: each layer computes only what it needs (corrected view 8.2 s -> 5.4 s on 3 cores).
- [x] Built-in synthetic test pictures for the four photo roles of the validation (`scripts/make-test-photos.py`).
- [x] Fifth photo role: a real copyright-free portrait among leaves (skin and greens, Adobe RGB source, portrait orientation).
- [x] Test pictures replaced (owner request, 2026-11-28): real photographs judge better by eye than synthetic ones, and a pattern shows clipping, hue drift, banding and shadow separation objectively. Set: portrait among leaves, portrait with flowers (deep skin), Tuscan landscape (sky, clouds, wheat), market (reds beyond the gamut), pattern (`scripts/make-pattern-chart.py`); sources and licences in `Packaging/TestPhotos/CREDITS.md`. A saved session with the old pictures moves to the new set until its files are exported. Released in 0.0.12.
- [x] Hardening pass (owner request, 2026-11-29): work checked on `next` before `main`, manual release only from `main`, `scripts/check-local.sh` with translation and consistency checks (also in CI), counts and layouts derived instead of hard-coded in tests, the assistant's view and the session file split. Released in 0.0.12.
- [x] One sheet per photograph (owner request, 2026-11-29): original and corrected Perceptual in two halves, positions drawn at random and kept in the key; the visual verdict asks which half is closer. 10 sheets instead of 15. Released in 0.0.12.

### M6 - Release
- [x] User documentation with limitations: `Documentation/USER_GUIDE.md` (0.0.7); release checklist and versioned releases exist.
- [x] The "experimental" label dropped (owner, 2026-12-08) after track P.

## Future releases (owner plan, 2026-12-06)

Three releases, in this order (named 1.0, 1.1 and 1.2 by the owner). Each starts only when the previous one is published; details are proposed to the owner before work begins.

### 1.0 - Official release, after the physical checks (released as 1.0.0, 2026-12-08)
The `0.0.x` pre-releases end here. 1.0 is published once **every physical check on test prints is done** (track P, the checks on a real Mac and printer listed under "Open items at a glance") and the results are written in this file. Checklist: `Documentation/RELEASE.md`.
- [x] Track P completed (owner, 2026-12-08): Image Optimize, route equivalence, the 2 mm border of two and four photos per sheet, black-and-white recommendation, physical validation of the correction; the "experimental" wording revised from the evidence.
- [x] Checks on a real Mac completed (owner, 2026-12-08: all OK).
- [x] README reviewed for a first-time reader, with **screenshots** of the main steps (add photos, preview and analysis, sheet layout, print, validation assistant), taken from the app on the owner's Mac with his permission. **Short screen recordings** of the same steps are added if they can be made (on the owner's Mac; the CI cannot record a real session); otherwise screenshots only.
  - Partly done (owner request, 2026-12-08): README rewritten, shorter, with a new introduction, CI screenshots (then, at the owner's request, in the dark theme with the two portraits and the landscape of the test pictures; no screen recordings) and a support link; details moved to `Documentation/HOW_IT_WORKS.md`.

#### 1.0a - Validation assistant, before the measuring day (owner requests, 2026-12-07; approved and released in 0.0.22)
Found by the owner during the first measuring session (scans P01-P10 analysed). None of these changes the colour pipeline or the prints already made: the existing scans are analysed again, nothing is printed again.
- [x] **False "saved differently" warning on resolution.** The scans of the prints were flagged "141 dpi instead of 287" although the ColorChecker and the prints were scanned with the same settings at 300 dpi. Cause (code read and VueScan's manual; the owner's files not inspected): the check compares the resolution *written in the file* (`kCGImagePropertyDPIWidth`), which VueScan derives from *Output > Printed size*, not from the scan resolution ("Printed size ... is used to compute the resolution of the saved TIFF ... files"). With any printed size other than "Scan size" or "Fixed dpi" a large ColorChecker and a small print get different values. Neither value is the optical resolution, and the resolution does not change the measured colours of a continuous-tone dye print. Fix: drop the written resolution from the comparison (bit depth and embedded profile stay); for chart scans, measure the **real resolution** from the distance between the corner marks (known in millimetres) and show it.
- [x] **Minimum scan resolution in the instructions.** 300 dpi recommended (the printer's own raster; the scanner check already uses it), 150 dpi minimum; more brings nothing for a dye-sublimation print. Written in steps 3 and 7 and in the user guide; a chart scan whose measured resolution is below 150 dpi is flagged.
- [x] **Sheet code printed on the charts.** "P01", "P02"... in small mid-grey type in the white margin (bottom, between the white sample and the corner mark), added after the correction so that every variant carries the same text and no patch, mark or white sample is touched; mid-grey so that it can never be taken for a corner mark. The code reveals nothing about the variant (the blind key stays sealed). Photo sheets keep no text. Only for print sets made from now on.
- [x] **Alignment of the charts: already automatic** (four corner marks, any orientation, perspective-corrected); the ColorChecker keeps its four clicks (once per session). Added: after "Analyse", the scan with the marks found and the sampled areas drawn on it, to see at a glance that the alignment is right.
- [x] **A more informative "Analyse" in Chart scans** (still blind: by sheet code, no variant names): per sheet mean, 95th percentile and maximum dE00 with a plain verdict against the scanner check's own error (differences below it are not interpreted); the five worst patches with the intended and measured colour side by side; mean dE00 per group (ColorChecker, greys, near-blacks, primaries, skin, nature); neutral C* p95, near-black steps told apart, sheet uniformity and paper white. The comparison between variants stays in the Report, after the key is opened.
- [x] **Photographs step on neutral grey.** Each photo to judge shown in the step on the middle grey (#777777) of the preview, with a button for the full-screen view on the same grey, so that the print is compared with the screen without leaving the assistant.
- Evidence level: implemented and tested in CI (synthetic scans and charts); to be checked on the owner's Mac with his real scans (re-analyse P01-P10).

#### 1.0b - A clearer validation report and a file for an AI (owner request, 2026-12-07; released in 0.0.23)
After the first measuring session the owner found the report hard to read; the interpretation had to be rebuilt by hand (paired comparisons, the scanner's floor, the profile's prediction).
- [x] Findings computed once (`ValidationFindings`) for the Report step, `REPORT.md` and the file for an AI: the scanner's floor and the measurable patches, paired comparisons (V0->V1, V4->V3, V1->V2, V1->V3, V0->V4), measurements against the profile's prediction patch by patch, sheet uniformity, the advice for the most faithful prints and the limits.
- [x] Report step and `REPORT.md`: summary first (advice and limits), then the tables, then **In depth**; nothing removed.
- [x] `SELPHY validation for AI.md`: one self-contained file (instructions for the answer: summary with the settings for the most faithful prints first, then a detailed report; context, key, method, rules, the app's conclusions to be checked, every measurement). Numbers only.
- Evidence level: implemented and tested in CI on a synthetic session; to be checked by the owner on his first session (re-open the Report step).

#### 1.0c - Farbenwerk's permission for the profile (owner, 2026-12-08; released in 0.0.23)
Farbenwerk (columbusfoto e.K.) confirmed in writing to the owner that the app may use its CP1500 profile, on these conditions: only the version **`ICC-Profile165-CP1500c.icc` updated on 2026-12-08** (on their website and attached to their email); the credit **"ICC profile provided by https://www.farbenwerk.com"** on GitHub, in the README and in the app (e.g. *About*); valid as long as the app is free and not offered commercially. The email stays with the owner (not committed).
- [x] **Replace the committed profile** with `ICC-Profile165-CP1500c.icc` and update every path that names the old file (CI workflow, `README.md`, `VALIDATION_PLAN.md`, `validation/report.py`, `validation/tests/test_validation.py`). Compared with the old file (2026-12-08): every colour tag is byte-identical (A2B0-2, B2A0-2, gamut, gamut boundaries, white point, chromatic adaptation, viewing conditions, CxF measurement data, metadata, header date 2026-01-14); only the description (`ICC-Profile165-CP15000.icc` -> `ICC-Profile165-CP1500c.icc`) and the copyright (`Copyright X-Rite, Inc.` -> `farbenwerk.com`) change, and with them the profile ID. Conversions and prints are therefore identical; no change to the colour pipeline, the CI numbers or the first session's results.
- [x] **Credit** "ICC profile provided by https://www.farbenwerk.com": in the README's Credits (which is also the GitHub page), in the About window (`Packaging/Credits.rtf`) and under the profile in Settings (link to the website). The GitHub repository description can be changed only by the owner.
- [x] **Condition recorded**: free, non-commercial distribution; written in the README's Credits so that a fork knows it.
- [x] **Profile included in the app** (the owner confirmed the permission covers it, 2026-12-08): copied into `Contents/Resources` by `scripts/make-app.sh`, checked byte for byte by `scripts/verify-app.sh`, used whenever no other profile is chosen; Settings offers *Choose another profile…* and *Use the built-in profile*. Evidence level: unit-tested and bundle-checked in CI; to be seen on the owner's Mac (Settings, About window).

#### 1.0d - Scanner profile in Colour, check for updates (owner requests, 2026-12-09; released in 1.0.2)
After trying 1.0.1. Not carried into the 1.1 and 1.2 branches until the owner is happy with it; 1.1 is aligned after 1.0.2.
- [x] **Scanner profile in Settings > Colour**, next to the printer profile (it was in Files).
- [x] **Check for updates**: at launch at most once a day (option in Settings > General, on by default) and on *Check for Updates…* (app menu) or *Check Now* (Settings). Reads the published releases from GitHub's REST API (drafts and pre-releases ignored); a newer release opens the Software Update window with the notes of every newer release, *Download* (zip to the Downloads folder, verified against the published SHA-256, never over an existing file, then *Show in Finder*), *Later* and *Skip This Version*. No automatic installation (owner decision, 2026-12-09). New sandbox entitlements: `network.client`, `files.downloads.read-write`.
- Evidence level: implemented and tested in CI with a stand-in for GitHub (versions, filtering, once a day, skipped version, checksum, download, the window and the Settings switch); checked by the owner on his Mac with the test build (2026-12-09: "works correctly").

#### 1.0e - New repository address (owner, 2026-12-09; released in 1.0.3)
- [x] The owner's GitHub account was renamed `mspinolo` -> `mik12358`. The update check (GitHub REST API), the Help menu links, the README and the documentation use `github.com/mik12358/selphyC1500print`. GitHub redirects the old address only until the name is taken again, so 1.0.2 users should update. Carried into the 1.1 and 1.2 branches.

### 1.1 - Photos from other apps and from the iPhone
**Ready (owner, 2026-12-08), plus the crop position added the same day; released after the 1.0 Settings fix.** Get photos into the app without first saving them as files. Implemented on a feature branch started from `next` while the 1.0 checks are under way (owner, 2026-12-06), tested in CI, merged into `next` only after 1.0 is published.
- [x] **Share extension** (macOS Share menu): "SELPHY CP1500 Print" appears in the Share menu of Photos, Finder, Safari, Preview and other apps; the shared photos are added to the app's list as if dropped on it. Agreed by the owner (2026-12-06). Built by SwiftPM (`SELPHYShareExtension`, entry point `NSExtensionMain`) and packed by `make-app.sh`; the bundle is checked by `verify-app.sh`.
- [x] **AirDrop** from the iPhone: macOS always saves what AirDrop receives in Downloads, so the route is the same file types the app reads, declared in its Info.plist (viewer, rank Alternate): Open With, the Dock icon, or a drag into the window. There is no way for an app to receive AirDrop directly on the Mac. Added at the owner's request (2026-12-07): **Settings > AirDrop**, off by default, watches the chosen folder (Downloads, read-only bookmark) while the app is open and adds the new photos whose quarantine attribute names the sharing service (`sharingd`), once each and when complete. On the owner's Mac (2026-12-08) AirDrop first created the file empty and unmarked: a new photo file first seen empty is now taken as an AirDrop transfer (owner's rule) and followed until complete and marked (the mark is always required); a photo that appears whole gets 120 s for its mark (owner: AirDrop can be slow).
- [x] **Move the crop with *Fill the paper*** (owner request, 2026-12-08, moved from 1.2 to 1.1): drag the photo in the Postcard layout view to choose which part stays on the sheet; the print uses the same position. To check on a real Mac: the drag in the preview, and that the sheet prints the part chosen.
- [x] Originals stay read-only, whatever the route; the app works on its own copy when the sharing app only lends the file for a moment (temporary folders, other apps' containers), in a folder of its own emptied at every launch.
- [x] **On a real Mac (owner):** (1) after installing in Applications and opening once, the entry appears in the Share menu of Photos, Finder, Preview and Safari (or can be turned on in System Settings > General > Login Items & Extensions > Sharing), also with the ad-hoc signature; (2) sharing 1 and several photos from Photos (HEIC and JPEG) opens the app with them in the list, with the app closed and open; (3) the sandboxed extension can open the app with its copies (`NSWorkspace.open`): if not, the fallback to study is an App Group; (4) Open With and the Dock icon add photos to the open window and do not open a second window; (5) photos AirDropped from the iPhone, opened from Downloads, print as the same photos added with **+**; (6) a text file or a PDF opened with the app is left out with the message; (7) with Settings > AirDrop on, photos AirDropped from the iPhone (also with the same Apple ID) join the list within seconds while a browser download of a JPEG does not; if AirDropped photos are not picked up, read their quarantine with `xattr -p com.apple.quarantine <file>` and report the agent field. The Share menu was confirmed working by the owner (2026-12-07); the AirDrop option after the fixes from his log (2026-12-08). **1.1 is ready (owner, 2026-12-08)**: it waits on its branch and is merged into `next` only after 1.0 is published. 1.0.2 merged into the branch and 1.1.0 published from it as a GitHub pre-release (owner, 2026-12-09), not on `main`: the update check of 1.0.x does not offer it.

### 1.2 - Captions, dates, frames, print queue and history
Text and borders *around* the photo, plus bookkeeping of what was printed. Details of the frames are defined later, before 1.2 starts.
- [ ] **Captions**: a line of text in the white margin of the sheet (font, size, position).
- [ ] **Dates**: the date the photo was taken (from its metadata) or a chosen date, in the margin.
- [ ] **Stamp frame**: a perforated postage-stamp edge drawn in the white margin.
- [ ] **Christmas frames**: seasonal borders drawn in the white margin.
- [ ] **Print queue and history**: sheets waiting to be printed, a record of what was printed and when, reprint with the same settings.
- [ ] **Paper and ink left**: count the sheets printed since a new pack and ink cassette were loaded (and read what the printer itself reports, if it reports anything over AirPrint: to be checked on the owner's printer).
- Captions, dates and frames are drawn only in the margins, on top of the white: the photo keeps its colours, its whole picture and its proportions, and is corrected exactly as without them.

### Non-goals (owner decision, 2026-12-06)
- No corrections or edits of any kind to the photos (exposure, colour, filters, retouching): the only change is the colour pre-correction for the printer.
- Nothing that changes a photo's colours, crop or aspect ratio.
- No collages and no passport-photo format.

## Track P - Physical validation (completed, owner, 2026-12-08)
- [x] **Every remaining check passed** (owner, 2026-12-08): route equivalence, the 2 mm border of two and four photos per sheet on the borderless Postcard, the black-and-white recommendation, and the checks on a real Mac. The open points of the first session below stay as known limitations (scanner floor, greens, model offset), not as blockers.
- [x] **Image Optimize** (first session, 2026-12-07): it does act on AirPrint jobs from the app, slightly and the wrong way: the same file printed ON is worse than OFF on both pairs (V1 to V3 and V0 to V4: +0.4 dE00 on average, 22 and 23 patches worse by more than 0.5, 3 and 5 better). Keep it OFF; the procedure's instruction stands.
- [x] ColorChecker Classic made before 2014 (owner, 2026-11-27): the before-November-2014 values are the default in the app and in `check_scanner.py`.
- [x] How VueScan outputs the scan (owner, 2026-11-28): Built-in scanner colour space, ProPhoto RGB embedded, 48-bit TIFF at 300 dpi; scanner profile `cc.icc` (ArgyllCMS, shaper+matrix, from the ColorChecker) applied in the app. Scanner check: 2.82 dE00 mean.
- [x] The printer's native raster (2026-12-05): read from the AirPrint attributes of the owner's CP1500 (300 dpi, 8-bit sRGB, 1181 x 1748 dots for the borderless Postcard); the app prints it since 0.0.13 (M4, 4c).

### First physical session (owner, 2026-12-07, app 0.0.22)
Ten sheets printed on **Postcard with borders** (not the borderless Postcard: each sheet slightly reduced), scanned with VueScan 9.8 / Canon 8800F, scanner profile `cc.icc`; scanner chain 2.81 dE00 mean on the ColorChecker, 2.80 again on measuring day (the two scans 0.13 apart). Evidence level: scanner-estimated colorimetry, one sheet per variant, no repeats. Report and per-patch results kept by the owner (not in the repository).

| Variant | Mean dE00 (all) | Mean, patches with intended L* >= 25 | Model |
|---|---|---|---|
| V0 original, IO off | 8.35 | 7.67 | 8.94 |
| V1 Perceptual, IO off | 6.86 | 5.46 | 4.91 |
| V2 Relative colorimetric, IO off | 6.40 | 5.52 | 2.99 |
| V3 Perceptual, IO on | 7.29 | 5.84 | 4.91 |
| V4 original, IO on | 8.65 | 8.03 | 8.94 |

What the data support (paired per patch, intended L* >= 25, 54 patches; the scanner's own error is largely common to both sheets of a pair, so pairs are compared patch by patch rather than against the 2.8 threshold):
- **The correction helps, and the result repeats on an independent pair**: V0 to V1 -2.21 dE00 (37 patches better, 12 worse), V4 to V3 -2.18 (36 better, 13 worse). The largest gain is lightness: the original prints about 5 L* too light (greys +5.2, ColorChecker +3.8), the corrected copy within about 1 L*. Skin tones 5.9 to 3.2, out-of-gamut primaries 18.8 to 10.7. Photographs judged by eye: corrected preferred for 4 of 5 (landscape: original).
- **Perceptual stays the default**: V1 and V2 are equal on the measurable patches (+0.06, 16 better, 17 worse); the photographs were judged with Perceptual.
- **Print and scan repeatability**: the same file on two sheets differs by 1.4 dE76 on average (max 3.8 to 4.4), Image Optimize included.

Findings to investigate before 1.0 (none changes the colour pipeline yet):
- [x] **Scans to repeat at the centre of the glass** (owner, 2026-12-07): the chart prints were scanned near the edge of the scanner, where the lamp falls off and changes tint; the ColorChecker (and the scanner profile) were not. Rescan the five charts at the centre, in the ColorChecker's place, plus one turned by 180 degrees, and analyse again; no reprint needed. **Done by the owner the same day: a scan at the centre changes nothing**, so the edge of the glass is not the cause of the offset below. Left: this printer, paper and ink against the Farbenwerk characterisation, or the scanner profile reading dye-sublimation prints differently from the pigments of the ColorChecker it was made from (metamerism: a flatbed with a ColorChecker-made profile cannot tell these apart; a spectrophotometer reading of a few patches, or a visual comparison of the printed grey ramp with a neutral grey card in daylight, can).
- [x] **Measured against the profile's own prediction** (closed by the owner, 2026-12-07: recorded as a known limitation, not investigated further) (per patch, intended L* >= 25): the measurements sit about 4.7-5.2 dE00 from the model **on every variant, the uncorrected original included** (V0 5.06, V1 4.74, V2 4.68, V3 5.16, V4 4.82), always in the same direction: a* +3.2 to +4.9, b* +2.7 to +3.8, L* -0.9 to -1.8. An offset shared by the original is not caused by the correction, and the correction cannot remove it (it is built on the model). The warm greys, the greens and the near-whites below are this offset. Not the edge of the glass (rescanned at the centre: unchanged); see the item above for what is left. (The close V0 means, 8.35 measured vs 8.94 model, were a coincidence of averages, not agreement patch by patch.)
- [ ] **Shadows are not measurable with this scanner**: every patch from RGB 0 to 16 reads L* 19.6-21 on every sheet, while the profile puts the printer's black near L* 3 (perceptual); the scanner reads the ColorChecker black at 22 instead of 20.5. The "dark" group, "dark steps seen" (V1 5/10 and V3 7/10 for the same file) and the darkest greys are scanner floor, not print. Proposal: the report leaves out (or marks) patches below the scanner's measured floor.
- [ ] **Warm cast of the corrected greys**: originals a* +2.8, b* -0.4 on the greys (L* >= 25); corrected a* +3.1, b* +2.1 (V1), +2.7 (V3); ColorChecker neutrals b* +3.5 to +6.5. Model of the profile for the same greys: neutral (V2 a* 0.1, b* 0.1; V1 a* -0.1, b* 0.5); measured a* +2.2 to +2.4, b* +2.0 to +2.3: part of the common offset above (G2 fails, C* p95 9.8).
- [ ] **Near-whites of the corrected copies are darker and bluish**: ColorChecker white (243, 243, 242) prints L* 98.1, b* -1.8 as original but L* 91.9, b* -7.5 corrected (V1; V2 and V3 alike); grey 230 L* 87.8 instead of 91.3. The profile predicts L* 96.3, b* +0.6 (V1) and 95.9, +0.5 (V2) for this patch: the light tints the correction prints come out darker and bluer than the model says.
- [ ] **Greens lose chroma after correction**: ColorChecker green a* -37 intended, -34 original, -24 corrected (V1 and V3 alike); foliage, grass, yellow-green the same. The model predicts the original greens far more saturated than measured (a* -48 vs -34) and the corrected ones on target (-35): this printer's greens fall short of the model on every variant, and the correction, aiming the model at the target, lands short. Of the 12 patches the correction makes worse (V0 to V1, L* >= 25), 5 are greens; the others are the two yellows, the ColorChecker white and red, the sRGB blue and two dark greys.
- [ ] **Sheet uniformity (G4, 2.8-3.5 dE00)**: on every sheet the bottom-left mid-grey is the lightest and the most yellow, the bottom-right the darkest. Rescan one sheet turned by 180 degrees: if the pattern follows the sheet it is the printer, if it stays on the glass it is the scanner.
- [ ] **P01 (V4, the control)**: two damaged patches noted by the owner; no reprint needed (V4 only controls Image Optimize, and two patches move the mean by at most about 0.4).
- [x] **Still to print**: the borderless Postcard (the 2 mm border of two and four photos per sheet) and the route equivalence (app vs Preview); the black-and-white recommendation. Done, all OK (owner, 2026-12-08).

Required for 1.0; completed. Procedure and tools: `Documentation/PHYSICAL_VALIDATION.md` (`validation/`: chart generator, scan analysis, scanner check, report, self-tested with synthetic scans). First session planned for the owner's physical prints (10 sheets, ColorChecker-checked scanner chain, no repeats). Original sketch: matched uncorrected/corrected chart set (ramps, shadow steps, skin tones, primaries, gradient, one photograph) at the printer's native raster, 3 repeats, same paper pack and settings, randomised order, neutral light, measured patches if an instrument is available; results in `Documentation/validation/`. Use it to confirm or revise the default intent/BPC and the print-path identity assumption.

## Working rules
1. Never modify user source images.
2. Do not claim colour accuracy from a build or a passing test; label evidence level.
3. Keep personal photographs and print outputs out of the repository unless cleared. The Farbenwerk profile at the root is an explicit owner-approved exception.
4. Do not iterate on hypotheses through CI one push at a time: reason first, batch diagnostics, then push.
5. Small, reviewable commits; README must match actual behaviour.
