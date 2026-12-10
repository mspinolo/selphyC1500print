import SwiftUI
import UniformTypeIdentifiers
import AppKit
import PhotoImport

/// Progress of a conversion batch, updated from a background thread through the main queue.
@MainActor
@Observable
final class ConversionProgress {
    var completed = 0
    var total = 0

    nonisolated func update(completed: Int, total: Int) {
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated {
                self?.completed = completed
                self?.total = total
            }
        }
    }
}

struct ContentView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(PhotoSelection.self) private var selection
    @Environment(\.openSettings) private var openSettings
    @Environment(\.openWindow) private var openWindow
    @AppStorage("sidebarVisible") private var sidebarVisible = true
    @AppStorage("inspectorVisible") private var inspectorVisible = true
    @State private var analysis = PreviewAnalysis()
    /// The photos the copies on hand were made from, and the settings used.
    @State private var generatedSources: [URL] = []
    @State private var generatedWith: CopySettings?
    @State private var statusKind: MessageKind = .info
    @State private var selectedPhotos: [URL]
    @State private var previewPhoto: URL?
    /// Where each photo goes when several share a sheet (set in the Postcard layout view).
    @State private var sheetArrangement = SheetArrangement()
    /// With *Fill the paper*: where the crop of each photo lies, when moved from the middle (by photo).
    @State private var cropPositions: [URL: CropPosition] = [:]
    /// Counts the copies generated: each time the preview turns to the Postcard layout.
    @State private var copiesGeneratedCount = 0
    @State private var access = PhotoAccess()
    @State private var showingPhotoPicker = false
    @State private var generatedCopies: [URL] = []
    @State private var printService = PrintService()
    @State private var isPrinting = false
    /// Follows the copies last sent until they are printed (cancelled by the next print).
    @State private var followingPrint: Task<Void, Never>?
    @State private var generatedFolder: URL?
    @State private var generatedSummary = ""
    @State private var showingSaveFolderPicker = false
    @State private var savedFolder: URL?
    @State private var isPreparing = false
    @State private var progress = ConversionProgress()
    @State private var conversionWork: Task<ColorCorrectionService.Result, Error>?
    /// nil = the initial hint, so that it follows the selected language.
    @State private var statusOverride: String?
    /// A failed conversion, shown in an alert (the status line alone was easy to miss).
    @State private var conversionError: String?

    /// What to do next, when nothing else is being reported.
    private var defaultStatus: String {
        if !settings.hasProfile { return tr("Choose the printer profile in Settings to start.") }
        if selectedPhotos.isEmpty { return tr("Add photos (JPEG, JPEG XL, HEIC, AVIF, WebP, PNG, TIFF) to see them as they will print.") }
        if !generatedCopies.isEmpty && !copiesOutdated { return tr("The corrected copies are ready: print them or save them.") }
        return trn(selectedPhotos.count,
                   one: "1 photo. Check the preview, then generate the corrected copy.",
                   other: "%d photos. Check the previews, then generate the corrected copies.")
    }

    /// `initialPhotos` is only used to present the window with photos already loaded (snapshots).
    /// `copiesReady` shows them as if their corrected copies had just been made (snapshots of the
    /// banner and of the list; the photos themselves stand for the copies).
    init(initialPhotos: [URL] = [], copiesReady: Bool = false) {
        _selectedPhotos = State(initialValue: initialPhotos)
        _previewPhoto = State(initialValue: initialPhotos.first)
        if copiesReady, let first = initialPhotos.first {
            _generatedCopies = State(initialValue: initialPhotos)
            _generatedSources = State(initialValue: initialPhotos)
            _generatedFolder = State(initialValue: first.deletingLastPathComponent())
            _generatedSummary = State(initialValue: "Perceptual · BPC yes · PNG (lossless)")
        }
    }

    private var statusMessage: String {
        get { statusOverride ?? defaultStatus }
        nonmutating set {
            statusOverride = newValue
            statusKind = .info
        }
    }

    /// The photo shown in the preview: the chosen one, or the first when the choice is gone.
    private var currentPhoto: URL? {
        if let previewPhoto, selectedPhotos.contains(previewPhoto) { return previewPhoto }
        return selectedPhotos.first
    }

    /// The formats the app reads (shared with the Share extension and the Info.plist).
    private static let supportedImageTypes = PhotoImport.contentTypes

    /// The settings the copies were made with: when they change, the copies no longer match.
    struct CopySettings: Equatable {
        var intent: RenderingIntent
        var blackPointCompensation: Bool
        var format: OutputFormat
        var profile: Data?
    }

    private var currentCopySettings: CopySettings {
        CopySettings(intent: settings.renderingIntent, blackPointCompensation: settings.blackPointCompensation,
                     format: settings.outputFormat, profile: settings.profileBookmark)
    }

    /// Whether the copies on hand were made with other settings than the current ones.
    private var copiesOutdated: Bool {
        !generatedCopies.isEmpty && generatedWith != nil && generatedWith != currentCopySettings
    }

    /// The state of each photo's corrected copy, for the list.
    private var copyStates: [URL: PhotoSidebar.CopyState] {
        let state: PhotoSidebar.CopyState = copiesOutdated ? .outdated : .ready
        return Dictionary(generatedSources.map { ($0, state) }, uniquingKeysWith: { first, _ in first })
    }

    private var showsWelcome: Bool { !settings.hasProfile || selectedPhotos.isEmpty }

    private var columnVisibility: Binding<NavigationSplitViewVisibility> {
        Binding(get: { sidebarVisible ? .all : .detailOnly },
                set: { sidebarVisible = $0 != .detailOnly })
    }

    var body: some View {
        NavigationSplitView(columnVisibility: columnVisibility) {
            PhotoSidebar(
                photos: selectedPhotos,
                selection: currentPhoto,
                states: copyStates,
                select: { previewPhoto = $0 },
                remove: removePhoto,
                clear: clearPhotos,
                add: { showingPhotoPicker = true },
                drop: { addPhotos($0) }
            )
            .navigationSplitViewColumnWidth(min: Design.sidebarWidth.min, ideal: Design.sidebarWidth.ideal, max: Design.sidebarWidth.max)
        } detail: {
            // The inspector is a column of the detail rather than SwiftUI's .inspector: that one
            // looped in AppKit's constraint passes when the window is hosted outside a scene.
            HStack(spacing: 0) {
                detail
                if inspectorVisible && !showsWelcome {
                    Divider()
                    MainInspector(analysis: analysis, openSettings: showSettings)
                        .frame(width: Design.inspectorWidth.ideal)
                        .transition(.move(edge: .trailing))
                }
            }
            .animation(.easeInOut(duration: 0.18), value: inspectorVisible)
        }
        // Wide enough for the three columns at their ideal widths: below it the sidebar would be
        // squeezed under its content.
        .frame(minWidth: 980, minHeight: 600)
        .themed(settings.theme)
        .navigationTitle("SELPHY CP1500 Print")
        .navigationSubtitle(currentPhoto?.lastPathComponent ?? "")
        .toolbar { mainToolbar }
        .alert(tr("The corrected copies could not be generated"), isPresented: Binding(
            get: { conversionError != nil },
            set: { if !$0 { conversionError = nil } })) {
            Button(tr("OK")) {}
        } message: {
            Text(conversionError ?? "")
        }
        .fileImporter(
            isPresented: $showingPhotoPicker,
            allowedContentTypes: Self.supportedImageTypes,
            allowsMultipleSelection: true,
            onCompletion: handlePhotoSelection
        )
        .fileImporter(
            isPresented: $showingSaveFolderPicker,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false,
            onCompletion: handleSaveFolderSelection
        )
        // The File menu acts on this window (Add photos, Generate, Save, Print).
        .focusedSceneValue(\.mainWindowActions, actions)
        // Keep the Statistics window in step with the photo list and the previewed photo, and
        // follow a photo chosen there.
        .onAppear { publishSelection() }
        .onChange(of: selectedPhotos) { publishSelection() }
        // Photos opened from the Finder, AirDrop or another app's Share menu (see IncomingPhotos):
        // those received while the window was not there yet, then each new delivery.
        .onAppear { takeIncomingPhotos() }
        // Settings > AirDrop: the photos AirDrop saves in the chosen folder, while the app is open.
        .task(id: settings.airDropFolderChanges) { await watchAirDrop() }
        .onChange(of: IncomingPhotos.shared.deliveries) { takeIncomingPhotos() }
        .onChange(of: currentPhoto) { publishSelection() }
        .onChange(of: selection.selected) { followSelection() }
    }

    /// What the menus can do in this window now (nil = not available).
    private var actions: MainWindowActions {
        MainWindowActions(
            addPhotos: { showingPhotoPicker = true },
            generate: generateUnavailableReason == nil && !isPreparing ? { prepareCopies() } : nil,
            save: generatedCopies.isEmpty || copiesOutdated ? nil : { saveCopies() },
            print: generatedCopies.isEmpty || isPrinting || copiesOutdated ? nil : { printCopies() }
        )
    }

    // MARK: Toolbar

    @ToolbarContentBuilder
    private var mainToolbar: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            Button { showingPhotoPicker = true } label: {
                Label(tr("Add images…"), systemImage: "plus")
            }
            .help(tr("Add photos (Command-O)"))
        }
        // The items stay the same while working (only enabled or not): the progress and the
        // Cancel button are in the status line.
        ToolbarItem(placement: .primaryAction) {
            Button { prepareCopies() } label: {
                Label(copiesOutdated ? tr("Generate again") : tr("Generate corrected copies"), systemImage: "wand.and.stars")
                    .labelStyle(.titleAndIcon)
            }
            .buttonStyle(.borderedProminent)
            .disabled(generateUnavailableReason != nil || isPreparing)
            .help(generateUnavailableReason ?? trn(
                selectedPhotos.count,
                one: "Converts the photo in the list with the printer profile into a corrected copy to print or save. The original is not changed.",
                other: "Converts the %d photos in the list with the printer profile into corrected copies to print or save. The originals are not changed."))
        }
        ToolbarItemGroup(placement: .primaryAction) {
            Button { printCopies() } label: {
                Label(tr("Print…"), systemImage: "printer")
            }
            .disabled(generatedCopies.isEmpty || isPrinting || copiesOutdated)
            .help(tr("Print the corrected copies on the SELPHY (Command-P)"))
            saveMenu
        }
        ToolbarItemGroup(placement: .primaryAction) {
            Button { FullScreenController.shared.toggle(settings: settings, selection: selection) } label: {
                Label(tr("Full-screen view"), systemImage: "arrow.up.left.and.arrow.down.right")
            }
            .help(tr("Full-screen view at full resolution on a neutral grey background (Shift-Command-F; Esc closes it)"))
            .disabled(selectedPhotos.isEmpty || !settings.hasProfile)
            Button { openWindow(id: StatisticsView.windowID) } label: {
                Label(tr("Statistics"), systemImage: "chart.bar")
            }
            .help(tr("Colour deviation statistics, intent comparison and export"))
            .disabled(selectedPhotos.isEmpty || !settings.hasProfile)
            Button { inspectorVisible.toggle() } label: {
                Label(tr("Show or hide the inspector"), systemImage: "sidebar.trailing")
            }
            .help(tr("Show or hide the inspector (Option-Command-I)"))
            .keyboardShortcut("i", modifiers: [.command, .option])
            .disabled(showsWelcome)
        }
    }

    /// Save: to the remembered folder in one click, else to a folder chosen now (the banner
    /// offers another folder and forgetting the remembered one).
    private var saveMenu: some View {
        Button { saveCopies() } label: {
            Label(tr("Save"), systemImage: "square.and.arrow.down")
        }
        .disabled(generatedCopies.isEmpty || copiesOutdated)
        .help(settings.saveFolderBookmark != nil
              ? trf("Save the copies to %@ (Command-S).", settings.saveFolderDisplayName)
              : tr("Save the copies to a folder (Command-S). Existing files are never overwritten or deleted."))
    }

    private func saveCopies() {
        if settings.saveFolderBookmark != nil { saveToRememberedFolder() } else { showingSaveFolderPicker = true }
    }

    private func publishSelection() {
        if selection.photos != selectedPhotos { selection.photos = selectedPhotos }
        if selection.selected != currentPhoto { selection.selected = currentPhoto }
    }

    private func followSelection() {
        if let chosen = selection.selected {
            if chosen != currentPhoto, selectedPhotos.contains(chosen) { previewPhoto = chosen }
        } else if currentPhoto != nil {
            selection.selected = currentPhoto   // a click outside the rows: keep showing the previewed photo
        }
    }

    // MARK: Detail

    private var detail: some View {
        VStack(spacing: 0) {
            if showsWelcome {
                WelcomeView(
                    profileName: settings.hasProfile ? settings.activeProfileName : nil,
                    photoCount: selectedPhotos.count,
                    openSettings: showSettings,
                    addPhotos: { showingPhotoPicker = true },
                    drop: { addPhotos($0) })
            } else {
                PreviewPanel(photo: currentPhoto, hasPhotos: true, analysis: analysis,
                             sheets: PreviewPanel.Sheets(arrangement: arrangement, photos: selectedPhotos,
                                                         change: { sheetArrangement = $0 }, select: { previewPhoto = $0 }),
                             showLayout: copiesGeneratedCount,
                             cropPosition: currentPhoto.map { url in
                                 Binding(get: { cropPositions[url] ?? .centre },
                                         set: { cropPositions[url] = $0 == .centre ? nil : $0 })
                             })
                    .padding(Design.l)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .layoutPriority(1)
            }
            if !generatedCopies.isEmpty {
                copiesBanner
                    .padding(.horizontal, Design.l)
                    .padding(.bottom, Design.s)
                    // Its texts get their lines before the preview takes the rest.
                    .layoutPriority(2)
            }
            Divider()
            HStack(spacing: Design.m) {
                StatusLine(text: statusMessage, kind: isPreparing ? .progress : statusKind)
                if isPreparing {
                    ProgressView(value: Double(progress.completed), total: Double(max(1, progress.total)))
                        .frame(width: 120)
                    Text(trf("%d of %d", progress.completed, progress.total))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Button(tr("Cancel")) { conversionWork?.cancel() }
                        .keyboardShortcut(.cancelAction)
                }
            }
            .padding(.horizontal, Design.l)
            .padding(.vertical, Design.s)
        }
        // Explicit, appearance-aware background: without it the pane showed white under light-coloured
        // text in dark mode when the view was not drawn inside a window (and never depends on the host).
        .background(settings.theme.palette.windowBackground)
    }

    /// The corrected copies on hand: how they were made, where they are, whether they still match.
    private var copiesBanner: some View {
        Card(padding: Design.m) {
            VStack(alignment: .leading, spacing: Design.xs) {
                HStack(spacing: Design.s) {
                    if copiesOutdated {
                        Label(tr("The settings changed after these copies were made: generate them again before printing or saving."),
                              systemImage: "arrow.triangle.2.circlepath")
                            .foregroundStyle(.orange)
                            .lineLimit(2)
                    } else {
                        Label(trn(generatedCopies.count, one: "1 copy ready", other: "%d copies ready"), systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        if !generatedSummary.isEmpty {
                            Text(generatedSummary).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }
                    Spacer(minLength: Design.s)
                    Button(tr("Show in Finder")) {
                        if let generatedFolder { NSWorkspace.shared.open(generatedFolder) }
                    }
                    .buttonStyle(.link)
                }
                .font(.callout)
                Text(settings.temporaryFolderBookmark == nil
                     ? tr("These copies are temporary and are removed after 24 hours. To keep them, save them to a folder: existing files are never overwritten or deleted.")
                     : trf("These copies are temporary (in %@) and are removed after 24 hours. To keep them, save them to a folder: existing files are never overwritten or deleted.", settings.temporaryFolderDisplayName))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    // At most two lines: a text fixed to its full height made the window as tall
                    // as the text at the narrowest width the split view tries.
                    .lineLimit(2)
                HStack(spacing: Design.m) {
                    if let savedFolder {
                        Label(trf("Saved to %@", savedFolder.lastPathComponent), systemImage: "checkmark.circle")
                            .foregroundStyle(.green)
                        Button(tr("Open folder")) { NSWorkspace.shared.open(savedFolder) }
                    } else if settings.saveFolderBookmark != nil {
                        Text(trf("Save goes to %@.", settings.saveFolderDisplayName))
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    Button(settings.saveFolderBookmark != nil ? tr("Save to another folder…") : tr("Save to a folder…")) {
                        showingSaveFolderPicker = true
                    }
                    .disabled(copiesOutdated)
                    if settings.saveFolderBookmark != nil {
                        Button(trf("Forget %@", settings.saveFolderDisplayName)) { settings.clearSaveFolder() }
                    }
                }
                .buttonStyle(.link)
                .font(.caption)
            }
        }
    }

    private func handleSaveFolderSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let folder = urls.first else { return }
            save(to: folder)
            // Remember the folder only once it has been used successfully.
            if savedFolder == folder { try? settings.chooseSaveFolder(at: folder) }
        case .failure(let error):
            statusMessage = trf("Folder selection failed: %@", error.localizedDescription)
            statusKind = .error
        }
    }

    /// Sends the generated copies to the macOS print dialog (AirPrint is the only path for the
    /// CP1500), then follows them until they are printed.
    /// The sheets of several photos: the arrangement chosen, kept in step with the list.
    private var arrangement: SheetArrangement {
        sheetArrangement.reconciled(with: selectedPhotos, layout: settings.photosPerSheet)
    }

    private func printCopies() {
        guard !generatedCopies.isEmpty, !isPrinting else { return }
        if !settings.hidePrintNotice, !confirmPrintNotice() { return }
        isPrinting = true
        followingPrint?.cancel()
        let files = generatedCopies
        let fit = settings.printFit
        let layout = settings.photosPerSheet
        // Several photos per sheet: the places chosen in the Postcard layout view, with the copies.
        let sheets: [[URL?]]? = layout == .one || generatedSources.count != generatedCopies.count ? nil
            : arrangement.mapped(Dictionary(zip(generatedSources, generatedCopies), uniquingKeysWith: { first, _ in first }))
        // Where the crop of each photo lies (Fill the paper), for its corrected copy.
        let positions: [URL: CropPosition] = generatedSources.count != generatedCopies.count ? [:]
            : Dictionary(zip(generatedCopies, generatedSources).compactMap { copy, source in cropPositions[source].map { (copy, $0) } },
                         uniquingKeysWith: { first, _ in first })
        Task {
            let printer = printService.proposedPrinter(remembered: settings.printChoice)
            if let problem = await PrintMonitor.problemBeforePrinting(printer), !Self.confirmPrinting(despite: problem) {
                statusMessage = tr("Printing cancelled.")
                isPrinting = false
                return
            }
            let outcome = if let sheets {
                await printService.print(sheets: sheets, fit: fit, layout: layout, remembered: settings.printChoice, in: NSApp.keyWindow)
            } else {
                await printService.print(files: files, fit: fit, layout: layout, remembered: settings.printChoice,
                                         positions: positions, in: NSApp.keyWindow)
            }
            if let last = outcome.sent.last { settings.printChoice = PrintChoice(printer: last.printer, paper: last.paper) }
            switch outcome {
            case .sent(let sheets):
                statusMessage = layout == .one
                    ? trn(sheets.count, one: "Sent 1 copy to the printer.", other: "Sent %d copies to the printer.")
                    : trn(sheets.count, one: "Sent 1 sheet to the printer.", other: "Sent %d sheets to the printer.")
                statusKind = .success
            case .cancelled(let sent):
                statusMessage = sent.isEmpty
                    ? tr("Printing cancelled.")
                    : trn(sent.count, one: "Printing cancelled after 1 copy.", other: "Printing cancelled after %d copies.")
            case .failed(let error, _):
                statusMessage = trf("Printing failed: %@", error.localizedDescription)
                statusKind = .error
            }
            isPrinting = false
            let sent = outcome.sent
            if !sent.isEmpty { followingPrint = Task { await follow(sent) } }
        }
    }

    /// Reports in the status line how the sent copies print, until the last one is out.
    private func follow(_ sheets: [PrintService.SentSheet]) async {
        for (index, sheet) in sheets.enumerated() {
            let result = await PrintMonitor.follow(sheet) { progress in
                guard case .printing(let explanation) = progress else { return }
                let line = sheets.count > 1 && sheets.contains(where: { $0.files.count > 1 })
                    ? trf("Printing sheet %d of %d…", index + 1, sheets.count)
                    : trf("Printing copy %d of %d…", index + 1, sheets.count)
                statusMessage = explanation.map { line + " " + $0 } ?? line
                statusKind = .progress
            }
            switch result {
            case .completed:
                continue
            case .failed(let reason):
                statusMessage = sheet.files.count > 1
                    ? trf("Sheet %d of %d was not printed: %@", index + 1, sheets.count, reason)
                    : trf("Copy %d of %d was not printed: %@", index + 1, sheets.count, reason)
                statusKind = .error
                return
            case .printing, .unknown:
                // Cannot be followed (or no longer followed): the status line keeps "sent".
                return
            }
        }
        statusMessage = sheets.contains(where: { $0.files.count > 1 })
            ? trn(sheets.count, one: "1 sheet printed.", other: "%d sheets printed.")
            : trn(sheets.count, one: "1 copy printed.", other: "%d copies printed.")
        statusKind = .success
    }

    /// Asks whether to print although the printer reports a problem.
    private static func confirmPrinting(despite problem: String) -> Bool {
        let alert = NSAlert()
        alert.messageText = tr("The printer reports a problem")
        alert.informativeText = problem
        alert.addButton(withTitle: tr("Print anyway"))
        alert.addButton(withTitle: tr("Cancel"))
        return alert.runModal() == .alertFirstButtonReturn
    }

    private func confirmPrintNotice() -> Bool {
        let alert = NSAlert()
        alert.messageText = tr("Before printing")
        alert.informativeText = tr("On the printer, switch Image Optimize off (Setup > Print settings): it would correct brightness and contrast again after this correction, and it resets when the printer is turned off. In the print dialog keep the SELPHY and the borderless Postcard the app proposes, and leave scaling and any colour adjustment off.")
        alert.addButton(withTitle: tr("Continue"))
        alert.addButton(withTitle: tr("Cancel"))
        alert.showsSuppressionButton = true
        alert.suppressionButton?.title = tr("Don't show this again")
        let proceed = alert.runModal() == .alertFirstButtonReturn
        if proceed, alert.suppressionButton?.state == .on { settings.hidePrintNotice = true }
        return proceed
    }

    private func saveToRememberedFolder() {
        do {
            guard let folder = try settings.resolveSaveFolderURL() else {
                showingSaveFolderPicker = true
                return
            }
            save(to: folder)
        } catch {
            // The folder was moved or deleted: ask again.
            settings.clearSaveFolder()
            statusMessage = tr("The save folder is no longer reachable: choose it again.")
            statusKind = .warning
            showingSaveFolderPicker = true
        }
    }

    private func save(to folder: URL) {
        do {
            let saved = try ExportService.save(copies: generatedCopies, to: folder)
            savedFolder = folder
            statusMessage = trn(saved.count, one: "Saved 1 copy to %@. Originals and existing files were not modified.", other: "Saved %d copies to %@. Originals and existing files were not modified.", folder.lastPathComponent)
            statusKind = .success
        } catch {
            statusMessage = trf("Saving failed: %@", error.localizedDescription)
            statusKind = .error
        }
    }

    private func handlePhotoSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            addPhotos(urls)
        case .failure(let error):
            statusMessage = trf("Photo selection failed: %@", error.localizedDescription)
            statusKind = .error
        }
    }

    /// Adds photos to the list (used by the picker and by drag and drop); returns whether any was added.
    @discardableResult
    private func addPhotos(_ urls: [URL]) -> Bool {
        let fresh = urls.filter { PhotoFiles.isSupported($0) && !selectedPhotos.contains($0) }
        guard !fresh.isEmpty else { return false }
        fresh.forEach(access.retain)
        selectedPhotos.append(contentsOf: fresh)
        if previewPhoto == nil || !selectedPhotos.contains(previewPhoto!) { previewPhoto = selectedPhotos.first }
        statusOverride = nil   // the default status says how many photos there are and what is next
        resetGeneratedCopies()
        return true
    }

    /// Adds the photos received from outside the window, shows the first of them and says what
    /// happened.
    private func takeIncomingPhotos() {
        let (photos, ignored) = IncomingPhotos.shared.take()
        guard !photos.isEmpty || ignored > 0 else { return }
        let before = selectedPhotos.count
        addPhotos(photos)
        let added = selectedPhotos.count - before
        if let first = photos.first(where: { selectedPhotos.contains($0) }) { previewPhoto = first }
        if ignored > 0 {
            statusMessage = trn(ignored, one: "1 file received is not a photo the app can read (JPEG, JPEG XL, HEIC, AVIF, WebP, PNG, TIFF).",
                                other: "%d files received are not photos the app can read (JPEG, JPEG XL, HEIC, AVIF, WebP, PNG, TIFF).")
            statusKind = .warning
        } else if added > 0 {
            statusMessage = trn(added, one: "1 photo received was added to the list.", other: "%d photos received were added to the list.")
            statusKind = .success
        } else {
            statusMessage = tr("The photos received are already in the list.")
        }
    }

    /// Looks every two seconds for photos that AirDrop saved in the watched folder (Settings) and
    /// hands them to IncomingPhotos, like the photos opened with the app. Stops when the option is
    /// turned off or the window closes.
    private func watchAirDrop() async {
        let incoming = IncomingPhotos.shared
        let folder: URL
        do {
            guard let chosen = try settings.airDropFolder() else { incoming.airDropStatus = nil; return }
            folder = chosen
        } catch {
            AirDropWatcher.log.error("AirDrop folder cannot be opened: \(error.localizedDescription, privacy: .public)")
            incoming.airDropStatus = AirDropStatus(problem: error.localizedDescription)
            return
        }
        var watcher = AirDropWatcher(folder: folder)
        var added = 0
        let already = watcher.seenCount
        AirDropWatcher.log.info("Watching \(folder.path, privacy: .public): \(already) items already there")
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(2))
            let photos = watcher.scan()
            added += photos.count
            if !photos.isEmpty { incoming.receive(photos) }
            incoming.airDropStatus = AirDropStatus(lastCheck: Date(), readable: watcher.lastScanReadable, added: added)
        }
    }

    private func removePhoto(_ url: URL) {
        selectedPhotos.removeAll { $0 == url }
        cropPositions[url] = nil
        access.release(url)
        if previewPhoto == url { previewPhoto = selectedPhotos.first }
        resetGeneratedCopies()
    }

    private func clearPhotos() {
        statusOverride = nil
        selectedPhotos.removeAll()
        cropPositions.removeAll()
        access.releaseAll()
        previewPhoto = nil
        resetGeneratedCopies()
    }

    private func resetGeneratedCopies() {
        generatedCopies.removeAll()
        generatedSources.removeAll()
        generatedWith = nil
        generatedFolder = nil
        savedFolder = nil
    }

    /// The responder-chain action ("showSettingsWindow:") does nothing on macOS 14+: use the environment action.
    private func showSettings() { openSettings() }

    /// Why the corrected copies cannot be generated yet, shown next to the disabled button.
    private var generateUnavailableReason: String? {
        if !settings.hasProfile { return tr("Choose the ICC profile in Settings first.") }
        if selectedPhotos.isEmpty { return tr("Add photos to the list first.") }
        return nil
    }

    private func prepareCopies() {
        do {
            guard let profileURL = try settings.resolveProfileURL() else {
                statusMessage = tr("First select the Farbenwerk ICC profile.")
                return
            }

            let photoURLs = selectedPhotos
            // The chosen temporary folder (kept open by the settings), or the system one if it is
            // not reachable.
            let parent: URL?
            let temporaryFallback: Bool
            do {
                parent = try settings.temporaryFolder()
                temporaryFallback = false
            } catch {
                parent = nil
                temporaryFallback = true
            }
            let intent = settings.renderingIntent
            let bpc = settings.blackPointCompensation
            let format = settings.outputFormat
            let copySettings = currentCopySettings
            isPreparing = true
            statusMessage = tr("Colour conversion in progress…")

            progress.update(completed: 0, total: photoURLs.count)
            let batchProgress = progress
            // prepareCopies opens the access to the bookmarked profile itself, before reading it.
            // A detached task is not cancelled with its parent: the handle is kept so that the
            // Annulla button can cancel the conversion itself.
            let work = Task.detached(priority: .userInitiated) {
                try ColorCorrectionService.prepareCopies(
                    from: photoURLs,
                    printerProfileURL: profileURL,
                    intent: intent,
                    blackPointCompensation: bpc,
                    outputFormat: format,
                    temporaryParent: parent,
                    progress: { done, total in batchProgress.update(completed: done, total: total) },
                    shouldCancel: { Task.isCancelled }
                )
            }
            conversionWork = work

            Task {
                do {
                    let result = try await work.value

                    generatedCopies = result.files
                    // The copies are ready to print: show how they go on the sheets.
                    copiesGeneratedCount += 1
                    generatedSources = result.files.count == photoURLs.count ? photoURLs : []
                    generatedWith = copySettings
                    generatedFolder = result.folder
                    savedFolder = nil
                    generatedSummary = trf("%@ · BPC %@ · %@", intent.title, result.effectiveBlackPointCompensation ? tr("yes") : tr("no"), format.title)
                    var message = trn(result.files.count, one: "Generated 1 temporary copy. It was not sent to the printer.", other: "Generated %d temporary copies. They were not sent to the printer.")
                    if !result.assumedSRGBSources.isEmpty {
                        message += trf(" No embedded profile (assumed sRGB): %@.", result.assumedSRGBSources.map(\.lastPathComponent).joined(separator: ", "))
                    }
                    if temporaryFallback {
                        message += " " + trf("The chosen temporary folder (%@) cannot be reached: the system temporary folder was used.", settings.temporaryFolderDisplayName)
                    }
                    if !result.convertedSources.isEmpty {
                        message += trf(" Converted to sRGB first (grey/CMYK/Lab): %@.", result.convertedSources.map(\.lastPathComponent).joined(separator: ", "))
                    }
                    statusMessage = message
                    statusKind = .success
                } catch ColorCorrectionService.CorrectionError.cancelled {
                    statusMessage = tr("Conversion cancelled. No files were created.")
                } catch {
                    statusMessage = trf("Conversion failed: %@", error.localizedDescription)
                    statusKind = .error
                    conversionError = statusMessage
                }
                conversionWork = nil
                isPreparing = false
            }
        } catch {
            statusMessage = trf("Unable to access the ICC profile: %@", error.localizedDescription)
            statusKind = .error
        }
    }
}
