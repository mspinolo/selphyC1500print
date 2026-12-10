import AppKit
import PhotoImport
import UniformTypeIdentifiers

/// The "SELPHY CP1500 Print" entry of the macOS Share menu (Photos, Finder, Safari, Preview…).
///
/// It copies the shared photos, as the sharing app offers them and without changing a byte, into
/// its own temporary folder (the sharing app often lends a file only while it is being read), then
/// opens the copies with the app, which adds them to its list as if they had been dropped on it
/// (see IncomingPhotos in the app). No window to fill in: a spinner while the photos are copied.
@objc(SELPHYShareViewController)
final class ShareViewController: NSViewController {
    override var nibName: NSNib.Name? { nil }

    override func loadView() {
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 160, height: 80))
        let spinner = NSProgressIndicator(frame: NSRect(x: 64, y: 24, width: 32, height: 32))
        spinner.style = .spinning
        spinner.startAnimation(nil)
        view.addSubview(spinner)
        self.view = view
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let items = extensionContext?.inputItems.compactMap { $0 as? NSExtensionItem } ?? []
        let providers = items.flatMap { $0.attachments ?? [] }
        Task { await share(providers) }
    }

    private func share(_ providers: [NSItemProvider]) async {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("Shared photos", isDirectory: true)
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        var copies: [URL] = []
        for provider in providers {
            if let copy = try? await SharedPhotoLoader.copy(provider, into: folder) { copies.append(copy) }
        }
        guard !copies.isEmpty else {
            extensionContext?.cancelRequest(withError: CocoaError(.fileReadUnsupportedScheme))
            return
        }
        do {
            try await openInApp(copies)
            extensionContext?.completeRequest(returningItems: nil)
        } catch {
            extensionContext?.cancelRequest(withError: error)
        }
    }

    /// Opens the copies with the app that contains this extension
    /// (…/SELPHY CP1500 Print.app/Contents/PlugIns/SELPHYShare.appex).
    private func openInApp(_ files: [URL]) async throws {
        var app = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        if app.pathExtension != "app",
           let registered = NSWorkspace.shared.urlForApplication(withBundleIdentifier: SharedPhotoLoader.appIdentifier) {
            app = registered
        }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        _ = try await NSWorkspace.shared.open(files, withApplicationAt: app, configuration: configuration)
    }
}

/// Reads one shared item into a file of the extension's own.
enum SharedPhotoLoader {
    static let appIdentifier = "it.spinolo.selphycp1500print"

    @MainActor
    static func copy(_ provider: NSItemProvider, into folder: URL) async throws -> URL {
        let name = provider.suggestedName
        if let type = PhotoImport.preferredType(among: provider.registeredContentTypes) {
            return try await withCheckedThrowingContinuation { continuation in
                _ = provider.loadFileRepresentation(for: type, openInPlace: false,
                                                    completionHandler: fileHandler(continuation, name: name, type: type, folder: folder))
            }
        }
        // Some apps offer only the file's address (a file URL): the photo is copied from there.
        if provider.canLoadObject(ofClass: URL.self) {
            return try await withCheckedThrowingContinuation { continuation in
                _ = provider.loadObject(ofClass: URL.self, completionHandler: urlHandler(continuation, folder: folder))
            }
        }
        throw CocoaError(.fileReadUnsupportedScheme)
    }

    /// Made outside the main actor: the system calls it on a queue of its own, and the file it
    /// gives exists only until it returns, so the copy is made right there.
    nonisolated private static func fileHandler(
        _ continuation: CheckedContinuation<URL, Error>, name: String?, type: UTType, folder: URL
    ) -> @Sendable (URL?, Bool, Error?) -> Void {
        { url, _, error in
            guard let url else { continuation.resume(throwing: error ?? CocoaError(.fileReadUnknown)); return }
            continuation.resume(with: Result {
                try PhotoImport.copy(url, named: PhotoImport.fileName(suggested: name, type: type), into: folder)
            })
        }
    }

    nonisolated private static func urlHandler(
        _ continuation: CheckedContinuation<URL, Error>, folder: URL
    ) -> @Sendable (URL?, Error?) -> Void {
        { url, error in
            guard let url, url.isFileURL, PhotoImport.isSupported(url) else {
                continuation.resume(throwing: error ?? CocoaError(.fileReadUnsupportedScheme))
                return
            }
            continuation.resume(with: Result {
                let granted = url.startAccessingSecurityScopedResource()
                defer { if granted { url.stopAccessingSecurityScopedResource() } }
                return try PhotoImport.copy(url, named: url.lastPathComponent, into: folder)
            })
        }
    }
}
