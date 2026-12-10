import Accelerate
import CoreGraphics
import Foundation

/// The picture as the printer receives it: one 8-bit sRGB pixel per printer dot.
///
/// The SELPHY CP1500 reports (AirPrint, IPP printer attributes) a single resolution, 300 dpi, and
/// takes 8-bit sRGB raster only. macOS turns the print job into that raster; if the picture's
/// pixels do not fall on the printer's dots, the system resamples it with its own filter. So the
/// app hands over a picture already at the printer's resolution, placed on whole dots from the
/// top-left corner of the sheet: the system then copies it dot for dot.
/// - A picture that already has the size of the printable area (the corrected copies of the
///   chart and the validation sheets, 1181 x 1748 for the borderless Postcard) is sent unchanged.
/// - Any other size is resampled here, once, with Lanczos in linear light.
/// - A landscape picture on a portrait sheet is turned a quarter turn (losslessly) instead of
///   asking the print system to rotate the page.
enum PrintRaster {
    static let dpi: CGFloat = 300
    static let pixelsPerPoint: CGFloat = dpi / 72

    /// The borderless Postcard (100 x 148 mm) in printer dots, portrait.
    static let postcardWidth = 1181, postcardHeight = 1748

    /// 8-bit RGBX pixels (the fourth byte is unused, always 255), rows from the top.
    struct Bitmap: Equatable, Sendable {
        var width: Int
        var height: Int
        var pixels: [UInt8]

        init(width: Int, height: Int, pixels: [UInt8]) {
            precondition(pixels.count == width * height * 4)
            self.width = width
            self.height = height
            self.pixels = pixels
        }

        /// A white bitmap (white is no ink on the SELPHY).
        init(white width: Int, _ height: Int) {
            self.init(width: width, height: height, pixels: [UInt8](repeating: 255, count: width * height * 4))
        }

        var isLandscape: Bool { width > height }

        /// Copies `picture` with its top-left corner at (x, y); what falls outside is cut off.
        mutating func paste(_ picture: Bitmap, x offsetX: Int, y offsetY: Int) {
            let firstX = max(0, offsetX), lastX = min(width, offsetX + picture.width)
            let firstY = max(0, offsetY), lastY = min(height, offsetY + picture.height)
            guard firstX < lastX, firstY < lastY else { return }
            let rowBytes = (lastX - firstX) * 4
            let sheetWidth = self.width
            picture.pixels.withUnsafeBufferPointer { src in
                pixels.withUnsafeMutableBufferPointer { dst in
                    for y in firstY..<lastY {
                        let s = ((y - offsetY) * picture.width + (firstX - offsetX)) * 4
                        let d = (y * sheetWidth + firstX) * 4
                        UnsafeMutableRawPointer(dst.baseAddress! + d).copyMemory(from: src.baseAddress! + s, byteCount: rowBytes)
                    }
                }
            }
        }
    }

    /// A rectangle of whole printer dots, from the top-left corner of the sheet.
    struct PixelRect: Equatable, Sendable {
        var x: Int, y: Int, width: Int, height: Int
    }

    /// The colour space the print raster is tagged with: the profile macOS itself uses for an
    /// AirPrint colour printer (the queue's PPD names "/System/Library/ColorSync/Profiles/sRGB
    /// Profile.icc"), so that no conversion happens on the way; the system sRGB if it cannot be read.
    static let outputSpace: CGColorSpace = {
        let url = URL(fileURLWithPath: "/System/Library/ColorSync/Profiles/sRGB Profile.icc")
        if let data = try? Data(contentsOf: url), let space = CGColorSpace(iccData: data as CFData) { return space }
        return CGColorSpace(name: CGColorSpace.sRGB)!
    }()

    /// Whether `space` holds sRGB values (by name, or the same ICC data as one of the sRGB profiles).
    static func isSRGB(_ space: CGColorSpace?) -> Bool {
        guard let space else { return false }
        if space.name == CGColorSpace.sRGB { return true }
        guard let data = space.copyICCData() as Data? else { return false }
        return data == (outputSpace.copyICCData() as Data?)
            || data == (CGColorSpace(name: CGColorSpace.sRGB)?.copyICCData() as Data?)
    }

    // MARK: Geometry

    /// The printable area of the sheet in whole dots: the imageable area (points, origin at the
    /// bottom-left, as NSPrintInfo gives it) shrunk to the dots it fully covers.
    static func printableArea(paper: CGSize, imageable: CGRect) -> PixelRect {
        let tolerance: CGFloat = 0.01
        let left = Int((imageable.minX * pixelsPerPoint - tolerance).rounded(.up))
        let right = Int((imageable.maxX * pixelsPerPoint + tolerance).rounded(.down))
        let top = Int(((paper.height - imageable.maxY) * pixelsPerPoint - tolerance).rounded(.up))
        let bottom = Int(((paper.height - imageable.minY) * pixelsPerPoint + tolerance).rounded(.down))
        return PixelRect(x: max(0, left), y: max(0, top), width: max(1, right - max(0, left)), height: max(1, bottom - max(0, top)))
    }

    /// Where `area` lies on a sheet of `paper` points, in points with the origin at the bottom-left.
    static func pointRect(of area: PixelRect, paper: CGSize) -> CGRect {
        let k = 1 / pixelsPerPoint
        return CGRect(x: CGFloat(area.x) * k, y: paper.height - CGFloat(area.y + area.height) * k,
                      width: CGFloat(area.width) * k, height: CGFloat(area.height) * k)
    }

    /// The size of the picture once placed in an area (after the quarter turn, if any).
    static func placedSize(width: Int, height: Int, area: PixelRect, fit: PrintFit) -> (width: Int, height: Int) {
        let scaleX = Double(area.width) / Double(width)
        let scaleY = Double(area.height) / Double(height)
        let scale = fit == .fit ? min(scaleX, scaleY) : max(scaleX, scaleY)
        var w = max(1, Int((Double(width) * scale).rounded()))
        var h = max(1, Int((Double(height) * scale).rounded()))
        if fit == .fit { w = min(w, area.width); h = min(h, area.height) } else { w = max(w, area.width); h = max(h, area.height) }
        return (w, h)
    }

    /// Whether the picture is turned a quarter turn to lie like the area.
    static func needsTurn(width: Int, height: Int, area: PixelRect) -> Bool {
        width != height && area.width != area.height && (width > height) != (area.width > area.height)
    }

    // MARK: Pixels

    /// The picture as 8-bit sRGB values. A picture already holding sRGB values is read without any
    /// colour conversion; any other is converted to sRGB by ColorSync.
    static func bitmap(from image: CGImage) throws -> Bitmap {
        let width = image.width, height = image.height
        var pixels = [UInt8](repeating: 255, count: width * height * 4)
        let drawn: Bool = pixels.withUnsafeMutableBytes { raw in
            guard let context = CGContext(
                data: raw.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: outputSpace, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)
            else { return false }
            context.interpolationQuality = .none
            context.setBlendMode(.copy)
            let source = isSRGB(image.colorSpace) ? (image.copy(colorSpace: outputSpace) ?? image) : image
            context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { throw ColorCorrectionService.CorrectionError.bitmapContext }
        for index in stride(from: 3, to: pixels.count, by: 4) { pixels[index] = 255 }
        return Bitmap(width: width, height: height, pixels: pixels)
    }

    static func image(from bitmap: Bitmap, space: CGColorSpace = outputSpace) throws -> CGImage {
        guard let provider = CGDataProvider(data: Data(bitmap.pixels) as CFData),
              let image = CGImage(
                width: bitmap.width, height: bitmap.height, bitsPerComponent: 8, bitsPerPixel: 32,
                bytesPerRow: bitmap.width * 4, space: space,
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue),
                provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
        else { throw ColorCorrectionService.CorrectionError.bitmapContext }
        return image
    }

    /// A quarter turn counter-clockwise: the top of the picture goes to the left edge.
    static func turned(_ bitmap: Bitmap) -> Bitmap {
        let w = bitmap.width, h = bitmap.height
        var out = [UInt8](repeating: 255, count: w * h * 4)
        bitmap.pixels.withUnsafeBufferPointer { src in
            out.withUnsafeMutableBufferPointer { dst in
                for y in 0..<h {
                    for x in 0..<w {
                        // (x, y) goes to (y, w - 1 - x) on the turned picture, which is h wide.
                        let s = (y * w + x) * 4, d = ((w - 1 - x) * h + y) * 4
                        dst[d] = src[s]; dst[d + 1] = src[s + 1]; dst[d + 2] = src[s + 2]
                    }
                }
            }
        }
        return Bitmap(width: h, height: w, pixels: out)
    }

    private static let toLinear: [Float] = (0..<256).map { value in
        let c = Float(value) / 255
        return c <= 0.04045 ? c / 12.92 : powf((c + 0.055) / 1.055, 2.4)
    }

    private static func toSRGB8(_ linear: Float) -> UInt8 {
        let c = min(max(linear, 0), 1)
        let encoded = c <= 0.0031308 ? c * 12.92 : 1.055 * powf(c, 1 / 2.4) - 0.055
        return UInt8((encoded * 255).rounded())
    }

    /// Resamples to `width` x `height` with Lanczos (vImage high-quality resampling) in linear
    /// light, one channel at a time to keep the memory of a large photo low.
    static func resampled(_ bitmap: Bitmap, width: Int, height: Int) throws -> Bitmap {
        if bitmap.width == width && bitmap.height == height { return bitmap }
        let sourceCount = bitmap.width * bitmap.height
        let targetCount = width * height
        var out = [UInt8](repeating: 255, count: targetCount * 4)
        var plane = [Float](repeating: 0, count: sourceCount)
        var scaled = [Float](repeating: 0, count: targetCount)
        let table = Self.toLinear
        for channel in 0..<3 {
            bitmap.pixels.withUnsafeBufferPointer { src in
                table.withUnsafeBufferPointer { lut in
                    plane.withUnsafeMutableBufferPointer { dst in
                        for index in 0..<sourceCount { dst[index] = lut[Int(src[index * 4 + channel])] }
                    }
                }
            }
            let status: vImage_Error = plane.withUnsafeMutableBytes { planeBytes in
                scaled.withUnsafeMutableBytes { scaledBytes in
                    var source = vImage_Buffer(data: planeBytes.baseAddress, height: vImagePixelCount(bitmap.height),
                                               width: vImagePixelCount(bitmap.width), rowBytes: bitmap.width * 4)
                    var target = vImage_Buffer(data: scaledBytes.baseAddress, height: vImagePixelCount(height),
                                               width: vImagePixelCount(width), rowBytes: width * 4)
                    return vImageScale_PlanarF(&source, &target, nil, vImage_Flags(kvImageHighQualityResampling))
                }
            }
            guard status == kvImageNoError else { throw ColorCorrectionService.CorrectionError.bitmapContext }
            scaled.withUnsafeBufferPointer { src in
                out.withUnsafeMutableBufferPointer { dst in
                    for index in 0..<targetCount { dst[index * 4 + channel] = toSRGB8(src[index]) }
                }
            }
        }
        return Bitmap(width: width, height: height, pixels: out)
    }

    /// The printable area filled with the picture: turned if it lies the other way, resampled to
    /// the placed size only if that differs from its own, on whole dots; white elsewhere. Centred,
    /// or with `.fill` where `position` (on the photo's own axes) puts the crop.
    static func render(_ source: Bitmap, area: PixelRect, fit: PrintFit, position: CropPosition = .centre) throws -> Bitmap {
        let turn = needsTurn(width: source.width, height: source.height, area: area)
        let picture = turn ? turned(source) : source
        let size = placedSize(width: picture.width, height: picture.height, area: area, fit: fit)
        let placed = try resampled(picture, width: size.width, height: size.height)
        var sheet = Bitmap(white: area.width, area.height)
        let p = fit == .fill ? (turn ? position.turned : position) : .centre
        // A negative offset (fill) crops the overflow.
        sheet.paste(placed, x: CropPosition.offset(area: area.width, placed: placed.width, fraction: p.x),
                    y: CropPosition.offset(area: area.height, placed: placed.height, fraction: p.y))
        return sheet
    }

    // MARK: Several photos per sheet

    /// The white border between the photos of a sheet and around them: 2 mm (24 dots). Around
    /// them too, because a borderless print loses a little of each edge.
    static let sheetGap = 24

    /// The parts of the printable area (relative to its top-left corner) the photos go into:
    /// the whole area for one photo; for two, the area split across its long side; for four, two
    /// by two. The parts are equal and centred; what does not divide evenly stays white.
    static func cells(for layout: SheetLayout, width: Int, height: Int, gap: Int = sheetGap) -> [PixelRect] {
        switch layout {
        case .one:
            return [PixelRect(x: 0, y: 0, width: width, height: height)]
        case .two:
            if height >= width {
                let cellWidth = width - 2 * gap, cellHeight = (height - 3 * gap) / 2
                let x = (width - cellWidth) / 2, y = (height - (2 * cellHeight + gap)) / 2
                return [PixelRect(x: x, y: y, width: cellWidth, height: cellHeight),
                        PixelRect(x: x, y: y + cellHeight + gap, width: cellWidth, height: cellHeight)]
            } else {
                let cellWidth = (width - 3 * gap) / 2, cellHeight = height - 2 * gap
                let x = (width - (2 * cellWidth + gap)) / 2, y = (height - cellHeight) / 2
                return [PixelRect(x: x, y: y, width: cellWidth, height: cellHeight),
                        PixelRect(x: x + cellWidth + gap, y: y, width: cellWidth, height: cellHeight)]
            }
        case .four:
            let cellWidth = (width - 3 * gap) / 2, cellHeight = (height - 3 * gap) / 2
            let x = (width - (2 * cellWidth + gap)) / 2, y = (height - (2 * cellHeight + gap)) / 2
            return [PixelRect(x: x, y: y, width: cellWidth, height: cellHeight),
                    PixelRect(x: x + cellWidth + gap, y: y, width: cellWidth, height: cellHeight),
                    PixelRect(x: x, y: y + cellHeight + gap, width: cellWidth, height: cellHeight),
                    PixelRect(x: x + cellWidth + gap, y: y + cellHeight + gap, width: cellWidth, height: cellHeight)]
        }
    }

    /// A sheet of several photos, in list order: each turned to lie like its part if needed, scaled
    /// whole into it (never cropped, never stretched: one side fills the part, the other keeps the
    /// photo's proportions), centred; white everywhere else. A sheet with fewer photos than parts
    /// leaves the remaining parts white.
    static func renderSheet(_ sources: [Bitmap], layout: SheetLayout, area: PixelRect) throws -> Bitmap {
        try renderSheet(places: sources.map { Optional($0) }, layout: layout, area: area)
    }

    /// The same with the photo of each place given (nil: the place stays white).
    static func renderSheet(places sources: [Bitmap?], layout: SheetLayout, area: PixelRect) throws -> Bitmap {
        var sheet = Bitmap(white: area.width, area.height)
        for (place, cell) in zip(sources, cells(for: layout, width: area.width, height: area.height)) {
            guard let source = place else { continue }
            let picture = needsTurn(width: source.width, height: source.height, area: cell) ? turned(source) : source
            let size = placedSize(width: picture.width, height: picture.height, area: cell, fit: .fit)
            let placed = try resampled(picture, width: size.width, height: size.height)
            sheet.paste(placed, x: cell.x + (cell.width - placed.width) / 2, y: cell.y + (cell.height - placed.height) / 2)
        }
        return sheet
    }
}
