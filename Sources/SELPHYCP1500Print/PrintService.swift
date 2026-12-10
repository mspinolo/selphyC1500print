import AppKit
import ImageIO

/// How the image is placed on the sheet.
enum PrintFit: String, CaseIterable, Identifiable, Sendable {
    case fit    // the whole image, possibly with white margins
    case fill   // covers the whole sheet, the overflow is cropped

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fit: tr("Fit the whole image")
        case .fill: tr("Fill the paper (crops the edges)")
        }
    }
}

/// With *Fill the paper*, which part of the photo stays on the sheet when its proportions differ
/// from the paper's (owner request, 1.1): for each of the photo's own axes, 0 keeps its left (top)
/// edge, 1 its right (bottom) edge, 0.5 the middle (the default). Only the crop moves: the photo
/// keeps its size and proportions, and the sheet is still filled. Ignored with *Fit*.
struct CropPosition: Equatable, Hashable, Sendable {
    var x: Double
    var y: Double

    static let centre = CropPosition(x: 0.5, y: 0.5)

    init(x: Double, y: Double) {
        self.x = min(1, max(0, x.isFinite ? x : 0.5))
        self.y = min(1, max(0, y.isFinite ? y : 0.5))
    }

    /// The same position on the photo turned a quarter turn counter-clockwise (PrintRaster.turned:
    /// its top goes to the left, its left to the bottom).
    var turned: CropPosition { CropPosition(x: y, y: 1 - x) }

    /// The offset of a picture of `placed` length in a place of `area` length (negative when it
    /// overflows); the middle is placed as before positions existed, to the dot.
    static func offset(area: Int, placed: Int, fraction: Double) -> Int {
        fraction == 0.5 ? (area - placed) / 2 : Int((Double(area - placed) * fraction).rounded())
    }
}

/// How many photos go on one sheet. Each photo keeps its proportions: it is scaled to fit its
/// part of the sheet (turned a quarter turn if it lies the other way), never cropped or
/// stretched; what is left of its part stays white.
enum SheetLayout: Int, CaseIterable, Identifiable, Sendable {
    case one = 1, two = 2, four = 4

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .one: tr("1 photo per sheet")
        case .two: tr("2 photos per sheet")
        case .four: tr("4 photos per sheet")
        }
    }
}

enum PrintLayout {
    /// The rectangle, inside `bounds`, the image is drawn into (it may overflow for `.fill`, by
    /// the crop `position`; with `.fit` it is always centred). Top-left origin, as on screen.
    static func imageRect(imageSize: CGSize, in bounds: CGRect, fit: PrintFit, position: CropPosition = .centre) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0, bounds.width > 0, bounds.height > 0 else { return bounds }
        let scaleX = bounds.width / imageSize.width
        let scaleY = bounds.height / imageSize.height
        let scale = fit == .fit ? min(scaleX, scaleY) : max(scaleX, scaleY)
        let width = imageSize.width * scale
        let height = imageSize.height * scale
        let p = fit == .fill ? position : .centre
        return CGRect(x: bounds.minX + (bounds.width - width) * p.x, y: bounds.minY + (bounds.height - height) * p.y,
                      width: width, height: height)
    }
}

/// The printer and paper used for printing, remembered between launches.
struct PrintChoice: Equatable, Sendable {
    var printer: String
    var paper: String
}

/// Which printer and paper are proposed in the print dialog.
@MainActor
enum PrinterSetup {
    /// The SELPHY's borderless Postcard (100 x 148 mm), as its AirPrint description names it.
    nonisolated static let borderlessPostcard = "Postcard.Fullbleed"

    /// A paper as the print dialog names it: the Postcard sizes in words, any other as macOS reports it.
    nonisolated static func paperTitle(_ paper: String) -> String {
        switch paper {
        case borderlessPostcard: tr("Postcard (borderless)")
        case "Postcard": tr("Postcard (with border)")
        case "": tr("unknown paper")
        default: paper
        }
    }

    nonisolated static func isSELPHY(_ name: String) -> Bool {
        let lower = name.lowercased()
        return lower.contains("selphy") || lower.contains("cp1500")
    }

    /// The remembered printer if it is still set up, else the first SELPHY; nil leaves the system's choice.
    nonisolated static func printer(remembered: String, available: [String]) -> String? {
        if !remembered.isEmpty, available.contains(remembered) { return remembered }
        return available.first { isSELPHY($0) }
    }

    /// The paper to propose: the remembered one on the remembered printer, else the borderless
    /// Postcard on a SELPHY.
    nonisolated static func paper(for printer: String, remembered: PrintChoice) -> String? {
        if printer == remembered.printer, !remembered.paper.isEmpty { return remembered.paper }
        return isSELPHY(printer) ? borderlessPostcard : nil
    }

    /// Selects the printer and paper in `info`; what the system does not accept stays as it was.
    static func apply(_ choice: PrintChoice, to info: NSPrintInfo) {
        guard let printerName = printer(remembered: choice.printer, available: NSPrinter.printerNames),
              let printer = NSPrinter(name: printerName) else { return }
        info.printer = printer
        if let paper = paper(for: printerName, remembered: choice) {
            info.paperName = NSPrinter.PaperName(rawValue: paper)
        }
        PrintService.removeMargins(info)
    }

    /// What `info` now holds, to be remembered.
    static func choice(in info: NSPrintInfo) -> PrintChoice {
        PrintChoice(printer: info.printer.name, paper: info.paperName?.rawValue ?? "")
    }
}

/// Draws one image on one page. The picture is first made into the printer's own raster
/// (PrintRaster): at 300 dpi, on whole printer dots from the top-left corner of the sheet, in the
/// sRGB profile macOS uses for the SELPHY. The print system then has nothing left to resample or
/// convert. No colour adjustment is made: a corrected copy holds the values the printer must get.
final class PrintImageView: NSView {
    /// The photos of the sheet, place by place (one, or up to the layout's count; nil: an empty place).
    let places: [CGImage?]
    let layout: SheetLayout
    let fit: PrintFit
    /// Which part of a single photo stays on the sheet with `.fill`.
    let position: CropPosition
    /// The photos of the sheet, without the empty places.
    var images: [CGImage] { places.compactMap { $0 } }
    var image: CGImage { images[0] }
    /// The raster made for the current sheet, and the sheet it was made for.
    private(set) var raster: (bitmap: PrintRaster.Bitmap, image: CGImage, area: PrintRaster.PixelRect, paper: CGSize)?
    /// The last error while making the raster (shown by the print service).
    private(set) var rasterError: Error?

    convenience init(image: CGImage, fit: PrintFit, size: CGSize) {
        self.init(images: [image], layout: .one, fit: fit, size: size)
    }

    /// `fit` applies to a sheet of one photo; several photos are always fitted whole.
    convenience init(images: [CGImage], layout: SheetLayout, fit: PrintFit, size: CGSize) {
        self.init(places: images, layout: layout, fit: fit, size: size)
    }

    init(places: [CGImage?], layout: SheetLayout, fit: PrintFit, size: CGSize, position: CropPosition = .centre) {
        precondition(places.contains { $0 != nil })
        self.places = places
        self.layout = layout
        self.fit = fit
        self.position = position
        super.init(frame: CGRect(origin: .zero, size: size))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not supported") }

    override var isFlipped: Bool { false }

    /// The sheet this view prints on: the paper and imageable area of the running operation, or
    /// the view's own bounds (whole sheet printable) outside one.
    private var sheet: (paper: CGSize, imageable: CGRect) {
        if let info = NSPrintOperation.current?.printInfo, info.paperSize.width > 0, info.paperSize.height > 0 {
            return (info.paperSize, info.imageablePageBounds)
        }
        return (bounds.size, bounds)
    }

    /// Makes the raster for a sheet (again only if the sheet changed).
    @discardableResult
    func prepareRaster(paper: CGSize, imageable: CGRect) -> Bool {
        let area = PrintRaster.printableArea(paper: paper, imageable: imageable)
        if let raster, raster.area == area, raster.paper == paper { return true }
        do {
            let bitmap = layout == .one
                ? try PrintRaster.render(try PrintRaster.bitmap(from: image), area: area, fit: fit, position: position)
                : try PrintRaster.renderSheet(places: places.map { try $0.map(PrintRaster.bitmap(from:)) }, layout: layout, area: area)
            raster = (bitmap, try PrintRaster.image(from: bitmap), area, paper)
            rasterError = nil
            return true
        } catch {
            raster = nil
            rasterError = error
            return false
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        let sheet = self.sheet
        guard prepareRaster(paper: sheet.paper, imageable: sheet.imageable), let raster else { return }
        context.saveGState()
        // Dot for dot: no interpolation, the raster's pixels are the printer's dots.
        context.interpolationQuality = .none
        context.draw(raster.image, in: PrintRaster.pointRect(of: raster.area, paper: sheet.paper))
        context.restoreGState()
    }

    override func knowsPageRange(_ range: NSRangePointer) -> Bool {
        range.pointee = NSRange(location: 1, length: 1)
        return true
    }

    override func rectForPage(_ page: Int) -> NSRect { bounds }

    /// The paper and orientation are chosen in the print panel: the view covers the whole sheet
    /// chosen there, so that its coordinates are the sheet's.
    override func beginDocument() {
        if let info = NSPrintOperation.current?.printInfo {
            setFrameSize(info.paperSize)
            prepareRaster(paper: info.paperSize, imageable: info.imageablePageBounds)
        }
        super.beginDocument()
    }
}

@MainActor
final class PrintService {
    enum PrintError: LocalizedError {
        case unreadable(URL)
        case raster(URL, Error)
        case noPhotos

        var errorDescription: String? {
            switch self {
            case .noPhotos: return tr("The sheet has no photo.")
            case .unreadable(let url): return trf("Cannot open %@ for printing.", url.lastPathComponent)
            case .raster(let url, let error): return trf("Cannot prepare %@ for printing: %@", url.lastPathComponent, error.localizedDescription)
            }
        }
    }

    /// A sheet handed to the print system.
    struct SentSheet: Equatable, Sendable {
        /// The first photo of the sheet, and all of them.
        var file: URL
        var files: [URL] = []
        var title: String
        var printer: String
        var paper: String
        var sentAt: Date
    }

    enum Outcome {
        case sent([SentSheet])
        case cancelled(sent: [SentSheet])
        case failed(Error, sent: [SentSheet])

        var sent: [SentSheet] {
            switch self {
            case .sent(let sheets), .cancelled(let sheets), .failed(_, let sheets): sheets
            }
        }
    }

    /// Settings chosen in the panel are kept for the following sheets and the next print.
    private var printInfo = PrintService.defaultPrintInfo()
    private var configured = false
    private var runDelegate: RunDelegate?

    /// No margins and no scaling: the view covers the sheet exactly.
    static func removeMargins(_ info: NSPrintInfo) {
        info.topMargin = 0
        info.bottomMargin = 0
        info.leftMargin = 0
        info.rightMargin = 0
        info.isHorizontallyCentered = false
        info.isVerticallyCentered = false
        info.horizontalPagination = .clip
        info.verticalPagination = .clip
        info.scalingFactor = 1
        info.orientation = .portrait
    }

    static func defaultPrintInfo() -> NSPrintInfo {
        let info = (NSPrintInfo.shared.copy() as? NSPrintInfo) ?? NSPrintInfo()
        removeMargins(info)
        return info
    }

    static func loadImage(from url: URL) throws -> CGImage {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, PhotoFiles.primaryIndex(source), nil) else {
            throw PrintError.unreadable(url)
        }
        return image
    }

    /// The sheet is always portrait: a landscape picture is turned by the raster, not by the
    /// print system (PrintRaster).
    static func makeOperation(for url: URL, fit: PrintFit, printInfo: NSPrintInfo, showsPanel: Bool) throws -> NSPrintOperation {
        try makeOperation(for: [url], layout: .one, fit: fit, printInfo: printInfo, showsPanel: showsPanel)
    }

    /// One sheet: one photo, or up to `layout`'s count of photos side by side.
    static func makeOperation(for urls: [URL], layout: SheetLayout, fit: PrintFit, printInfo: NSPrintInfo,
                              showsPanel: Bool) throws -> NSPrintOperation {
        try makeOperation(places: urls.map { Optional($0) }, layout: layout, fit: fit, printInfo: printInfo, showsPanel: showsPanel)
    }

    /// One sheet with the photo of each place given (nil: the place stays white).
    static func makeOperation(places: [URL?], layout: SheetLayout, fit: PrintFit, printInfo: NSPrintInfo,
                              showsPanel: Bool, position: CropPosition = .centre) throws -> NSPrintOperation {
        let images = try places.map { try $0.map(loadImage(from:)) }
        let urls = places.compactMap { $0 }
        guard let url = urls.first else { throw PrintError.noPhotos }
        let info = (printInfo.copy() as? NSPrintInfo) ?? NSPrintInfo()
        removeMargins(info)
        let view = PrintImageView(places: images, layout: layout, fit: fit, size: info.paperSize, position: position)
        // Made now for the proposed sheet, so that a picture that cannot be prepared stops here
        // and not on a blank sheet; made again if another paper is chosen in the panel.
        guard view.prepareRaster(paper: info.paperSize, imageable: info.imageablePageBounds) else {
            throw PrintError.raster(url, view.rasterError ?? PrintError.unreadable(url))
        }
        let operation = NSPrintOperation(view: view, printInfo: info)
        let title = url.deletingPathExtension().lastPathComponent
        operation.jobTitle = urls.count > 1 ? "\(title) +\(urls.count - 1)" : title
        operation.showsPrintPanel = showsPanel
        operation.showsProgressPanel = true
        return operation
    }

    /// The printer the next print goes to unless changed in the panel (for the checks before printing).
    func proposedPrinter(remembered: PrintChoice) -> String {
        if !configured { configure(remembered) }
        return printInfo.printer.name
    }

    private func configure(_ remembered: PrintChoice) {
        PrinterSetup.apply(remembered, to: printInfo)
        configured = true
    }

    /// Prints the files one after the other. The panel is shown for the first sheet only (when
    /// `showsPanel`); the printer, paper and options chosen there are reused for the others and
    /// for the next print.
    func print(files: [URL], fit: PrintFit, layout: SheetLayout = .one, remembered: PrintChoice, showsPanel: Bool = true,
               positions: [URL: CropPosition] = [:], in window: NSWindow?) async -> Outcome {
        let sheets = stride(from: 0, to: files.count, by: layout.rawValue).map {
            files[$0..<min($0 + layout.rawValue, files.count)].map { Optional($0) }
        }
        return await print(sheets: sheets, fit: fit, layout: layout, remembered: remembered, showsPanel: showsPanel,
                           positions: positions, in: window)
    }

    /// Prints the sheets given place by place (nil: an empty place); sheets with no photo are skipped.
    /// `positions`: where the crop of a photo printed alone with `.fill` lies (by file; centred
    /// when absent).
    func print(sheets: [[URL?]], fit: PrintFit, layout: SheetLayout, remembered: PrintChoice, showsPanel: Bool = true,
               positions: [URL: CropPosition] = [:], in window: NSWindow?) async -> Outcome {
        if !configured { configure(remembered) }
        var sent: [SentSheet] = []
        for (index, places) in sheets.filter({ $0.contains { $0 != nil } }).enumerated() {
            let group = places.compactMap { $0 }
            let url = group[0]
            let operation: NSPrintOperation
            do {
                operation = try Self.makeOperation(places: places, layout: layout, fit: fit, printInfo: printInfo,
                                                   showsPanel: showsPanel && index == 0, position: positions[url] ?? .centre)
            } catch {
                return .failed(error, sent: sent)
            }
            let start = Date()
            let succeeded = await run(operation, in: window)
            if let view = operation.view as? PrintImageView, let error = view.rasterError {
                return .failed(PrintError.raster(url, error), sent: sent)
            }
            guard succeeded else { return .cancelled(sent: sent) }
            printInfo = operation.printInfo
            Self.removeMargins(printInfo)
            let choice = PrinterSetup.choice(in: operation.printInfo)
            sent.append(SentSheet(file: url, files: group, title: operation.jobTitle ?? url.deletingPathExtension().lastPathComponent,
                                  printer: choice.printer, paper: choice.paper, sentAt: start))
        }
        return .sent(sent)
    }

    private func run(_ operation: NSPrintOperation, in window: NSWindow?) async -> Bool {
        guard let window else { return operation.run() }
        return await withCheckedContinuation { continuation in
            let delegate = RunDelegate { success in continuation.resume(returning: success) }
            runDelegate = delegate
            operation.runModal(
                for: window, delegate: delegate,
                didRun: #selector(RunDelegate.printOperationDidRun(_:success:contextInfo:)),
                contextInfo: nil)
        }
    }

    @MainActor
    final class RunDelegate: NSObject {
        private let completion: (Bool) -> Void

        init(completion: @escaping (Bool) -> Void) {
            self.completion = completion
        }

        @objc func printOperationDidRun(_ operation: NSPrintOperation, success: Bool, contextInfo: UnsafeMutableRawPointer?) {
            completion(success)
        }
    }
}
