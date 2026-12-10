import SwiftUI
import AppKit
import UniformTypeIdentifiers

/// The Settings window (⌘,): profile, rendering intent and black point compensation, scanner
/// profile, temporary folder, language, theme, print notice, update check. The rendering intent is the same setting as the picker in the main window.
struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    /// Absent where the window is shown on its own (tests): then the "Check Now" button is hidden.
    @Environment(UpdateChecker.self) private var updates: UpdateChecker?
    @Environment(\.openWindow) private var openWindow
    @State private var showingProfilePicker = false
    @State private var profileReport: ICCProfileReport?
    @State private var profileMessage: String?
    @State private var profileFailed = false
    @State private var profileDropTargeted = false
    @State private var temporaryFolderMessage: String?
    @State private var airDropMessage: String?
    @State private var scannerProfileMessage: String?

    /// BPC is mandatory for perceptual/saturation with an ICC v4 printer profile.
    private var blackPointCompensationForced: Bool {
        let major = profileReport.flatMap { Int($0.version.prefix(1)) } ?? 4
        return settings.renderingIntent != .relativeColorimetric && major >= 4
    }

    /// The tabs of the window: each one is only as tall as its own settings, so that the window
    /// stays well within the screen (owner request, 2026-12-08: one long form was too tall).
    enum Tab: Hashable { case colour, files, general }

    @State private var tab: Tab

    init(tab: Tab = .colour) {
        _tab = State(initialValue: tab)
    }

    var body: some View {
        VStack(spacing: 0) {
            // A segmented control rather than a TabView: it reads the same in every theme (the
            // TabView's selected tab came out white on white in the grey theme).
            Picker(tr("Settings"), selection: $tab) {
                Text(tr("Colour")).tag(Tab.colour)
                Text(tr("Files")).tag(Tab.files)
                Text(tr("General")).tag(Tab.general)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 300)
            // Rebuilt for each language: the segmented control keeps the segment widths of its
            // first labels, so after a round trip through Italian it would not look as before.
            .id(settings.language)
            .padding(.top, Design.s)
            switch tab {
            case .colour:
                page {
                    Section(tr("Farbenwerk ICC profile")) {
                        VStack(alignment: .leading, spacing: Design.s) {
                            HStack(spacing: Design.s) {
                                Image(systemName: settings.hasProfile ? "doc.richtext" : "doc.badge.plus")
                                    .font(.title2)
                                    .foregroundStyle(.secondary)
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: Design.xxs) {
                                    Text(settings.hasProfile ? settings.activeProfileName : tr("No profile selected"))
                                        .font(.body.weight(.medium))
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                    Text(settings.usesBuiltInProfile
                                         ? tr("Included in the app: nothing to choose. You can still choose another .icc file or drag one here.")
                                         : tr("The path is remembered securely between launches. You can also drag an .icc file here."))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            HStack(spacing: Design.s) {
                                Button(settings.builtInProfileURL == nil ? tr("Choose profile…") : tr("Choose another profile…")) { showingProfilePicker = true }
                                if !settings.usesBuiltInProfile && !settings.profileDisplayName.isEmpty {
                                    Button(tr("Show in Finder")) { revealProfile() }
                                    Spacer()
                                    if settings.builtInProfileURL != nil {
                                        Button(tr("Use the built-in profile")) { forgetChosenProfile() }
                                    } else {
                                        Button(tr("Remove"), role: .destructive) { forgetChosenProfile() }
                                    }
                                }
                            }
                            if settings.builtInProfileURL != nil {
                                Link(destination: BuiltInProfile.website) {
                                    Text(verbatim: BuiltInProfile.credit)
                                }
                                .font(.caption)
                            }
                        }
                        .padding(Design.xs)
                        .background(RoundedRectangle(cornerRadius: 6).stroke(Color.accentColor, lineWidth: 2).opacity(profileDropTargeted ? 1 : 0))
                        // A profile dragged from the Finder is chosen like one picked in the dialog.
                        .dropDestination(for: URL.self) { urls, _ in
                            guard let url = urls.first(where: { ["icc", "icm"].contains($0.pathExtension.lowercased()) }) else { return false }
                            handleProfileSelection(.success([url]))
                            return true
                        } isTargeted: { profileDropTargeted = $0 }
                        if let report = profileReport {
                            Label(report.summary, systemImage: report.isExpectedPrinterProfile ? "checkmark.seal" : "exclamationmark.triangle")
                                .foregroundStyle(report.isExpectedPrinterProfile ? .green : .orange)
                            Text("ICC \(report.version) · \(report.profileClass) · \(report.colorSpace) → \(report.connectionSpace)")
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        } else if let profileMessage {
                            Label(profileMessage, systemImage: "exclamationmark.triangle")
                                .foregroundStyle(profileFailed ? .orange : .secondary)
                        }
                    }

                    Section(tr("Colour management")) {
                        Picker(tr("Rendering intent"), selection: Bindable(settings).renderingIntent) {
                            ForEach(RenderingIntent.allCases) { intent in
                                Text(intent.title).tag(intent)
                            }
                        }
                        Text(settings.renderingIntent.explanation)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Toggle(
                            tr("Black point compensation (BPC)"),
                            isOn: blackPointCompensationForced ? .constant(true) : Bindable(settings).blackPointCompensation
                        )
                        .disabled(blackPointCompensationForced)
                        if blackPointCompensationForced {
                            Text(tr("With an ICC v4 profile, black point compensation is always applied for the Perceptual and Saturation intents (ICC rule); the option only matters for Relative colorimetric."))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text(tr("Conversion uses the built-in colour engine (LittleCMS). It is a pre-correction: the resulting image is tagged sRGB for the SELPHY's own subsequent processing."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Section(tr("Scanner profile (print validation)")) {
                        HStack(spacing: Design.s) {
                            VStack(alignment: .leading, spacing: Design.xxs) {
                                Text(settings.scannerProfileName.isEmpty ? tr("None: the profile embedded in the scans is used") : settings.scannerProfileName)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                    .foregroundStyle(settings.scannerProfileName.isEmpty ? .secondary : .primary)
                                Text(tr("The ICC profile of your scanner, used by the print validation assistant to measure the scanned prints. It is proposed in every new session; a session already started keeps its own."))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer()
                            if !settings.scannerProfileName.isEmpty {
                                Button(tr("Remove"), role: .destructive) { settings.clearScannerProfile() }
                            }
                            Button(tr("Choose…")) { chooseScannerProfile() }
                        }
                        if let scannerProfileMessage {
                            Label(scannerProfileMessage, systemImage: "exclamationmark.triangle")
                                .foregroundStyle(.orange)
                                .font(.caption)
                        }
                    }
                }
            case .files:
                page {
                    Section(tr("Temporary copies")) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(settings.temporaryFolderBookmark == nil ? tr("System temporary folder") : settings.temporaryFolderDisplayName)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Text(trf("The corrected copies are written to a subfolder named “%@”; sessions older than 24 hours are removed when new copies are made. Nothing else in the folder is touched.",
                                         ColorCorrectionService.temporarySubfolderName))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer()
                            if settings.temporaryFolderBookmark != nil {
                                Button(tr("Use the system folder")) { settings.clearTemporaryFolder() }
                            }
                            Button(tr("Choose folder…")) { chooseTemporaryFolder() }
                        }
                        Button(tr("Show in Finder")) { revealTemporaryFolder() }
                            .buttonStyle(.link)
                        if let temporaryFolderMessage {
                            Label(temporaryFolderMessage, systemImage: "exclamationmark.triangle")
                                .foregroundStyle(.orange)
                                .font(.caption)
                        }
                    }

                    Section(tr("AirDrop")) {
                        Toggle(tr("Add the photos received with AirDrop"), isOn: Binding(
                            get: { settings.airDropFolderBookmark != nil },
                            set: { on in
                                if on { chooseAirDropFolder() } else { settings.clearAirDropFolder(); airDropMessage = nil }
                            }))
                        Text(settings.airDropFolderBookmark == nil
                             ? tr("macOS saves what AirDrop receives in Downloads. Turn this on and choose that folder: while the app is open, the photos that arrive there with AirDrop join the list by themselves.")
                             : trf("Watching “%@” while the app is open: only the photos that arrive with AirDrop join the list. Other downloads are left alone, and nothing in the folder is moved or deleted.",
                                   settings.airDropFolderDisplayName))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        if settings.airDropFolderBookmark != nil, let status = IncomingPhotos.shared.airDropStatus {
                            if let problem = status.problem {
                                Label(trf("The folder cannot be opened: %@", problem), systemImage: "exclamationmark.triangle")
                                    .foregroundStyle(.orange)
                                    .font(.caption)
                            } else if !status.readable {
                                Label(tr("The folder cannot be read: turn the option off and on again, and choose it again."), systemImage: "exclamationmark.triangle")
                                    .foregroundStyle(.orange)
                                    .font(.caption)
                            } else if let check = status.lastCheck {
                                Text(trf("Last check at %@; photos added since the app opened: %d.",
                                         check.formatted(date: .omitted, time: .standard), status.added))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } else if settings.airDropFolderBookmark != nil {
                            Text(tr("The folder is checked while the main window is open."))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if let airDropMessage {
                            Label(airDropMessage, systemImage: "exclamationmark.triangle")
                                .foregroundStyle(.orange)
                                .font(.caption)
                        }
                    }
                }
            case .general:
                page {
                    Section(tr("General")) {
                        Picker(tr("Language"), selection: Bindable(settings).language) {
                            ForEach(AppLanguage.allCases) { language in
                                Text(language.nativeName).tag(language)
                            }
                        }
                        Picker(tr("Interface theme"), selection: Bindable(settings).theme) {
                            ForEach(AppTheme.allCases) { theme in
                                Text(theme.title).tag(theme)
                            }
                        }
                        Text(settings.theme.explanation)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Toggle(tr("Neutral grey behind the photo in the preview"), isOn: Bindable(settings).previewNeutralSurround)
                        Toggle(tr("Show the notice before printing"), isOn: Binding(
                            get: { !settings.hidePrintNotice },
                            set: { settings.hidePrintNotice = !$0 }
                        ))
                    }

                    Section(tr("Updates")) {
                        Toggle(tr("Check for updates automatically (once a day)"), isOn: Bindable(settings).checkForUpdates)
                        HStack(alignment: .firstTextBaseline) {
                            Text(settings.lastUpdateCheck.map { trf("Last check: %@", $0.formatted(date: .abbreviated, time: .shortened)) }
                                 ?? tr("Not checked yet"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            if let updates {
                                Button(tr("Check Now")) {
                                    openWindow(id: UpdateView.windowID)
                                    Task { await updates.checkNow() }
                                }
                            }
                        }
                        Text(tr("The app asks GitHub for the list of published releases; nothing about you or your photos is sent. A new version is never installed by itself: you download it and replace the app."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .background(settings.theme.palette.paintsBackgrounds ? settings.theme.palette.windowBackground : Color.clear)
        .themed(settings.theme)
        .frame(width: 540)
        .onAppear { restoreProfileReport() }
        .fileImporter(
            isPresented: $showingProfilePicker,
            allowedContentTypes: [.data],
            allowsMultipleSelection: false,
            onCompletion: handleProfileSelection
        )
    }

    /// One tab: a grouped form as tall as its content.
    private func page<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        Form { content() }
            .formStyle(.grouped)
            .scrollContentBackground(settings.theme.palette.paintsBackgrounds ? .hidden : .automatic)
            .background(settings.theme.palette.paintsBackgrounds ? settings.theme.palette.windowBackground : Color.clear)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func chooseScannerProfile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "icc") ?? .data, UTType(filenameExtension: "icm") ?? .data]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try settings.chooseScannerProfile(at: url)
            scannerProfileMessage = nil
        } catch {
            scannerProfileMessage = trf("The profile cannot be used: %@", error.localizedDescription)
        }
    }

    /// The folder AirDrop saves to; the panel opens on the user's Downloads.
    private func chooseAirDropFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.directoryURL = AirDropWatcher.userDownloads
        panel.message = tr("Choose the folder where AirDrop saves what it receives (Downloads).")
        panel.prompt = tr("Use this folder")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try settings.chooseAirDropFolder(at: url)
            airDropMessage = nil
        } catch {
            airDropMessage = trf("The folder cannot be used: %@", error.localizedDescription)
        }
    }

    private func chooseTemporaryFolder() {
        // NSOpenPanel rather than a second fileImporter on this view (SwiftUI keeps only one).
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = tr("Use this folder")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try settings.chooseTemporaryFolder(at: url)
            temporaryFolderMessage = nil
        } catch {
            temporaryFolderMessage = trf("The folder cannot be used: %@", error.localizedDescription)
        }
    }

    /// Opens the folder that holds the temporary sessions (creating it if needed).
    private func revealTemporaryFolder() {
        do {
            let root = ColorCorrectionService.sessionRoot(in: try settings.temporaryFolder())
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            NSWorkspace.shared.open(root)
            temporaryFolderMessage = nil
        } catch {
            temporaryFolderMessage = trf("The chosen temporary folder cannot be reached: %@", error.localizedDescription)
        }
    }

    /// Selects the remembered profile in a Finder window.
    private func revealProfile() {
        do {
            guard let url = try settings.resolveProfileURL() else { return }
            url.withSecurityScope { NSWorkspace.shared.activateFileViewerSelecting([$0]) }
        } catch {
            profileFailed = true
            profileMessage = trf("The remembered profile can no longer be read: %@", error.localizedDescription)
        }
    }

    /// Forgets the chosen profile; the built-in one, when present, is inspected and used again.
    private func forgetChosenProfile() {
        settings.clearProfile()
        profileReport = nil
        profileMessage = nil
        profileFailed = false
        restoreProfileReport()
    }

    /// Shows again the report of the remembered profile after a restart.
    private func restoreProfileReport() {
        guard profileReport == nil, settings.hasProfile else { return }
        do {
            guard let url = try settings.resolveProfileURL() else { return }
            profileReport = try url.withSecurityScope { try ICCProfileInspector.inspect(url: $0) }
        } catch {
            profileFailed = true
            profileMessage = trf("The remembered profile can no longer be read: %@", error.localizedDescription)
        }
    }

    private func handleProfileSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let didStart = url.startAccessingSecurityScopedResource()
            defer { if didStart { url.stopAccessingSecurityScopedResource() } }
            do {
                let report = try ICCProfileInspector.inspect(url: url)
                try settings.chooseProfile(at: url)
                profileReport = report
                profileMessage = nil
                profileFailed = false
            } catch {
                profileReport = nil
                profileFailed = true
                profileMessage = trf("Unable to verify the profile: %@", error.localizedDescription)
            }
        case .failure(let error):
            profileFailed = true
            profileMessage = trf("Profile selection failed: %@", error.localizedDescription)
        }
    }
}
