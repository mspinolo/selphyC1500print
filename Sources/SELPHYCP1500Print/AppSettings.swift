import Foundation
import Observation
import AppKit

enum RenderingIntent: String, CaseIterable, Identifiable, Sendable, Hashable {
    case perceptual
    case relativeColorimetric
    case saturation

    var id: String { rawValue }

    var title: String {
        switch self {
        case .perceptual: tr("Perceptual")
        case .relativeColorimetric: tr("Relative colorimetric")
        case .saturation: tr("Saturation")
        }
    }

    var explanation: String {
        switch self {
        case .perceptual: tr("Uses the profile's perceptual mapping.")
        case .relativeColorimetric: tr("Keeps in-gamut colours and adapts the media white.")
        case .saturation: tr("Favours vividness; mostly useful for graphics.")
        }
    }
}

enum OutputFormat: String, CaseIterable, Identifiable, Sendable, Hashable {
    case png
    case jpeg

    var id: String { rawValue }

    var title: String {
        switch self {
        case .png: tr("PNG (lossless)")
        case .jpeg: tr("JPEG (lossy)")
        }
    }

    var fileExtension: String {
        switch self {
        case .png: "png"
        case .jpeg: "jpg"
        }
    }

    var explanation: String {
        switch self {
        case .png: tr("Recommended: no loss after colour correction. Larger files.")
        case .jpeg: tr("Smaller files, but lossy compression is applied after colour correction.")
        }
    }
}

@MainActor
@Observable
final class AppSettings {
    /// The printer and paper last used in the print dialog (proposed again next time).
    var selectedPrinterName: String {
        didSet { defaults.set(selectedPrinterName, forKey: Keys.printerName) }
    }

    var selectedPaperName: String {
        didSet { defaults.set(selectedPaperName, forKey: Keys.paperName) }
    }

    var printChoice: PrintChoice {
        get { PrintChoice(printer: selectedPrinterName, paper: selectedPaperName) }
        set {
            if selectedPrinterName != newValue.printer { selectedPrinterName = newValue.printer }
            if selectedPaperName != newValue.paper { selectedPaperName = newValue.paper }
        }
    }

    var renderingIntent: RenderingIntent {
        didSet { defaults.set(renderingIntent.rawValue, forKey: Keys.renderingIntent) }
    }

    var blackPointCompensation: Bool {
        didSet { defaults.set(blackPointCompensation, forKey: Keys.blackPointCompensation) }
    }

    /// How the image is placed on the sheet when printing.
    var printFit: PrintFit {
        didSet { defaults.set(printFit.rawValue, forKey: Keys.printFit) }
    }

    /// The notice shown before printing (Image Optimize...) can be silenced by the user.
    var hidePrintNotice: Bool {
        didSet { defaults.set(hidePrintNotice, forKey: Keys.hidePrintNotice) }
    }

    var outputFormat: OutputFormat {
        didSet { defaults.set(outputFormat.rawValue, forKey: Keys.outputFormat) }
    }

    /// Preview option: simulate the paper tint and brightness (shared by the preview and the
    /// full-screen view).
    var simulatePaperWhite: Bool {
        didSet { defaults.set(simulatePaperWhite, forKey: Keys.simulatePaperWhite) }
    }

    /// Preview option: stretch the printed black to the monitor's black.
    var previewMonitorBlack: Bool {
        didSet { defaults.set(previewMonitorBlack, forKey: Keys.previewMonitorBlack) }
    }

    /// The neutral middle grey (L* 50) around the photo in the preview, whatever the theme.
    var previewNeutralSurround: Bool {
        didSet { defaults.set(previewNeutralSurround, forKey: Keys.previewNeutralSurround) }
    }

    /// Photos per sheet when printing the corrected copies: 1, 2 or 4.
    var photosPerSheet: SheetLayout {
        didSet { defaults.set(photosPerSheet.rawValue, forKey: Keys.photosPerSheet) }
    }

    /// The scanner profile of the print validation, remembered between sessions.
    private(set) var scannerProfileBookmark: Data? {
        didSet { defaults.set(scannerProfileBookmark, forKey: Keys.scannerProfileBookmark) }
    }

    private(set) var scannerProfileName: String {
        didSet { defaults.set(scannerProfileName, forKey: Keys.scannerProfileName) }
    }

    /// Whether the app looks for a newer release on GitHub by itself, at most once a day (on by
    /// default; "Check now" works either way).
    var checkForUpdates: Bool {
        didSet { defaults.set(checkForUpdates, forKey: Keys.checkForUpdates) }
    }

    /// When the app last asked GitHub for the releases (nil = never).
    var lastUpdateCheck: Date? {
        didSet { defaults.set(lastUpdateCheck, forKey: Keys.lastUpdateCheck) }
    }

    /// The release the user chose to skip ("" = none): not offered again by the automatic check.
    var skippedUpdateVersion: String {
        didSet { defaults.set(skippedUpdateVersion, forKey: Keys.skippedUpdateVersion) }
    }

    /// Interface theme: neutral grey by default (for judging colours); light or dark on request.
    var theme: AppTheme {
        didSet { defaults.set(theme.rawValue, forKey: Keys.theme) }
    }

    /// Interface language: English by default, Italian on request.
    var language: AppLanguage {
        didSet {
            Localizer.shared.language = language
            defaults.set(language.rawValue, forKey: Keys.language)
        }
    }

    private(set) var profileBookmark: Data? {
        didSet { defaults.set(profileBookmark, forKey: Keys.profileBookmark) }
    }

    private(set) var profileDisplayName: String {
        didSet { defaults.set(profileDisplayName, forKey: Keys.profileDisplayName) }
    }

    /// Folder the corrected copies are saved to, remembered as a security-scoped bookmark.
    private(set) var saveFolderBookmark: Data? {
        didSet { defaults.set(saveFolderBookmark, forKey: Keys.saveFolderBookmark) }
    }

    private(set) var saveFolderDisplayName: String {
        didSet { defaults.set(saveFolderDisplayName, forKey: Keys.saveFolderDisplayName) }
    }

    /// Folder for the temporary corrected copies (nil = the system temporary folder).
    private(set) var temporaryFolderBookmark: Data? {
        didSet { defaults.set(temporaryFolderBookmark, forKey: Keys.temporaryFolderBookmark) }
    }

    private(set) var temporaryFolderDisplayName: String {
        didSet { defaults.set(temporaryFolderDisplayName, forKey: Keys.temporaryFolderDisplayName) }
    }

    /// The folder watched for photos received with AirDrop (Downloads), nil = not watched (1.1).
    private(set) var airDropFolderBookmark: Data? {
        didSet { defaults.set(airDropFolderBookmark, forKey: Keys.airDropFolderBookmark) }
    }

    private(set) var airDropFolderDisplayName: String {
        didSet { defaults.set(airDropFolderDisplayName, forKey: Keys.airDropFolderDisplayName) }
    }

    @ObservationIgnored private var openAirDropFolder: URL?

    /// Grows when the AirDrop folder is chosen or the option is turned off: the watch restarts on
    /// it. Not on the bookmark itself, which `airDropFolder()` renews when it is stale (a watch
    /// keyed on it restarted for ever, forgetting what it had seen).
    private(set) var airDropFolderChanges = 0

    /// The chosen temporary folder with its security-scoped access kept open for the whole run:
    /// the copies written there must stay readable for printing, saving and the Finder.
    @ObservationIgnored private var openTemporaryFolder: URL?

    private let defaults: UserDefaults

    private enum Keys {
        static let language = "language"
        static let theme = "interfaceTheme"
        static let simulatePaperWhite = "previewSimulatePaperWhite"
        static let previewMonitorBlack = "previewMonitorBlack"
        static let printerName = "selectedPrinterName"
        static let paperName = "selectedPaperName"
        static let renderingIntent = "renderingIntent"
        static let blackPointCompensation = "blackPointCompensation"
        static let outputFormat = "outputFormat"
        static let printFit = "printFit"
        static let hidePrintNotice = "hidePrintNotice"
        static let previewNeutralSurround = "previewNeutralSurround"
        static let photosPerSheet = "photosPerSheet"
        static let scannerProfileBookmark = "scannerProfileBookmark"
        static let scannerProfileName = "scannerProfileName"
        static let checkForUpdates = "checkForUpdates"
        static let lastUpdateCheck = "lastUpdateCheck"
        static let skippedUpdateVersion = "skippedUpdateVersion"
        static let profileBookmark = "profileBookmark"
        static let profileDisplayName = "profileDisplayName"
        static let saveFolderBookmark = "saveFolderBookmark"
        static let saveFolderDisplayName = "saveFolderDisplayName"
        static let temporaryFolderBookmark = "temporaryFolderBookmark"
        static let temporaryFolderDisplayName = "temporaryFolderDisplayName"
        static let airDropFolderBookmark = "airDropFolderBookmark"
        static let airDropFolderDisplayName = "airDropFolderDisplayName"
    }

    /// The Farbenwerk profile shipped inside the app (nil when running outside the app bundle, as in
    /// the tests): used whenever the user has not chosen another profile.
    let builtInProfileURL: URL?

    init(defaults: UserDefaults = .standard, builtInProfile: URL? = BuiltInProfile.url) {
        self.builtInProfileURL = builtInProfile
        self.defaults = defaults
        let language = AppLanguage(rawValue: defaults.string(forKey: Keys.language) ?? "") ?? .english
        self.language = language
        Localizer.shared.language = language
        self.selectedPrinterName = defaults.string(forKey: Keys.printerName) ?? ""
        self.selectedPaperName = defaults.string(forKey: Keys.paperName) ?? ""
        self.renderingIntent = RenderingIntent(rawValue: defaults.string(forKey: Keys.renderingIntent) ?? "") ?? .perceptual
        self.blackPointCompensation = defaults.object(forKey: Keys.blackPointCompensation) as? Bool ?? false
        self.outputFormat = OutputFormat(rawValue: defaults.string(forKey: Keys.outputFormat) ?? "") ?? .png
        self.printFit = PrintFit(rawValue: defaults.string(forKey: Keys.printFit) ?? "") ?? .fit
        self.hidePrintNotice = defaults.bool(forKey: Keys.hidePrintNotice)
        self.theme = AppTheme(stored: defaults.string(forKey: Keys.theme))
        self.simulatePaperWhite = defaults.bool(forKey: Keys.simulatePaperWhite)
        self.previewMonitorBlack = defaults.bool(forKey: Keys.previewMonitorBlack)
        self.previewNeutralSurround = defaults.object(forKey: Keys.previewNeutralSurround) as? Bool ?? true
        self.photosPerSheet = SheetLayout(rawValue: defaults.integer(forKey: Keys.photosPerSheet)) ?? .one
        self.scannerProfileBookmark = defaults.data(forKey: Keys.scannerProfileBookmark)
        self.scannerProfileName = defaults.string(forKey: Keys.scannerProfileName) ?? ""
        self.checkForUpdates = defaults.object(forKey: Keys.checkForUpdates) as? Bool ?? true
        self.lastUpdateCheck = defaults.object(forKey: Keys.lastUpdateCheck) as? Date
        self.skippedUpdateVersion = defaults.string(forKey: Keys.skippedUpdateVersion) ?? ""
        self.profileBookmark = defaults.data(forKey: Keys.profileBookmark)
        self.profileDisplayName = defaults.string(forKey: Keys.profileDisplayName) ?? ""
        self.saveFolderBookmark = defaults.data(forKey: Keys.saveFolderBookmark)
        self.saveFolderDisplayName = defaults.string(forKey: Keys.saveFolderDisplayName) ?? ""
        self.temporaryFolderBookmark = defaults.data(forKey: Keys.temporaryFolderBookmark)
        self.temporaryFolderDisplayName = defaults.string(forKey: Keys.temporaryFolderDisplayName) ?? ""
        self.airDropFolderBookmark = defaults.data(forKey: Keys.airDropFolderBookmark)
        self.airDropFolderDisplayName = defaults.string(forKey: Keys.airDropFolderDisplayName) ?? ""
    }

    /// Whether a printer profile is available: the one the user chose, or the built-in one.
    var hasProfile: Bool { profileBookmark != nil || builtInProfileURL != nil }

    /// Whether the built-in Farbenwerk profile is the one in use.
    var usesBuiltInProfile: Bool { profileBookmark == nil && builtInProfileURL != nil }

    /// The file name of the profile in use ("" when there is none).
    var activeProfileName: String {
        if profileBookmark != nil { return profileDisplayName }
        return builtInProfileURL == nil ? "" : BuiltInProfile.fileName
    }

    func chooseProfile(at url: URL) throws {
        let bookmark = try url.bookmarkData(
            options: [.withSecurityScope],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        profileBookmark = bookmark
        profileDisplayName = url.lastPathComponent
    }

    /// The bytes of the printer profile in use (chosen or built in), read with its sandbox access;
    /// nil when there is none.
    func readProfile() throws -> Data? {
        guard let url = try resolveProfileURL() else { return nil }
        return try url.withSecurityScope { try Data(contentsOf: $0) }
    }

    /// The profile the user chose, or else the built-in one; nil when there is neither.
    func resolveProfileURL() throws -> URL? {
        guard let profileBookmark else { return builtInProfileURL }
        var isStale = false
        let url = try URL(
            resolvingBookmarkData: profileBookmark,
            options: [.withSecurityScope],
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        )
        if isStale {
            try chooseProfile(at: url)
        }
        return url
    }

    func chooseSaveFolder(at url: URL) throws {
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
        let bookmark = try url.bookmarkData(
            options: [.withSecurityScope],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        saveFolderBookmark = bookmark
        saveFolderDisplayName = url.lastPathComponent
    }

    /// The remembered save folder, or nil if none is set. A stale bookmark is renewed.
    func resolveSaveFolderURL() throws -> URL? {
        guard let saveFolderBookmark else { return nil }
        var isStale = false
        let url = try URL(
            resolvingBookmarkData: saveFolderBookmark,
            options: [.withSecurityScope],
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        )
        if isStale {
            try chooseSaveFolder(at: url)
        }
        return url
    }

    func clearSaveFolder() {
        saveFolderBookmark = nil
        saveFolderDisplayName = ""
    }

    func chooseTemporaryFolder(at url: URL) throws {
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
        let bookmark = try url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
        closeTemporaryFolder()
        temporaryFolderBookmark = bookmark
        temporaryFolderDisplayName = url.path
    }

    /// Back to the system temporary folder.
    func clearTemporaryFolder() {
        closeTemporaryFolder()
        temporaryFolderBookmark = nil
        temporaryFolderDisplayName = ""
    }

    /// The chosen temporary folder, opened for access, or nil when none is chosen. Throws when a
    /// folder is chosen but cannot be reached (deleted, disconnected drive).
    func temporaryFolder() throws -> URL? {
        guard let temporaryFolderBookmark else { return nil }
        if let openTemporaryFolder { return openTemporaryFolder }
        var isStale = false
        let url = try URL(resolvingBookmarkData: temporaryFolderBookmark, options: [.withSecurityScope],
                          relativeTo: nil, bookmarkDataIsStale: &isStale)
        var isDirectory: ObjCBool = false
        let opened = url.startAccessingSecurityScopedResource()
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            if opened { url.stopAccessingSecurityScopedResource() }
            throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: url.path])
        }
        if isStale, let renewed = try? url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil) {
            self.temporaryFolderBookmark = renewed
        }
        if opened { openTemporaryFolder = url }
        return url
    }

    /// Starts watching `url` (the folder AirDrop saves to) for received photos.
    func chooseAirDropFolder(at url: URL) throws {
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
        let bookmark = try url.bookmarkData(options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
                                            includingResourceValuesForKeys: nil, relativeTo: nil)
        closeAirDropFolder()
        airDropFolderBookmark = bookmark
        airDropFolderDisplayName = url.path
        airDropFolderChanges += 1
    }

    /// Stops watching for photos received with AirDrop.
    func clearAirDropFolder() {
        closeAirDropFolder()
        airDropFolderBookmark = nil
        airDropFolderDisplayName = ""
        airDropFolderChanges += 1
    }

    /// The watched AirDrop folder, opened for (read) access for the whole run, or nil when none
    /// is chosen. Throws when it cannot be reached.
    func airDropFolder() throws -> URL? {
        guard let airDropFolderBookmark else { return nil }
        if let openAirDropFolder { return openAirDropFolder }
        var isStale = false
        let url = try URL(resolvingBookmarkData: airDropFolderBookmark, options: [.withSecurityScope],
                          relativeTo: nil, bookmarkDataIsStale: &isStale)
        let opened = url.startAccessingSecurityScopedResource()
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            if opened { url.stopAccessingSecurityScopedResource() }
            throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: url.path])
        }
        if isStale, let renewed = try? url.bookmarkData(options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
                                                        includingResourceValuesForKeys: nil, relativeTo: nil) {
            self.airDropFolderBookmark = renewed
        }
        if opened { openAirDropFolder = url }
        return url
    }

    private func closeAirDropFolder() {
        openAirDropFolder?.stopAccessingSecurityScopedResource()
        openAirDropFolder = nil
    }

    private func closeTemporaryFolder() {
        openTemporaryFolder?.stopAccessingSecurityScopedResource()
        openTemporaryFolder = nil
    }

    /// Forgets the chosen profile: the built-in one, when present, is used again.
    func clearProfile() {
        profileBookmark = nil
        profileDisplayName = ""
    }

    // MARK: Scanner profile (print validation)

    /// Remembers a scanner profile: proposed in every new validation session.
    func rememberScannerProfile(bookmark: Data?, name: String?) {
        scannerProfileBookmark = bookmark
        scannerProfileName = bookmark == nil ? "" : (name ?? "")
    }

    func chooseScannerProfile(at url: URL) throws {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        rememberScannerProfile(bookmark: try Bookmarks.make(url), name: url.lastPathComponent)
    }

    func clearScannerProfile() {
        rememberScannerProfile(bookmark: nil, name: nil)
    }

    /// The remembered scanner profile's file, or nil.
    func resolveScannerProfileURL() -> URL? {
        Bookmarks.resolve(scannerProfileBookmark)
    }
}
