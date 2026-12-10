import XCTest
@testable import SELPHYCP1500Print

/// *Fill the paper* with the crop moved (1.1, owner request): the photo keeps its size and
/// proportions and still fills the sheet; only which part is cut off changes, on the printed
/// raster as in the preview.
final class CropPositionTests: XCTestCase {
    /// A picture whose red value is its column number: the column on the sheet says what was cut.
    private func columns(_ width: Int, _ height: Int) -> PrintRaster.Bitmap {
        var pixels: [UInt8] = []
        for _ in 0..<height { for x in 0..<width { pixels += [UInt8(x), 0, 0, 255] } }
        return PrintRaster.Bitmap(width: width, height: height, pixels: pixels)
    }

    private func red(_ bitmap: PrintRaster.Bitmap, _ x: Int, _ y: Int) -> UInt8 {
        bitmap.pixels[(y * bitmap.width + x) * 4]
    }

    private let square = PrintRaster.PixelRect(x: 0, y: 0, width: 10, height: 10)

    func testTheMiddleIsPlacedExactlyAsBefore() throws {
        let photo = columns(40, 10)
        let before = try PrintRaster.render(photo, area: square, fit: .fill)
        XCTAssertEqual(try PrintRaster.render(photo, area: square, fit: .fill, position: .centre), before)
        XCTAssertEqual(red(before, 0, 0), 15)
    }

    func testTheCropFollowsThePositionAndTheSheetStaysFull() throws {
        let photo = columns(40, 10)
        let left = try PrintRaster.render(photo, area: square, fit: .fill, position: CropPosition(x: 0, y: 0.5))
        let right = try PrintRaster.render(photo, area: square, fit: .fill, position: CropPosition(x: 1, y: 0.5))
        XCTAssertEqual((0..<10).map { red(left, $0, 5) }, (0..<10).map(UInt8.init), "the left edge kept, at full size")
        XCTAssertEqual((0..<10).map { red(right, $0, 5) }, (30..<40).map(UInt8.init), "the right edge kept")
        XCTAssertEqual(red(try PrintRaster.render(photo, area: square, fit: .fill, position: CropPosition(x: 0.25, y: 0.5)), 0, 0), 8)
    }

    func testFitIgnoresThePosition() throws {
        let photo = columns(40, 10)
        XCTAssertEqual(try PrintRaster.render(photo, area: square, fit: .fit, position: CropPosition(x: 0, y: 0)),
                       try PrintRaster.render(photo, area: square, fit: .fit))
    }

    /// A landscape photo on the portrait sheet is turned counter-clockwise: its left edge goes to
    /// the bottom. Keeping its left edge keeps the bottom of the sheet.
    func testATurnedPhotoKeepsThePartChosenOnThePhoto() throws {
        let photo = columns(40, 20)
        let area = PrintRaster.PixelRect(x: 0, y: 0, width: 20, height: 30)
        let centre = try PrintRaster.render(photo, area: area, fit: .fill)
        let leftKept = try PrintRaster.render(photo, area: area, fit: .fill, position: CropPosition(x: 0, y: 0.5))
        let rightKept = try PrintRaster.render(photo, area: area, fit: .fill, position: CropPosition(x: 1, y: 0.5))
        XCTAssertEqual(red(centre, 0, 29), 5)
        XCTAssertEqual(red(leftKept, 0, 29), 0, "the photo's left edge at the bottom of the sheet")
        XCTAssertEqual(red(rightKept, 0, 0), 39, "the photo's right edge at the top of the sheet")
        XCTAssertEqual(CropPosition(x: 0, y: 0.5).turned, CropPosition(x: 0.5, y: 1))
    }

    func testThePreviewPlacesThePhotoTheSameWay() {
        let sheet = CGRect(x: 0, y: 0, width: 100, height: 100)
        let size = CGSize(width: 400, height: 100)
        XCTAssertEqual(PrintLayout.imageRect(imageSize: size, in: sheet, fit: .fill).minX, -150)
        XCTAssertEqual(PrintLayout.imageRect(imageSize: size, in: sheet, fit: .fill, position: CropPosition(x: 0, y: 0.5)).minX, 0)
        XCTAssertEqual(PrintLayout.imageRect(imageSize: size, in: sheet, fit: .fill, position: CropPosition(x: 1, y: 0.5)).maxX, 100)
        XCTAssertEqual(PrintLayout.imageRect(imageSize: size, in: sheet, fit: .fit, position: CropPosition(x: 0, y: 0)).midY, 50)
    }

    func testDraggingMovesThePhotoWithThePointerWithinItsEdges() {
        let overflow = CGSize(width: 300, height: 0)
        // Dragged right by 150 points: the photo moves right, so more of its left edge shows.
        XCTAssertEqual(PostcardLayoutView.dragged(.centre, by: CGSize(width: 150, height: 40), overflow: overflow),
                       CropPosition(x: 0, y: 0.5), "no vertical overflow: only the horizontal crop moves")
        XCTAssertEqual(PostcardLayoutView.dragged(.centre, by: CGSize(width: -1000, height: 0), overflow: overflow).x, 1,
                       "never past the photo's edge")
        XCTAssertEqual(CropPosition(x: .nan, y: 7).y, 1)
        XCTAssertEqual(CropPosition(x: .nan, y: 7).x, 0.5)
    }
}
