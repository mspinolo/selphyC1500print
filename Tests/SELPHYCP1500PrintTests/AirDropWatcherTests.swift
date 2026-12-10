import XCTest
@testable import SELPHYCP1500Print

/// Settings > AirDrop: the watched folder hands over only the photos AirDrop delivered after the
/// watch started, once each and once complete; nothing else, and nothing is touched.
@MainActor
final class AirDropWatcherTests: XCTestCase {
    private func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("selphy-airdrop-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    @discardableResult
    private func write(_ name: String, in folder: URL, _ content: String = "photo") throws -> URL {
        let url = folder.appendingPathComponent(name)
        try Data(content.utf8).write(to: url)
        return url
    }

    /// Files whose name starts with "air" stand for what AirDrop delivered.
    private func watcher(_ folder: URL) -> AirDropWatcher {
        AirDropWatcher(folder: folder, deliveredByAirDrop: { $0.lastPathComponent.hasPrefix("air") })
    }

    func testOnlyNewCompletePhotosFromAirDropAreHandedOverOnce() throws {
        let downloads = try folder()
        try write("air-before.jpg", in: downloads)
        var watch = watcher(downloads)
        XCTAssertEqual(watch.scan(), [], "what was already there is left alone")
        let photo = try write("air-IMG_1.heic", in: downloads)
        try write("browser.jpg", in: downloads)
        try write("air-notes.txt", in: downloads)
        try write("air-partial.jpg.download", in: downloads)
        XCTAssertEqual(watch.scan(), [], "a new file waits one scan, until its size stops changing")
        XCTAssertEqual(watch.scan().map(\.lastPathComponent), [photo.lastPathComponent])
        XCTAssertEqual(watch.scan(), [], "once each")
        XCTAssertTrue(FileManager.default.fileExists(atPath: photo.path), "nothing is moved or deleted")
    }

    func testAPhotoStillBeingWrittenWaits() throws {
        let downloads = try folder()
        var watch = watcher(downloads)
        let photo = try write("air-big.jpg", in: downloads, "part")
        XCTAssertEqual(watch.scan(), [])
        try Data("part and the rest".utf8).write(to: photo)
        XCTAssertEqual(watch.scan(), [], "it grew")
        XCTAssertEqual(watch.scan().map(\.lastPathComponent), [photo.lastPathComponent])
    }

    /// As on the owner's Mac: AirDrop creates the photo empty and unmarked, then fills and marks
    /// it. A new photo first seen empty is followed however long it takes, until it is complete
    /// and marked.
    func testAPhotoFirstSeenEmptyIsFollowedUntilCompleteAndMarked() throws {
        let downloads = try folder()
        var marked = false
        var watch = AirDropWatcher(folder: downloads, deliveredByAirDrop: { _ in marked })
        let start = Date()
        let photo = try write("IMG_4543.heic", in: downloads, "")
        try write("notes.txt", in: downloads, "")
        XCTAssertEqual(watch.scan(now: start), [])
        XCTAssertEqual(watch.scan(now: start + 2), [], "empty: waited for")
        XCTAssertEqual(watch.scan(now: start + 600), [], "for as long as it takes")
        try Data("the whole photo".utf8).write(to: photo)
        XCTAssertEqual(watch.scan(now: start + 602), [], "it grew")
        XCTAssertEqual(watch.scan(now: start + 604), [], "complete, not marked yet")
        XCTAssertEqual(watch.scan(now: start + 1200), [], "still followed, past the wait for other photos")
        marked = true
        XCTAssertEqual(watch.scan(now: start + 1202).map(\.lastPathComponent), ["IMG_4543.heic"], "complete and marked")
        XCTAssertEqual(watch.scan(now: start + 1204), [])
    }

    /// A photo that appears whole needs the AirDrop mark, which can come a moment later.
    func testAPhotoThatAppearsWholeWaitsForTheMark() throws {
        let downloads = try folder()
        var marked = false
        var watch = AirDropWatcher(folder: downloads, deliveredByAirDrop: { _ in marked })
        let start = Date()
        try write("IMG_1.jpg", in: downloads)
        XCTAssertEqual(watch.scan(now: start), [])
        XCTAssertEqual(watch.scan(now: start + 2), [], "complete but not marked yet: looked at again")
        marked = true
        XCTAssertEqual(watch.scan(now: start + 4).map(\.lastPathComponent), ["IMG_1.jpg"])
    }

    func testAPhotoNeverMarkedIsLeftAloneAfterTheWait() throws {
        let downloads = try folder()
        var watch = watcher(downloads)
        let start = Date()
        try write("browser.jpg", in: downloads)
        XCTAssertEqual(watch.scan(now: start), [])
        XCTAssertEqual(watch.scan(now: start + 2), [])
        XCTAssertEqual(watch.scan(now: start + AirDropWatcher.markWait), [], "left alone, never handed over")
        XCTAssertEqual(watch.seenCount, 1)
    }

    func testPhotosReceivedTogetherInAFolderAreFound() throws {
        let downloads = try folder()
        var watch = watcher(downloads)
        let group = downloads.appendingPathComponent("AirDrop items", isDirectory: true)
        try FileManager.default.createDirectory(at: group, withIntermediateDirectories: true)
        try write("air-2.jpg", in: group)
        try write("air-1.jpg", in: group)
        _ = watch.scan()
        XCTAssertEqual(watch.scan().map(\.lastPathComponent), ["air-1.jpg", "air-2.jpg"])
    }

    func testTheQuarantineAgentTellsAirDropFromOtherDownloads() {
        XCTAssertTrue(AirDropWatcher.isFromAirDrop(quarantine: "0081;6571a3c2;sharingd;3F2504E0-4F89-11D3-9A0C-0305E82C3301"))
        XCTAssertTrue(AirDropWatcher.isFromAirDrop(quarantine: "0082;6571a3c2;AirDrop;"))
        XCTAssertFalse(AirDropWatcher.isFromAirDrop(quarantine: "0083;6571a3c2;Safari;3F2504E0-4F89-11D3-9A0C-0305E82C3301"))
        XCTAssertFalse(AirDropWatcher.isFromAirDrop(quarantine: "0083;6571a3c2"))
        XCTAssertFalse(AirDropWatcher.isFromAirDrop(quarantine: nil))
    }

    func testAFileWithoutQuarantineIsNotFromAirDrop() throws {
        let file = try write("IMG_3.jpg", in: try folder())
        XCTAssertNil(AirDropWatcher.quarantine(of: file))
        XCTAssertFalse(AirDropWatcher.isFromAirDrop(file))
    }

    func testTheOptionIsRememberedAndCanBeTurnedOff() throws {
        let suite = "selphy-airdrop-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        addTeardownBlock { defaults.removePersistentDomain(forName: suite) }
        let downloads = try folder()
        let settings = AppSettings(defaults: defaults)
        XCTAssertNil(settings.airDropFolderBookmark, "off by default")
        XCTAssertNil(try settings.airDropFolder())
        try settings.chooseAirDropFolder(at: downloads)
        XCTAssertEqual(settings.airDropFolderChanges, 1)
        XCTAssertEqual(try settings.airDropFolder()?.standardizedFileURL.resolvingSymlinksInPath(),
                       downloads.standardizedFileURL.resolvingSymlinksInPath())
        _ = try settings.airDropFolder()
        XCTAssertEqual(settings.airDropFolderChanges, 1, "opening the folder (and renewing its bookmark) does not restart the watch")
        XCTAssertNotNil(AppSettings(defaults: defaults).airDropFolderBookmark, "remembered")
        settings.clearAirDropFolder()
        XCTAssertEqual(settings.airDropFolderChanges, 2)
        XCTAssertNil(settings.airDropFolderBookmark)
        XCTAssertNil(AppSettings(defaults: defaults).airDropFolderBookmark)
    }
}
