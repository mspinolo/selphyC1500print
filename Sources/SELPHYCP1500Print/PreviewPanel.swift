import SwiftUI
import AppKit

/// Soft-proof preview of the selected photo: original, expected print without correction and
/// expected print with correction, a before/after slider and analysis overlays (deviation map
/// with an adjustable scale, shadows the printer cannot reproduce, colours outside its gamut,
/// Postcard layout). A model-based simulation from the printer profile, not a print proof.
struct PreviewPanel: View {
    @Environment(AppSettings.self) private var settings
    let photo: URL?
    let hasPhotos: Bool
    /// Shared with the inspector, which shows the analysis of the photo on screen.
    var analysis: PreviewAnalysis? = nil
    /// Several photos per sheet: the arrangement shown (and changed) in the Postcard layout view.
    var sheets: Sheets? = nil
    /// Changes when the corrected copies have been generated: the preview then shows the Postcard layout.
    var showLayout: Int = 0
    /// With *Fill the paper*, where the crop of the photo on screen lies (dragged in the Postcard layout).
    var cropPosition: Binding<CropPosition>? = nil

    struct Sheets {
        let arrangement: SheetArrangement
        let photos: [URL]
        let change: (SheetArrangement) -> Void
        let select: (URL) -> Void
    }

    enum Mode: String, CaseIterable, Identifiable {
        case original, uncorrected, corrected, compare, heatMap, shadows, gamut, layout

        var id: String { rawValue }

        var title: String {
            switch self {
            case .original: tr("Original")
            case .uncorrected: tr("Without correction")
            case .corrected: tr("With correction")
            case .compare: tr("Compare")
            case .heatMap: tr("ΔE map")
            case .shadows: tr("Dark zones")
            case .gamut: tr("Out of gamut")
            case .layout: tr("Postcard layout")
            }
        }
    }

    enum Zoom: String, CaseIterable, Identifiable {
        case fit, x100, x200, x400

        var id: String { rawValue }

        var title: String {
            switch self {
            case .fit: tr("Fit")
            case .x100: "100%"
            case .x200: "200%"
            case .x400: "400%"
            }
        }

        /// Points per preview pixel; nil = fit the area.
        var factor: Double? {
            switch self {
            case .fit: nil
            case .x100: 1
            case .x200: 2
            case .x400: 4
            }
        }
    }

    @State private var mode: Mode = .compare
    @State private var zoom: Zoom = .fit
    @State private var preview: PreviewService.Preview?
    @State private var errorMessage: String?
    @State private var isRendering = false
    @State private var sliderFraction = 0.5
    @State private var deltaEScale = DeltaEScale.standard
    @State private var shadowMargin = 0.0
    @State private var gamutLoss = 8.0
    @State private var overlay: CGImage?
    /// Share of highlighted pixels in the Dark zones / Out of gamut views, computed with the overlay.
    @State private var overlayShare: Double?
    @State private var generation = 0
    /// The pointer readout lives in its own object, held without observing it: pointer moves then
    /// redraw only the readout line, not the whole panel (images, overlays, controls).
    @State private var pointer = PointerReadout()
    /// Keeps the decoded/corrected buffers and renderings between re-renders; shared with the
    /// full-screen view, which shows the same reduced preview at once while it computes the full size.
    private var session: PreviewSession { .shared }

    /// Everything that changes the result; used to re-render automatically.
    private struct RenderKey: Equatable {
        var photo: URL?
        var intent: RenderingIntent
        var bpc: Bool
        var paper: Bool
        var previewBPC: Bool
        var profile: Data?
    }

    /// Everything that changes the overlay image.
    private struct OverlayKey: Equatable {
        var mode: Mode
        var scale: DeltaEScale
        var margin: Double
        var gamutLoss: Double
        var generation: Int
    }

    private var currentPhoto: URL? { photo }

    private var renderKey: RenderKey {
        RenderKey(
            photo: currentPhoto,
            intent: settings.renderingIntent,
            bpc: settings.blackPointCompensation,
            paper: settings.simulatePaperWhite,
            previewBPC: settings.previewMonitorBlack,
            profile: settings.profileBookmark
        )
    }

    private var overlayKey: OverlayKey {
        OverlayKey(mode: mode, scale: deltaEScale, margin: shadowMargin, gamutLoss: gamutLoss, generation: generation)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !hasPhotos {
                placeholder(tr("Add a photo to see the preview."), symbol: "photo.on.rectangle.angled")
            } else if !settings.hasProfile {
                placeholder(tr("Choose the ICC profile to see the preview."), symbol: "doc.badge.gearshape")
            } else {
                controls
                previewArea
                canvasFooter
            }
        }
        .task(id: renderKey) { await render() }
        .onChange(of: overlayKey) { recomputeOverlay() }
        .onChange(of: photo) { pointer.reading = nil }
        .onChange(of: mode, initial: true) { analysis?.mode = mode }
        .onChange(of: showLayout) { mode = .layout }
    }

    /// Under the image: the colour under the pointer, and how to read the view on screen.
    private var canvasFooter: some View {
        VStack(alignment: .leading, spacing: Design.xxs) {
            readout
            if mode == .compare {
                Text(tr("Left: predicted print without correction. Right: with correction. Drag to move the divider."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let preview, preview.usedSRGBFallback {
                Label(tr("Monitor profile unusable: the preview uses sRGB."), systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
    }

    private func placeholder(_ text: String, symbol: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .accessibilityHidden(true)
                .font(.system(size: 40))
                .foregroundStyle(.tertiary)
            Text(text)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Controls

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Picker(tr("View"), selection: $mode) {
                    ForEach(Mode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.menu)
                // May get narrower (the menu truncates its title): the zoom control cannot, and
                // the window's columns keep their widths in every language.
                .frame(minWidth: 120, idealWidth: 200, maxWidth: 220)
                .layoutPriority(-1)
                Picker(tr("Zoom"), selection: $zoom) {
                    ForEach(Zoom.allCases) { zoom in
                        Text(zoom.title).tag(zoom)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .disabled(mode == .layout)
                .help(tr("Zoom of the preview image (100% = one preview pixel per point). Scroll to move around."))
                Spacer()
                if isRendering {
                    ProgressView().controlSize(.small)
                        .help(tr("Computing the preview…"))
                }
            }
            modeControls
        }
    }

    @ViewBuilder
    private var modeControls: some View {
        switch mode {
        case .heatMap:
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 10) {
                    Text(tr("ΔE scale: from")).font(.caption)
                    Slider(value: Binding(
                        get: { Double(deltaEScale.low) },
                        set: { deltaEScale.low = Float($0); deltaEScale = deltaEScale.clamped() }
                    ), in: 0...20, step: 0.5)
                    .frame(maxWidth: 180)
                    Text(String(format: "%.1f", deltaEScale.low)).font(.caption.monospacedDigit())
                    Text(tr("to")).font(.caption)
                    Slider(value: Binding(
                        get: { Double(deltaEScale.high) },
                        set: { deltaEScale.high = Float($0); deltaEScale = deltaEScale.clamped() }
                    ), in: 1...30, step: 0.5)
                    .frame(maxWidth: 180)
                    Text(String(format: "%.1f", deltaEScale.high)).font(.caption.monospacedDigit())
                    Button(tr("Reset")) { deltaEScale = .standard }
                        .controlSize(.small)
                        .disabled(deltaEScale == .standard)
                }
                HStack(spacing: 8) {
                    Text(String(format: "%.1f", deltaEScale.low)).font(.caption2.monospacedDigit())
                    HeatLegend(scale: deltaEScale)
                        .frame(width: 200, height: 10)
                    Text(String(format: "%.1f", deltaEScale.high)).font(.caption2.monospacedDigit())
                    Text(tr("ΔE00: transparent below the first value, red from the second."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        case .shadows:
            if let preview {
                let darkest = preview.stats.darkestToneL
                let share = overlayShare ?? 0
                HStack(spacing: 10) {
                    Text(tr("Margin above the darkest tone")).font(.caption)
                    Slider(value: $shadowMargin, in: 0...15, step: 0.5)
                        .frame(maxWidth: 180)
                    Text(String(format: "%.1f L*", shadowMargin)).font(.caption.monospacedDigit())
                    Text(trf("Highlighted: darker than L* %.0f, the darkest tone the printer reproduces: %.0f%% of pixels.", darkest + shadowMargin, share * 100))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        case .gamut:
            if preview != nil {
                let share = overlayShare ?? 0
                HStack(spacing: 10) {
                    Text(tr("Chroma lost above")).font(.caption)
                    Slider(value: $gamutLoss, in: 2...30, step: 1)
                        .frame(maxWidth: 180)
                    Text(String(format: "C* %.0f", gamutLoss)).font(.caption.monospacedDigit())
                    Text(trf("Highlighted: colours the print makes duller by more than this: %.0f%% of pixels.", share * 100))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        case .layout where settings.photosPerSheet != .one:
            HStack(spacing: 10) {
                Picker(tr("Photos per sheet"), selection: Bindable(settings).photosPerSheet) {
                    ForEach(SheetLayout.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                Text(tr("Every sheet as it will print, each photo whole in its place."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        case .layout:
            HStack(spacing: 10) {
                Picker(tr("Image placement"), selection: Bindable(settings).printFit) {
                    ForEach(PrintFit.allCases) { fit in
                        Text(fit.title).tag(fit)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                // Its own width: a narrower slot does not shrink a segmented control, it spills
                // out of it, over the text beside it and past the leading edge.
                .fixedSize()
                Text(settings.printFit == .fill && cropPosition != nil
                     ? tr("Drag the photo to choose which part stays on the sheet; the dimmed part is cut off.")
                     : tr("Shows the sheet as the print dialog would place the image; the dimmed part is cut off."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if settings.printFit == .fill, let cropPosition, cropPosition.wrappedValue != .centre {
                    Button(tr("Centre")) { cropPosition.wrappedValue = .centre }
                        .help(tr("Put the crop back in the middle of the photo."))
                }
            }
        default:
            EmptyView()
        }
    }

    // MARK: Image area

    @ViewBuilder
    private var previewArea: some View {
        ZStack {
            if let preview {
                if mode == .layout {
                    if settings.photosPerSheet != .one, let sheets {
                        SheetsLayoutView(arrangement: sheets.arrangement, layout: settings.photosPerSheet, listPhotos: sheets.photos,
                                         current: photo, onChange: sheets.change, select: sheets.select)
                    } else {
                        PostcardLayoutView(image: preview.corrected, fit: settings.printFit, layout: settings.photosPerSheet,
                                           position: cropPosition)
                    }
                } else {
                    ZoomContainer(
                        imageSize: CGSize(width: preview.original.width, height: preview.original.height),
                        factor: zoom.factor,
                        onHover: { point in updateReading(point, preview: preview) }
                    ) {
                        ZStack {
                            imageContent(for: preview)
                            // The colours selected in the Statistics window's gamut plots (the rest dimmed).
                            GamutMaskOverlay(
                                photo: photo,
                                aspect: CGFloat(preview.original.width) / CGFloat(max(1, preview.original.height))
                            )
                            // The strip under the pointer in the Statistics window's ΔE distribution.
                            ScopeMarkerOverlay(
                                photo: photo,
                                aspect: CGFloat(preview.original.width) / CGFloat(max(1, preview.original.height))
                            )
                        }
                    }
                }
            } else if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 200, maxHeight: .infinity)
        .overlay(alignment: .topLeading) {
            if mode != .layout { GamutSelectionBadge(photo: photo) }
        }
        .clipShape(RoundedRectangle(cornerRadius: Design.corner))
        // Behind the photo: the middle grey (L* 50) in every theme, unless switched off; then the
        // theme's own colour.
        .background(surround)
    }

    private var surround: Color {
        settings.previewNeutralSurround ? ThemePalette.middleGrey : settings.theme.palette.imageSurround
    }

    @ViewBuilder
    private func imageContent(for preview: PreviewService.Preview) -> some View {
        switch mode {
        case .original:
            ImageFit(image: preview.original)
        case .uncorrected:
            ImageFit(image: preview.uncorrected)
        case .corrected, .layout:
            ImageFit(image: preview.corrected)
        case .heatMap, .shadows, .gamut:
            ZStack {
                ImageFit(image: preview.original).opacity(mode == .heatMap ? 0.45 : 0.6)
                if let overlay {
                    ImageFit(image: overlay)
                }
            }
        case .compare:
            ComparisonSlider(
                before: preview.uncorrected,
                after: preview.corrected,
                fraction: $sliderFraction
            )
        }
    }

    private func updateReading(_ point: CGPoint?, preview: PreviewService.Preview) {
        let next = point.flatMap { PreviewGeometry.reading(maps: preview.maps, u: Double($0.x), v: Double($0.y)) }
        if next != pointer.reading { pointer.reading = next }
    }

    private var readout: some View { ReadoutLine(pointer: pointer) }

    private func recomputeOverlay() {
        guard let preview else { overlay = nil; overlayShare = nil; return }
        switch mode {
        case .heatMap:
            overlay = Overlays.heatMap(preview.maps, scale: deltaEScale)
            overlayShare = nil
        case .shadows:
            let darkest = preview.stats.darkestToneL
            overlay = Overlays.shadowMask(preview.maps, darkestL: darkest, margin: shadowMargin)
            overlayShare = Overlays.shadowShare(preview.maps, darkestL: darkest, margin: shadowMargin)
        case .gamut:
            overlay = Overlays.gamutMask(preview.maps, minimumLoss: Float(gamutLoss))
            overlayShare = Overlays.gamutShare(preview.maps, minimumLoss: Float(gamutLoss))
        default:
            overlay = nil
            overlayShare = nil
        }
    }

    @MainActor
    private func render() async {
        guard let photo = currentPhoto, settings.hasProfile else {
            preview = nil
            analysis?.preview = nil
            return
        }
        isRendering = true
        defer { isRendering = false }
        do {
            guard let printerICC = try settings.readProfile() else { return }
            let display = PreviewService.Display.current()
            var options = PreviewService.Options(
                intent: settings.renderingIntent,
                blackPointCompensation: settings.blackPointCompensation
            )
            options.simulatePaperWhite = settings.simulatePaperWhite
            options.previewBlackPointCompensation = settings.previewMonitorBlack
            let session = session
            let result = try await Task.detached(priority: .userInitiated) {
                try session.makePreview(sourceURL: photo, printerICC: printerICC, display: display, options: options)
            }.value
            if Task.isCancelled { return }
            preview = result
            analysis?.preview = result
            generation += 1
            errorMessage = nil
        } catch {
            if Task.isCancelled { return }
            preview = nil
            analysis?.preview = nil
            overlay = nil
            overlayShare = nil
            errorMessage = trf("Preview unavailable: %@", error.localizedDescription)
        }
    }
}

/// Scrollable, zoomable area. The content has the image's aspect ratio; `onHover` receives the
/// pointer position as fractions (0...1) of the image, or nil when it leaves.
private struct ZoomContainer<Content: View>: View {
    let imageSize: CGSize
    let factor: Double?
    let onHover: (CGPoint?) -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        GeometryReader { geometry in
            let side = PreviewGeometry.contentSize(imageSize: imageSize, available: geometry.size, factor: factor)
            ScrollView([.horizontal, .vertical]) {
                content()
                    .frame(width: side.width, height: side.height)
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let point):
                            onHover(CGPoint(x: point.x / max(1, side.width), y: point.y / max(1, side.height)))
                        case .ended:
                            onHover(nil)
                        }
                    }
                    .frame(minWidth: geometry.size.width, minHeight: geometry.size.height)
            }
        }
    }
}

/// The Postcard sheet with the image placed as the print dialog would place it; with several
/// photos per sheet, the photo on screen in the first place and the places of the next photos
/// of the list, at the sizes the print uses (PrintRaster.cells).
struct PostcardLayoutView: View {
    let image: CGImage
    let fit: PrintFit
    var layout: SheetLayout = .one
    /// With `.fill` and one photo per sheet: where the crop lies; the photo can be dragged to move it.
    var position: Binding<CropPosition>? = nil
    /// The position when the drag started.
    @State private var dragStart: CropPosition?

    /// The position after dragging the photo by `translation` points, from `start`: the photo
    /// follows the pointer; only the overflowing directions move, within the photo's edges.
    static func dragged(_ start: CropPosition, by translation: CGSize, overflow: CGSize) -> CropPosition {
        CropPosition(x: overflow.width > 0.5 ? start.x - translation.width / overflow.width : start.x,
                     y: overflow.height > 0.5 ? start.y - translation.height / overflow.height : start.y)
    }

    var body: some View {
        if layout == .one { single } else { sheet }
    }

    private var sheet: some View {
        GeometryReader { geometry in
            let dots = CGSize(width: PrintRaster.postcardWidth, height: PrintRaster.postcardHeight)
            let available = CGSize(width: max(1, geometry.size.width - 24), height: max(1, geometry.size.height - 40))
            let scale = min(available.width / dots.width, available.height / dots.height)
            let size = CGSize(width: dots.width * scale, height: dots.height * scale)
            let origin = CGPoint(x: (geometry.size.width - size.width) / 2, y: (geometry.size.height - 16 - size.height) / 2)
            let cells = PrintRaster.cells(for: layout, width: PrintRaster.postcardWidth, height: PrintRaster.postcardHeight)
            ZStack(alignment: .topLeading) {
                Rectangle()
                    .fill(Color.white)
                    .frame(width: size.width, height: size.height)
                    .offset(x: origin.x, y: origin.y)
                ForEach(cells.indices, id: \.self) { index in
                    let cell = cells[index]
                    let rect = CGRect(x: origin.x + CGFloat(cell.x) * scale, y: origin.y + CGFloat(cell.y) * scale,
                                      width: CGFloat(cell.width) * scale, height: CGFloat(cell.height) * scale)
                    if index == 0 {
                        placedPhoto(in: cell, scale: scale)
                            .frame(width: rect.width, height: rect.height)
                            .offset(x: rect.minX, y: rect.minY)
                    } else {
                        RoundedRectangle(cornerRadius: 3)
                            .strokeBorder(Color.gray.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                            .overlay(Text("\(index + 1)").font(.title3.weight(.semibold)).foregroundStyle(Color.gray))
                            .frame(width: rect.width, height: rect.height)
                            .offset(x: rect.minX, y: rect.minY)
                            .accessibilityLabel(trf("Place of photo %d", index + 1))
                    }
                }
                Rectangle()
                    .stroke(Color.secondary, lineWidth: 1)
                    .frame(width: size.width, height: size.height)
                    .offset(x: origin.x, y: origin.y)
                Text(trf("Postcard 100 × 148 mm · %d photos per sheet: the next photos of the list fill the other places.", layout.rawValue))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: geometry.size.width)
                    .offset(y: geometry.size.height - 16)
            }
        }
    }

    /// The photo whole in its place, turned if it lies the other way, as PrintRaster places it.
    private func placedPhoto(in cell: PrintRaster.PixelRect, scale: CGFloat) -> some View {
        let turn = PrintRaster.needsTurn(width: image.width, height: image.height, area: cell)
        let width = turn ? image.height : image.width, height = turn ? image.width : image.height
        let placed = PrintRaster.placedSize(width: width, height: height, area: cell, fit: .fit)
        let w = CGFloat(placed.width) * scale, h = CGFloat(placed.height) * scale
        return Image(decorative: image, scale: 1)
            .resizable()
            .frame(width: turn ? h : w, height: turn ? w : h)
            .rotationEffect(.degrees(turn ? -90 : 0))
            .frame(width: w, height: h)
    }

    private var single: some View {
        GeometryReader { geometry in
            let landscape = image.width > image.height
            let aspect = landscape ? 148.0 / 100.0 : 100.0 / 148.0    // sheet width / height
            let available = CGSize(width: max(1, geometry.size.width - 24), height: max(1, geometry.size.height - 40))
            let sheetWidth = min(available.width, available.height * aspect)
            let sheet = CGRect(
                x: (geometry.size.width - sheetWidth) / 2,
                y: (geometry.size.height - 16 - sheetWidth / aspect) / 2,
                width: sheetWidth, height: sheetWidth / aspect
            )
            let current = position?.wrappedValue ?? .centre
            let rect = PrintLayout.imageRect(
                imageSize: CGSize(width: image.width, height: image.height), in: sheet, fit: fit, position: current)
            let movable = fit == .fill && position != nil
            ZStack(alignment: .topLeading) {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)
                    .opacity(0.3)
                Rectangle()
                    .fill(Color.white)
                    .frame(width: sheet.width, height: sheet.height)
                    .position(x: sheet.midX, y: sheet.midY)
                ZStack(alignment: .topLeading) {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX - sheet.minX, y: rect.midY - sheet.minY)
                }
                .frame(width: sheet.width, height: sheet.height)
                .clipped()
                .position(x: sheet.midX, y: sheet.midY)
                Rectangle()
                    .stroke(Color.secondary, lineWidth: 1)
                    .frame(width: sheet.width, height: sheet.height)
                    .position(x: sheet.midX, y: sheet.midY)
                if movable, let position {
                    // Over the whole photo, the cut-off parts included: drag to move the crop.
                    Color.clear
                        .contentShape(Rectangle())
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                        .pointerStyle(dragStart == nil ? .grabIdle : .grabActive)
                        .gesture(DragGesture(minimumDistance: 1)
                            .onChanged { value in
                                let start = dragStart ?? current
                                dragStart = start
                                position.wrappedValue = Self.dragged(start, by: value.translation,
                                                                     overflow: CGSize(width: rect.width - sheet.width, height: rect.height - sheet.height))
                            }
                            .onEnded { _ in dragStart = nil })
                        .accessibilityLabel(tr("Photo on the sheet: drag to choose which part stays on the sheet"))
                }
                Text(tr("Postcard 100 × 148 mm"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .position(x: geometry.size.width / 2, y: geometry.size.height - 8)
            }
        }
    }
}

/// Colour bar of the deviation map for the chosen scale.
private struct HeatLegend: View {
    let scale: DeltaEScale

    var body: some View {
        let stops = (0...10).map { step -> Gradient.Stop in
            let t = Float(step) / 10
            let (green, alpha) = Overlays.ramp(t)
            return Gradient.Stop(
                color: Color(red: 1, green: Double(green) / 255, blue: 0).opacity(Double(alpha) / 255),
                location: Double(t))
        }
        return RoundedRectangle(cornerRadius: 3)
            .fill(LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing))
            .overlay(RoundedRectangle(cornerRadius: 3).stroke(Color.secondary.opacity(0.5), lineWidth: 0.5))
            .accessibilityLabel(trf("Colour scale from ΔE00 %.1f to %.1f", Double(scale.low), Double(scale.high)))
    }
}

/// An image scaled to fit, keeping its aspect ratio. The image carries its own colour space,
/// so the system shows it correctly on the display.
struct ImageFit: View {
    let image: CGImage

    var body: some View {
        Image(decorative: image, scale: 1)
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fit)
    }
}

/// Two renderings of the same photo with a draggable divider: `before` on the left,
/// `after` on the right.
struct ComparisonSlider: View {
    let before: CGImage
    let after: CGImage
    @Binding var fraction: Double

    var body: some View {
        let aspect = CGFloat(before.width) / CGFloat(max(1, before.height))
        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: .leading) {
                ImageFit(image: before)
                ImageFit(image: after)
                    .mask(alignment: .trailing) {
                        Rectangle().frame(width: width * (1 - fraction))
                    }
                Rectangle()
                    .fill(.white)
                    .frame(width: 2)
                    .shadow(radius: 1)
                    .offset(x: width * fraction - 1)
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0).onChanged { value in
                    fraction = min(1, max(0, Double(value.location.x / max(1, width))))
                }
            )
        }
        .aspectRatio(aspect, contentMode: .fit)
    }
}


/// What is under the pointer, kept apart from the panel's state (see `PreviewPanel.pointer`).
@MainActor
@Observable
final class PointerReadout {
    var reading: PixelReading?
}

/// The colour under the pointer: what the photo should look like and what the model predicts in print.
private struct ReadoutLine: View {
    let pointer: PointerReadout

    var body: some View {
        Group {
            if let reading = pointer.reading {
                Text(trf("Original L* %.1f a* %.1f b* %.1f  →  print L* %.1f a* %.1f b* %.1f  ·  ΔE00 %.1f",
                         reading.intended.l, reading.intended.a, reading.intended.b,
                         reading.predicted.l, reading.predicted.a, reading.predicted.b, reading.deltaE))
            } else {
                Text(tr("Move the pointer over the photo to read the colour of a point."))
                    .foregroundStyle(.secondary)
            }
        }
        .font(.caption.monospacedDigit())
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
