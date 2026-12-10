import XCTest
import UniformTypeIdentifiers
import PhotoImport
@testable import SELPHYCP1500Print

/// Photos from outside the window (1.1): opened from the Finder or AirDrop, or sent from another
/// app's Share menu through the Share extension. What can be checked without the Finder and the
/// Share menu: which files are taken, when the app makes its own copy, and that the originals are
/// only read. Each test works in its own temporary folder.
@MainActor
final class IncomingPhotosTests: XCTestCase {
    private func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("selphy-incoming-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    private func file(_ name: String, in folder: URL, content: String = "photo") throws -> URL {
        let url = folder.appendingPathComponent(name)
        try Data(content.utf8).write(to: url)
        return url
    }

    private var repository: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    // MARK: Formats

    func testTheAppTheExtensionAndTheInfoPlistAgreeOnTheFormats() throws {
        XCTAssertEqual(PhotoFiles.extensions, PhotoImport.fileExtensions)
        let plist = try XCTUnwrap(NSDictionary(contentsOf: repository.appendingPathComponent("Packaging/Info.plist")))
        let documentTypes = try XCTUnwrap(plist["CFBundleDocumentTypes"] as? [[String: Any]])
        XCTAssertEqual(documentTypes.count, 1)
        XCTAssertEqual(documentTypes[0]["LSItemContentTypes"] as? [String], PhotoImport.contentTypeIdentifiers)
        XCTAssertEqual(documentTypes[0]["CFBundleTypeRole"] as? String, "Viewer")
        XCTAssertEqual(documentTypes[0]["LSHandlerRank"] as? String, "Alternate", "the app must never take over the photos on its own")
        // Every type the Open panel offers is declared, and every declared type is a format the app reads.
        for type in PhotoImport.contentTypes {
            XCTAssertTrue(PhotoImport.contentTypeIdentifiers.contains(type.identifier), type.identifier)
        }
        for identifier in PhotoImport.contentTypeIdentifiers {
            guard let type = UTType(identifier), let ext = type.preferredFilenameExtension else { continue }
            XCTAssertTrue(PhotoImport.fileExtensions.contains(ext), "\(identifier) → .\(ext)")
        }
    }

    func testTheShareExtensionIsDeclaredForPhotosOnly() throws {
        let plist = try XCTUnwrap(NSDictionary(contentsOf: repository.appendingPathComponent("Packaging/ShareExtension/Info.plist")))
        XCTAssertEqual(plist["CFBundleExecutable"] as? String, "SELPHYShareExtension")
        XCTAssertEqual(plist["CFBundlePackageType"] as? String, "XPC!")
        XCTAssertEqual(plist["CFBundleIdentifier"] as? String, "it.spinolo.selphycp1500print.share",
                       "an app extension's identifier starts with its app's")
        let ext = try XCTUnwrap(plist["NSExtension"] as? [String: Any])
        XCTAssertEqual(ext["NSExtensionPointIdentifier"] as? String, "com.apple.share-services")
        XCTAssertEqual(ext["NSExtensionPrincipalClass"] as? String, "SELPHYShareViewController")
        let rule = try XCTUnwrap((ext["NSExtensionAttributes"] as? [String: Any])?["NSExtensionActivationRule"] as? [String: Any])
        XCTAssertEqual(Set(rule.keys), ["NSExtensionActivationSupportsImageWithMaxCount"])
        let entitlements = try XCTUnwrap(NSDictionary(contentsOf: repository.appendingPathComponent("Packaging/ShareExtension/SELPHYShare.entitlements")))
        XCTAssertEqual(entitlements["com.apple.security.app-sandbox"] as? Bool, true)
    }

    func testTheSharedTypeIsTheFirstPhotoFormatOffered() {
        XCTAssertEqual(PhotoImport.preferredType(among: [.heic, .jpeg]), .heic, "the original before the JPEG made from it")
        XCTAssertEqual(PhotoImport.preferredType(among: [.fileURL, .png]), .png)
        XCTAssertNil(PhotoImport.preferredType(among: [.plainText, .url, .quickTimeMovie]))
        XCTAssertNil(PhotoImport.preferredType(among: []))
    }

    func testSharedPhotosGetASafeNameWithTheRightExtension() {
        XCTAssertEqual(PhotoImport.fileName(suggested: "IMG_0042", type: .heic), "IMG_0042.heic")
        XCTAssertEqual(PhotoImport.fileName(suggested: "IMG_0042.HEIC", type: .jpeg), "IMG_0042.jpeg")
        XCTAssertEqual(PhotoImport.fileName(suggested: "Holiday.2026", type: .png), "Holiday.2026.png")
        XCTAssertEqual(PhotoImport.fileName(suggested: "../a/b:c", type: .jpeg), "-a-b-c.jpeg")
        XCTAssertEqual(PhotoImport.fileName(suggested: nil, type: .tiff), "Photo.tiff")
        XCTAssertEqual(PhotoImport.fileName(suggested: "  ", type: .png), "Photo.png")
    }

    // MARK: Copies

    func testCopiesNeverOverwriteAndTheSamePhotoIsNotCopiedTwice() throws {
        let source = try folder(), target = try folder()
        let a = try file("a.jpg", in: source, content: "first")
        let b = try file("b.jpg", in: source, content: "second")
        let first = try PhotoImport.copy(a, named: "Photo.jpg", into: target)
        let again = try PhotoImport.copy(a, named: "Photo.jpg", into: target)
        let other = try PhotoImport.copy(b, named: "Photo.jpg", into: target)
        XCTAssertEqual(first.lastPathComponent, "Photo.jpg")
        XCTAssertEqual(again, first)
        XCTAssertEqual(other.lastPathComponent, "Photo 2.jpg")
        XCTAssertEqual(try String(contentsOf: first, encoding: .utf8), "first")
        XCTAssertEqual(try String(contentsOf: other, encoding: .utf8), "second")
        // The originals are untouched.
        XCTAssertEqual(try String(contentsOf: a, encoding: .utf8), "first")
        XCTAssertEqual(try String(contentsOf: b, encoding: .utf8), "second")
    }

    func testOnlyLentPhotosAreCopied() throws {
        let own = try folder()
        XCTAssertTrue(PhotoImport.isLent(URL(fileURLWithPath: "/private/var/folders/xy/T/IMG_1.heic"), ownFolder: own))
        XCTAssertTrue(PhotoImport.isLent(URL(fileURLWithPath: "/tmp/IMG_1.heic"), ownFolder: own))
        XCTAssertTrue(PhotoImport.isLent(URL(fileURLWithPath: "/Users/m/Library/Containers/it.spinolo.selphycp1500print.share/Data/tmp/Shared photos/x/IMG_1.heic"), ownFolder: own))
        XCTAssertFalse(PhotoImport.isLent(URL(fileURLWithPath: "/Users/m/Downloads/IMG_1.heic"), ownFolder: own), "AirDrop puts photos in Downloads")
        XCTAssertFalse(PhotoImport.isLent(URL(fileURLWithPath: "/Volumes/Card/DCIM/IMG_1.jpg"), ownFolder: own))
        XCTAssertFalse(PhotoImport.isLent(own.appendingPathComponent("IMG_1.heic"), ownFolder: own), "the app's own copies")
    }

    // MARK: The app's inbox

    func testReceivedPhotosAreTakenOnceAndLentOnesAreCopied() throws {
        let own = try folder(), lent = try folder()
        let inbox = IncomingPhotos(folder: own)
        let shared = try file("IMG_7.heic", in: lent)
        let text = try file("notes.txt", in: lent)
        let downloads = URL(fileURLWithPath: "/Users/Shared/Downloads/IMG_8.jpg")   // used where it is
        inbox.receive([shared, text, downloads])
        XCTAssertEqual(inbox.deliveries, 1)
        let taken = inbox.take()
        XCTAssertEqual(taken.ignored, 1)
        XCTAssertEqual(taken.photos.count, 2)
        XCTAssertEqual(taken.photos[0].deletingLastPathComponent().standardizedFileURL.resolvingSymlinksInPath(),
                       own.standardizedFileURL.resolvingSymlinksInPath())
        XCTAssertEqual(taken.photos[0].lastPathComponent, "IMG_7.heic")
        XCTAssertEqual(taken.photos[1], downloads)
        XCTAssertTrue(FileManager.default.fileExists(atPath: shared.path), "the lent file is only read")
        // Taken: nothing left; the same photo sent again is the same copy.
        XCTAssertEqual(inbox.take().photos, [])
        XCTAssertEqual(inbox.take().ignored, 0)
        inbox.receive([shared])
        XCTAssertEqual(inbox.deliveries, 2)
        XCTAssertEqual(inbox.take().photos, [taken.photos[0]])
    }

    func testOnlyFilesThatAreNotPhotosAreStillADelivery() throws {
        let inbox = IncomingPhotos(folder: try folder())
        inbox.receive([URL(fileURLWithPath: "/Users/Shared/report.pdf")])
        XCTAssertEqual(inbox.deliveries, 1, "the window must say that the file was not taken")
        XCTAssertEqual(inbox.take().ignored, 1)
    }

    func testTheFolderOfReceivedPhotosIsEmptiedAtLaunch() throws {
        let own = try folder()
        let inbox = IncomingPhotos(folder: own)
        _ = try file("old.jpg", in: own)
        let delegate = AppDelegate()
        delegate.incoming = inbox
        delegate.applicationWillFinishLaunching(Notification(name: NSApplication.willFinishLaunchingNotification))
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: own.path), [])
        XCTAssertTrue(FileManager.default.fileExists(atPath: own.path))
    }
}
