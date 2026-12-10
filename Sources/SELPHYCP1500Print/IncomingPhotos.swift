import Foundation
import Observation
import PhotoImport

/// Photos handed to the app from outside the window: opened from the Finder ("Open With", the
/// Dock icon), received with AirDrop and opened from there, or sent from another app's Share menu
/// through the app's Share extension. The app delegate puts them here; the main window takes them
/// and adds them to its list as if they had been dropped on it.
///
/// A photo that is only lent (temporary files, another app's container: see
/// `PhotoImport.isLent`) is copied at once into `folder`, the app's own folder of received
/// photos, emptied at every launch; any other photo is used where it is, read-only.
@MainActor
@Observable
final class IncomingPhotos {
    static let shared = IncomingPhotos()

    /// Photos received and not yet taken by the window.
    private(set) var pending: [URL] = []
    /// Files received that are not photos the app reads, or that could not be copied.
    private(set) var ignored = 0
    /// Grows at every delivery, so that the window notices one even when it brings only files
    /// that were ignored.
    private(set) var deliveries = 0

    let folder: URL

    /// What the AirDrop watch (Settings > AirDrop) last did, shown in Settings; nil = not watching.
    var airDropStatus: AirDropStatus?

    init(folder: URL = IncomingPhotos.defaultFolder) {
        self.folder = folder
    }

    /// In the app's own (sandbox) caches folder.
    nonisolated static var defaultFolder: URL {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return caches.appendingPathComponent("Received photos", isDirectory: true)
    }

    /// Takes in `urls`: the photos join `pending`, the rest is counted in `ignored`.
    func receive(_ urls: [URL]) {
        var fresh: [URL] = []
        for url in urls {
            guard PhotoImport.isSupported(url) else { ignored += 1; continue }
            guard PhotoImport.isLent(url, ownFolder: folder) else { fresh.append(url); continue }
            do {
                let copy = try url.withSecurityScope { try PhotoImport.copy($0, named: $0.lastPathComponent, into: folder) }
                fresh.append(copy)
            } catch {
                ignored += 1
            }
        }
        pending.append(contentsOf: fresh.filter { !pending.contains($0) })
        deliveries += 1
    }

    /// Hands the received photos and the number of files ignored to the window, and forgets them.
    func take() -> (photos: [URL], ignored: Int) {
        let taken = (pending, ignored)
        if !pending.isEmpty { pending = [] }
        if ignored != 0 { ignored = 0 }
        return taken
    }

    /// Empties the folder of received photos (at launch: the list of the previous session is gone).
    func clearFolder() {
        let files = FileManager.default
        guard let items = try? files.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else { return }
        for item in items { try? files.removeItem(at: item) }
    }
}

/// The state of the AirDrop watch, for Settings.
struct AirDropStatus: Equatable {
    var lastCheck: Date?
    /// Whether the folder could be listed at the last check.
    var readable = true
    var added = 0
    var problem: String?

    init(lastCheck: Date, readable: Bool, added: Int) {
        self.lastCheck = lastCheck
        self.readable = readable
        self.added = added
    }

    init(problem: String) {
        self.problem = problem
    }
}
