# Release process

`scripts/make-app.sh` builds `SELPHY CP1500 Print.app` from the SwiftPM executable
(Info.plist and entitlements are in `Packaging/`); `scripts/verify-app.sh` checks it.

## Sandbox and permissions
The app is sandboxed (`com.apple.security.app-sandbox`) and only reaches files the user
picks (`files.user-selected.read-write`). The ICC profile and the save folder are remembered
with security-scoped bookmarks, hence `files.bookmarks.app-scope`. The update check asks
GitHub's API for the releases and downloads the new zip on request (`network.client`) into the
Downloads folder (`files.downloads.read-write`); no other network access.

## Signing: ad-hoc only, no notarisation (owner decision)
There is no Developer ID and the app is not notarised. The CI signs ad-hoc
(`codesign --sign -`). Users must open it the first time with right-click → Open, or run
`xattr -dr com.apple.quarantine "SELPHY CP1500 Print.app"` after unzipping. This is stated in
every release's notes.

## Versioning
- `0.0.x`: pre-releases (marked as such on GitHub) while verification is incomplete.
- `1.0.0`: only when every item below is ticked.
- The version lives in `Packaging/Info.plist` (`CFBundleShortVersionString`); the release tag
  must be `v<version>` or the CI fails.

## Where work happens
- Changes go to the `next` branch first; the CI builds and tests every push there. Run
  `scripts/check-local.sh` before pushing: it runs what can run without a Mac (Python tools,
  translation table, sheet counts).
- `main` only moves forward to a `next` commit whose CI passed (`git push origin next:main`, a
  fast-forward), so `main` is always green and every release comes from a tested commit.

## How to release
1. Update `CHANGELOG.md` (a `## [x.y.z]` section is required: it becomes the release notes)
   and the version in `Packaging/Info.plist`; on `next`, wait for green CI, then move `main` to it.
2. Either push the tag (`git tag vX.Y.Z && git push origin vX.Y.Z`) or run the workflow manually on `main` (Actions → macOS build → Run workflow, "release" ticked; on another branch it publishes a pre-release): the CI then creates the tag.
3. The workflow publishes the zip and its SHA-256 as a GitHub release (a pre-release for `0.x` and for a release started from any branch other than `main`, such as a
   feature line published before it reaches `main`; the app's update check offers only full releases).
   If the same commit already passed every job on `next` or `main` (Linux checks, Swift tests,
   app build and verification), the release takes the app that run built and verified, after
   checking its version and checksum, instead of building and testing it again; otherwise the
   release run builds and tests it first.

## How the CI saves time without checking less
- A `plan` job decides what each run does. A push of `main` to a commit already green on `next`
  checks nothing twice; a push that changes only documentation (`README.md`, `CHANGELOG.md`,
  `VALIDATION_PLAN.md`, `Documentation/`) runs the Linux checks (consistency, translations)
  without the macOS jobs (`CLAUDE.md`, the working rules for Claude sessions, counts as documentation).
- The macOS jobs run side by side: `test` (the Swift tests that compute, in parallel, one
  process per test), `windows` (the tests that open windows, one after another as before),
  then, on `next` and pull requests, the window snapshots (the windows rendered for design review,
  published to the `ui-snapshots` branch) with the build it has already made) and `package` (the
  .app). The classes that open windows are named once, in the
  workflow's `WINDOW_TESTS`; each job checks that every test it owns ran exactly once, so no test
  can be lost between the two. Timings and model checks printed by the tests are collected through
  `SELPHY_TEST_DIAGNOSTICS` into the summary annotation.
- The very large image tests (preview, full-screen layers and export of a camera-size photo) run
  at 2400 × 1600 in `test`: the same full-resolution path for a sixth of the work. At full size,
  6000 × 4000 (24 MP), they run in `large-images` before every release, even when the release
  reuses the app verified on `next`, and on `main` when it is built; their timings are in its
  annotation. Without `SELPHY_LARGE_IMAGES` (on your Mac) they run at full size.
- Tests that run in parallel must not share state: each uses its own temporary folders and
  settings suite.

## Checklist for 1.0.0 (owner plan, 2026-12-06: 1.0 follows the physical checks)
- [x] The owner has run the app on a real Mac: file pickers and bookmarks in the sandbox,
      remembered save folder after a restart, preview on the real display, performance.
- [x] Remaining M2 validation-matrix gaps closed (16-bit/linear inputs, very large image
      timing, Display P3 source) with synthetic fixtures, 0.0.7.
- [x] M4: a print route works on a real CP1500 with the settings in
      `Documentation/PRINT_SETTINGS.md` (owner, 2026-12-08).
- [x] ColorChecker version known (Classic, before November 2014) and its reference values used in the scanner check.
- [x] Printer-side "Image Optimize" confirmed off for the print route used by the app (it is a printer-menu setting that resets at power-off) and checked on a physical print.
- [x] Track P completed: every physical check on test prints done and its results written in
      `Documentation/ROADMAP.md`; the "experimental" wording dropped (owner, 2026-12-08).
- [x] README/user documentation with limitations (`Documentation/USER_GUIDE.md`); app icon.
- [x] README reviewed with screenshots of the main steps (made by the CI in the dark theme with
      the test pictures, owner request, 2026-12-08); no screen recordings.

## Not present
- Notarisation and Developer ID signing.
