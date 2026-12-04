import SwiftUI

/// Viewport transform mapping between world canvas coordinates and view screen coordinates.
public struct CanvasViewportTransform: Equatable, Sendable {
    public var pan: CGSize
    public var zoom: CGFloat

    public init(pan: CGSize = .zero, zoom: CGFloat = 1.0) {
        self.pan = pan
        self.zoom = zoom
    }

    public func worldToScreen(_ pt: CGPoint) -> CGPoint {
        CGPoint(x: pan.width + pt.x * zoom, y: pan.height + pt.y * zoom)
    }

    public func screenToWorld(_ pt: CGPoint) -> CGPoint {
        let z = max(0.05, zoom)
        return CGPoint(x: (pt.x - pan.width) / z, y: (pt.y - pan.height) / z)
    }
}

// MARK: - World-Space Stroke Path Cache (Zero Per-Frame Allocation or Bezier Rebuild!)

private final class CachedStrokeGeometry {
    let worldBounds: CGRect
    let unifiedPath: Path
    let fountainBuckets: [(path: Path, width: CGFloat)]

    init(stroke: InkStroke) {
        let pts = stroke.points
        var minX = CGFloat.infinity, maxX = -CGFloat.infinity
        var minY = CGFloat.infinity, maxY = -CGFloat.infinity
        var worldPts = [CGPoint]()
        worldPts.reserveCapacity(pts.count)
        for p in pts {
            let cg = CGPoint(x: p.x, y: p.y)
            worldPts.append(cg)
            if cg.x < minX { minX = cg.x }
            if cg.x > maxX { maxX = cg.x }
            if cg.y < minY { minY = cg.y }
            if cg.y > maxY { maxY = cg.y }
        }
        let pad = CGFloat(stroke.baseWidth) * 1.6 + 8
        if minX <= maxX && minY <= maxY {
            self.worldBounds = CGRect(x: minX - pad, y: minY - pad, width: (maxX - minX) + pad * 2, height: (maxY - minY) + pad * 2)
        } else {
            self.worldBounds = .zero
        }
        self.unifiedPath = Self.buildSmoothQuadPath(worldPts)

        if stroke.tool == .fountainPen && worldPts.count >= 3 {
            let bucketCount = 5
            let baseW = CGFloat(stroke.baseWidth)
            let minW = max(1.0, baseW * 0.60)
            let maxW = max(minW + 0.35, baseW * 1.35)
            let invSpan = 1.0 / (maxW - minW)
            var paths = Array(repeating: Path(), count: bucketCount)
            var sums = Array(repeating: CGFloat(0), count: bucketCount)
            var counts = Array(repeating: 0, count: bucketCount)
            var prevW: CGFloat = max(minW, min(maxW, baseW * (0.68 + CGFloat(pts[0].force) * 0.60)))

            for i in 0..<(worldPts.count - 1) {
                let p0 = worldPts[i]
                let p1 = worldPts[i + 1]
                let force = CGFloat((pts[i].force + pts[i + 1].force) * 0.5)
                let dist = hypot(p1.x - p0.x, p1.y - p0.y)
                let speedFactor = max(0.60, min(1.28, 1.20 - dist * 0.011))
                let edgeTaper: CGFloat = (i == 0 || i == worldPts.count - 2) ? 0.84 : 1.0
                let targetW = max(minW, min(maxW, baseW * (0.64 + force * 0.70) * speedFactor * edgeTaper))
                let w = prevW * 0.55 + targetW * 0.45
                prevW = w

                let norm = max(0, min(0.999, (w - minW) * invSpan))
                let b = Int(norm * CGFloat(bucketCount))
                sums[b] += w
                counts[b] += 1

                if i > 0 && i < worldPts.count - 1 {
                    let prev = worldPts[i - 1]
                    let m0 = CGPoint(x: (prev.x + p0.x) * 0.5, y: (prev.y + p0.y) * 0.5)
                    let m1 = CGPoint(x: (p0.x + p1.x) * 0.5, y: (p0.y + p1.y) * 0.5)
                    paths[b].move(to: m0)
                    paths[b].addQuadCurve(to: m1, control: p0)
                } else {
                    paths[b].move(to: p0)
                    paths[b].addLine(to: p1)
                }
            }

            var built: [(Path, CGFloat)] = []
            built.reserveCapacity(bucketCount)
            for b in 0..<bucketCount where counts[b] > 0 {
                built.append((paths[b], sums[b] / CGFloat(counts[b])))
            }
            self.fountainBuckets = built
        } else {
            self.fountainBuckets = []
        }
    }

    static func buildSmoothQuadPath(_ pts: [CGPoint]) -> Path {
        var path = Path()
        guard let first = pts.first else { return path }
        if pts.count == 1 {
            path.move(to: first)
            path.addLine(to: CGPoint(x: first.x + 0.2, y: first.y))
            return path
        }
        if pts.count == 2 {
            path.move(to: first)
            path.addLine(to: pts[1])
            return path
        }
        path.move(to: first)
        for i in 1..<(pts.count - 1) {
            let curr = pts[i]
            let next = pts[i + 1]
            let mid = CGPoint(x: (curr.x + next.x) * 0.5, y: (curr.y + next.y) * 0.5)
            path.addQuadCurve(to: mid, control: curr)
        }
        if let last = pts.last {
            path.addLine(to: last)
        }
        return path
    }
}

private final class InkWorldPathCache {
    static let shared = InkWorldPathCache()
    private let cache = NSCache<NSString, CachedStrokeGeometry>()

    init() {
        cache.countLimit = 4000
    }

    func geometry(for stroke: InkStroke) -> CachedStrokeGeometry {
        let first = stroke.points.first
        let last = stroke.points.last
        let key = "\(stroke.id.uuidString)|\(stroke.points.count)|\(stroke.baseWidth)|\(Int((first?.x ?? 0) * 10))|\(Int((last?.y ?? 0) * 10))" as NSString
        if let hit = cache.object(forKey: key) {
            return hit
        }
        let geom = CachedStrokeGeometry(stroke: stroke)
        cache.setObject(geom, forKey: key)
        return geom
    }
}

// MARK: - Isolated Committed Strokes Layer (Never Invalidated by Draft, Hover, Tape or Laser!)

private struct CommittedStrokesCanvasView: View {
    let strokes: [InkStroke]
    let selectedStrokeIDs: Set<UUID>
    let theme: CPHThemeMode
    let transform: CanvasViewportTransform
    let hiddenLayerIDs: Set<UUID>
    let layerOrder: [UUID]
    let layerOpacities: [UUID: Double]

    var body: some View {
        Canvas(opaque: false, colorMode: .nonLinear, rendersAsynchronously: false) { context, size in
            guard !strokes.isEmpty else { return }
            let zoom = max(0.05, transform.zoom)
            let worldVisible = CGRect(
                x: (-transform.pan.width - 48) / zoom,
                y: (-transform.pan.height - 48) / zoom,
                width: (size.width + 96) / zoom,
                height: (size.height + 96) / zoom
            )

            // Single GPU transform for all world-space cached paths!
            context.translateBy(x: transform.pan.width, y: transform.pan.height)
            context.scaleBy(x: zoom, y: zoom)

            var visibleStrokes: [InkStroke] = []
            visibleStrokes.reserveCapacity(strokes.count)
            for s in strokes {
                if let lid = s.layerId, hiddenLayerIDs.contains(lid) { continue }
                let geom = InkWorldPathCache.shared.geometry(for: s)
                if geom.worldBounds.intersects(worldVisible) {
                    visibleStrokes.append(s)
                }
            }
            guard !visibleStrokes.isEmpty else { return }

            if layerOrder.isEmpty {
                for s in visibleStrokes where s.tool == .highlighter {
                    drawCachedStroke(s, layerOpacity: 1.0, in: &context)
                }
                for s in visibleStrokes where s.tool != .highlighter {
                    drawCachedStroke(s, layerOpacity: 1.0, in: &context)
                }
                return
            }

            let orderedSet = Set(layerOrder)
            for lid in layerOrder where !hiddenLayerIDs.contains(lid) {
                let op = layerOpacities[lid] ?? 1.0
                let layerStrokes = visibleStrokes.filter { $0.layerId == lid }
                if layerStrokes.isEmpty { continue }
                if op < 0.995 {
                    context.drawLayer { ctx in
                        ctx.opacity = op
                        for s in layerStrokes where s.tool == .highlighter {
                            drawCachedStroke(s, layerOpacity: 1.0, in: &ctx)
                        }
                        for s in layerStrokes where s.tool != .highlighter {
                            drawCachedStroke(s, layerOpacity: 1.0, in: &ctx)
                        }
                    }
                } else {
                    for s in layerStrokes where s.tool == .highlighter {
                        drawCachedStroke(s, layerOpacity: 1.0, in: &context)
                    }
                    for s in layerStrokes where s.tool != .highlighter {
                        drawCachedStroke(s, layerOpacity: 1.0, in: &context)
                    }
                }
            }

            for s in visibleStrokes {
                if let lid = s.layerId, orderedSet.contains(lid) { continue }
                drawCachedStroke(s, layerOpacity: 1.0, in: &context)
            }
        }
        .allowsHitTesting(false)
    }

    private func drawCachedStroke(_ stroke: InkStroke, layerOpacity: Double, in context: inout GraphicsContext) {
        let geom = InkWorldPathCache.shared.geometry(for: stroke)
        let color = stroke.resolvedColor(theme: theme)
        let baseW = CGFloat(stroke.baseWidth)

        switch stroke.tool {
        case .highlighter:
            context.stroke(
                geom.unifiedPath,
                with: .color(color.opacity(0.34 * layerOpacity)),
                style: StrokeStyle(lineWidth: baseW, lineCap: .round, lineJoin: .round)
            )
        case .fountainPen where !geom.fountainBuckets.isEmpty:
            let col = color.opacity(layerOpacity)
            for bucket in geom.fountainBuckets {
                context.stroke(
                    bucket.path,
                    with: .color(col),
                    style: StrokeStyle(lineWidth: bucket.width, lineCap: .round, lineJoin: .round)
                )
            }
        case .pencil:
            context.stroke(
                geom.unifiedPath,
                with: .color(color.opacity(0.76 * layerOpacity)),
                style: StrokeStyle(lineWidth: baseW, lineCap: .round, lineJoin: .round)
            )
            context.stroke(
                geom.unifiedPath,
                with: .color(color.opacity(0.28 * layerOpacity)),
                style: StrokeStyle(lineWidth: max(1, baseW * 1.32), lineCap: .round, lineJoin: .round, dash: [1.5, 2.0])
            )
        default:
            context.stroke(
                geom.unifiedPath,
                with: .color(color.opacity(layerOpacity)),
                style: StrokeStyle(lineWidth: baseW, lineCap: .round, lineJoin: .round)
            )
        }

        if selectedStrokeIDs.contains(stroke.id) {
            context.stroke(
                geom.unifiedPath,
                with: .color(Color(hex: "#38BDF8").opacity(0.65)),
                style: StrokeStyle(lineWidth: baseW + 4.5, lineCap: .round, lineJoin: .round)
            )
        }
    }
}

/// Shared world-anchored Ink, Highlighter, Pencil, Tape, Lasso, and 120Hz Glowing Laser overlay
/// layered seamlessly over Notebooks and all 5 Competitive Programming Visualizers.
/// Performance Mode: Live strokes render directly on a hardware-composited CAShapeLayer with
/// zero SwiftUI re-evaluations during drawing, and committed strokes render from a world-space Path cache.
public struct WorldInkOverlayView: View {
    @Bindable public var ink: InkController
    public let scope: String
    public let theme: CPHThemeMode
    public let transform: CanvasViewportTransform
    public var hiddenLayerIDs: Set<UUID> = []
    public var lockedLayerIDs: Set<UUID> = []
    public var activeLayerID: UUID? = nil
    public var layerOrder: [UUID] = []
    public var layerOpacities: [UUID: Double] = [:]
    public var onScrollPan: ((CGSize) -> Void)? = nil
    public var onScrollZoom: ((CGFloat, CGPoint) -> Void)? = nil
    public var onLassoLoopCompleted: (([CGPoint]) -> Void)? = nil

    @State private var draftLasso: [CGPoint] = []
    @State private var draftTapeOrigin: CGPoint?
    @State private var draftTapeCurrent: CGPoint?
    @State private var lastLassoDragWorld: CGPoint?
    @State private var isDraggingSelectedLasso: Bool = false
    @State private var eraseStrokeModified: Bool = false
    @State private var eraseHistoryPushed: Bool = false

    #if os(iOS)
    @State private var hoverLocation: CGPoint?
    #endif

    public init(
        ink: InkController,
        scope: String,
        theme: CPHThemeMode,
        transform: CanvasViewportTransform,
        hiddenLayerIDs: Set<UUID> = [],
        lockedLayerIDs: Set<UUID> = [],
        activeLayerID: UUID? = nil,
        layerOrder: [UUID] = [],
        layerOpacities: [UUID: Double] = [:],
        onScrollPan: ((CGSize) -> Void)? = nil,
        onScrollZoom: ((CGFloat, CGPoint) -> Void)? = nil,
        onLassoLoopCompleted: (([CGPoint]) -> Void)? = nil
    ) {
        self.ink = ink
        self.scope = scope
        self.theme = theme
        self.transform = transform
        self.hiddenLayerIDs = hiddenLayerIDs
        self.lockedLayerIDs = lockedLayerIDs
        self.activeLayerID = activeLayerID
        self.layerOrder = layerOrder
        self.layerOpacities = layerOpacities
        self.onScrollPan = onScrollPan
        self.onScrollZoom = onScrollZoom
        self.onLassoLoopCompleted = onLassoLoopCompleted
    }

    private var hasLiveLasers: Bool {
        !(ink.laserTrailsByScope[scope]?.isEmpty ?? true)
    }

    private var isActiveLayerEditable: Bool {
        guard let lid = activeLayerID else { return true }
        return !lockedLayerIDs.contains(lid) && !hiddenLayerIDs.contains(lid)
    }

    public var body: some View {
        ZStack {
            // 1A. Isolated World-Space Cached Committed Strokes (never redrawn while writing a live stroke!)
            CommittedStrokesCanvasView(
                strokes: ink.strokes(for: scope),
                selectedStrokeIDs: ink.selectedStrokeIDs,
                theme: theme,
                transform: transform,
                hiddenLayerIDs: hiddenLayerIDs,
                layerOrder: layerOrder,
                layerOpacities: layerOpacities
            )

            // 1B. Lasso / Tape Preview Layer (only mounted when actively dragging Lasso or Tape)
            if !draftLasso.isEmpty || draftTapeOrigin != nil {
                Canvas { context, _ in
                    drawDraftLasso(in: &context)
                    drawDraftTapePreview(in: &context)
                }
                .allowsHitTesting(false)
            }

            #if os(iOS)
            if hoverLocation != nil && ink.activeTool != .none {
                Canvas { context, _ in
                    drawHoverCursor(in: &context)
                }
                .allowsHitTesting(false)
            }
            #endif

            // 2. Active-Recall Tape Strips (tappable even when ink tool is .none)
            ForEach(ink.tapes(for: scope)) { tape in
                if !(tape.layerId.map { hiddenLayerIDs.contains($0) } ?? false) {
                    tapeCard(tape)
                }
            }

            // 3. 120Hz Glowing Fading Laser Pointer (runs TimelineView ONLY while trails exist)
            if hasLiveLasers {
                TimelineView(.animation(minimumInterval: 1.0 / 120.0)) { timeline in
                    Canvas { context, _ in
                        drawLasers(in: &context, now: timeline.date.timeIntervalSinceReferenceDate)
                    }
                    .onChange(of: timeline.date) { _, newDate in
                        _ = ink.pruneExpiredLasers(scope: scope, now: newDate.timeIntervalSinceReferenceDate)
                    }
                }
                .allowsHitTesting(false)
            }

            // 4. Hardware-Accelerated Zero-Lag Input & Direct CAShapeLayer Live Stroke Surface
            captureLayer
        }
    }

    #if os(macOS)
    private var macBrushStyle: MacLiveBrushStyle {
        let tool = ink.activeTool
        let isDirect = tool.isDrawingInstrument && isActiveLayerEditable
        let baseW = ink.inkSize.width(for: tool) * max(0.2, transform.zoom)
        let strokeColor = ink.inkColor.color(for: theme).cgColorValue
        let layerOp = Float(activeLayerID.flatMap { layerOpacities[$0] } ?? 1.0)
        let opacity: Float = {
            switch tool {
            case .highlighter: return 0.34 * layerOp
            case .pencil: return 0.78 * layerOp
            default: return layerOp
            }
        }()
        let hoverR: CGFloat = {
            switch tool {
            case .eraser: return 14
            case .laser: return 4.5
            case .lasso, .tape: return 5
            default: return max(2.5, baseW * 0.5)
            }
        }()
        let hoverColor: CGColor = {
            switch tool {
            case .eraser: return Color(hex: "#F43F5E").opacity(0.85).cgColorValue
            case .laser: return ink.laserColor.swatchColor.cgColorValue
            default: return ink.inkColor.color(for: theme).opacity(0.75).cgColorValue
            }
        }()
        return MacLiveBrushStyle(
            isDirectInkTool: isDirect,
            isEraser: tool == .eraser,
            isLaser: tool == .laser,
            strokeColor: strokeColor,
            lineWidth: max(1.0, baseW),
            opacity: opacity,
            hoverRadius: hoverR,
            hoverRingColor: hoverColor
        )
    }
    #endif

    @ViewBuilder
    private var captureLayer: some View {
        let active = ink.activeTool != .none
        #if os(iOS)
        let tool = ink.activeTool
        let isDirect = tool.isDrawingInstrument && isActiveLayerEditable
        let baseW = ink.inkSize.width(for: tool) * max(0.2, transform.zoom)
        let layerOp = Float(activeLayerID.flatMap { layerOpacities[$0] } ?? 1.0)
        let opacity: Float = tool == .highlighter ? (0.34 * layerOp) : (tool == .pencil ? 0.78 * layerOp : layerOp)
        IPadInkInputCaptureView(
            isEnabled: active,
            pencilOnlyDraws: ink.pencilOnlyDraws && ink.activeTool != .laser,
            isDirectInkTool: isDirect,
            liveStrokeColor: ink.inkColor.color(for: theme).cgColorValue,
            liveStrokeWidth: max(1.0, baseW),
            liveStrokeOpacity: opacity,
            onDirectStrokeCommitted: { samples in commitDirectStroke(samples) },
            onHoverChanged: { hoverLocation = $0 },
            onPointerBegan: { pt, force in handlePointerBegan(screenPoint: pt, force: force) },
            onPointerMoved: { pt, force in handlePointerMoved(screenPoint: pt, force: force) },
            onPointerEnded: { handlePointerEnded() },
            onDoubleTapPencil: { ink.togglePencilEraser() }
        )
        #elseif os(macOS)
        MacInkInputCaptureView(
            isEnabled: active,
            brushStyle: macBrushStyle,
            onDirectStrokeCommitted: { samples in commitDirectStroke(samples) },
            onPointerBegan: { pt, force in handlePointerBegan(screenPoint: pt, force: force) },
            onPointerMoved: { pt, force in handlePointerMoved(screenPoint: pt, force: force) },
            onPointerEnded: { handlePointerEnded() },
            onScrollPan: onScrollPan,
            onScrollZoom: onScrollZoom
        )
        #endif
    }

    // MARK: - Direct Zero-Lag Stroke Commit

    #if os(macOS)
    private func commitDirectStroke(_ rawSamples: [RawCaptureSample]) {
        guard !rawSamples.isEmpty, isActiveLayerEditable else { return }
        var worldSamples = [InkSamplePoint]()
        worldSamples.reserveCapacity(rawSamples.count)
        for s in rawSamples {
            let w = transform.screenToWorld(s.screenPoint)
            worldSamples.append(InkSamplePoint(x: Double(w.x), y: Double(w.y), force: s.force, timestamp: s.timestamp))
        }
        finalizeAndAddStroke(worldSamples)
    }
    #elseif os(iOS)
    private func commitDirectStroke(_ rawSamples: [(CGPoint, Double, TimeInterval)]) {
        guard !rawSamples.isEmpty, isActiveLayerEditable else { return }
        var worldSamples = [InkSamplePoint]()
        worldSamples.reserveCapacity(rawSamples.count)
        for s in rawSamples {
            let w = transform.screenToWorld(s.0)
            worldSamples.append(InkSamplePoint(x: Double(w.x), y: Double(w.y), force: s.1, timestamp: s.2))
        }
        finalizeAndAddStroke(worldSamples)
    }
    #endif

    private func finalizeAndAddStroke(_ worldSamples: [InkSamplePoint]) {
        guard !worldSamples.isEmpty else { return }
        let now = Date().timeIntervalSinceReferenceDate
        let simplified = InkGeometry.simplify(worldSamples)
        var stroke = InkStroke(
            layerId: activeLayerID,
            tool: ink.activeTool,
            colorPreset: ink.inkColor,
            baseWidth: Double(ink.inkSize.width(for: ink.activeTool)),
            points: simplified
        )
        // Brief hold-at-end triggers geometric shape snapping (line / circle / rectangle).
        if ink.shapeRecognitionEnabled,
           worldSamples.count >= 8,
           let last = worldSamples.last,
           let earlier = worldSamples.dropLast(1).last,
           (last.timestamp - earlier.timestamp) > 0.24 || (now - last.timestamp) > 0.24,
           let snapped = ShapeRecognizer.recognizeAndSnap(points: worldSamples, stroke: stroke) {
            stroke = snapped
        }
        // Debounced background save so rapid writing never blocks the UI thread between letters!
        ink.addStroke(stroke, scope: scope, immediateSave: false)
    }

    // MARK: - Tape Strip Card

    private func tapeCard(_ tape: TapeStrip) -> some View {
        let topLeft = transform.worldToScreen(CGPoint(x: tape.x, y: tape.y))
        let w = max(28, CGFloat(tape.width) * transform.zoom)
        let h = max(18, CGFloat(tape.height) * transform.zoom)
        let locked = tape.layerId.map { lockedLayerIDs.contains($0) } ?? false
        let baseColor = Color(hex: tape.colorHex)

        return ZStack {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(
                    tape.isRevealed
                        ? baseColor.opacity(0.08)
                        : baseColor.opacity(0.86)
                )
                .overlay {
                    if !tape.isRevealed {
                        // Subtle frosted diagonal studio tape stripe texture
                        Canvas { ctx, sz in
                            var p = Path()
                            let step: CGFloat = 10
                            var x: CGFloat = -sz.height
                            while x < sz.width + sz.height {
                                p.move(to: CGPoint(x: x, y: sz.height))
                                p.addLine(to: CGPoint(x: x + sz.height, y: 0))
                                x += step
                            }
                            ctx.stroke(p, with: .color(Color.white.opacity(0.14)), lineWidth: 1.5)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                        .allowsHitTesting(false)
                    }
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .stroke(
                            baseColor.opacity(tape.isRevealed ? 0.65 : 0.95),
                            style: StrokeStyle(lineWidth: tape.isRevealed ? 1.1 : 1.0, dash: tape.isRevealed ? [4, 3] : [])
                        )
                )

            if !tape.isRevealed {
                Image(systemName: "eye.slash")
                    .font(.system(size: min(11, max(8.5, h * 0.42)), weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.92))
            }
        }
        .frame(width: w, height: h)
        .shadow(color: tape.isRevealed ? .clear : Color.black.opacity(0.18), radius: 3, y: 1)
        .position(x: topLeft.x + w * 0.5, y: topLeft.y + h * 0.5)
        .onTapGesture {
            if ink.activeTool == .eraser && !locked {
                ink.deleteTape(id: tape.id, scope: scope)
            } else {
                ink.toggleTapeReveal(id: tape.id, scope: scope)
            }
        }
        .contextMenu {
            Button(tape.isRevealed ? "Hide Answer" : "Reveal Answer") {
                ink.toggleTapeReveal(id: tape.id, scope: scope)
            }
            if !locked {
                Button("Delete Tape", role: .destructive) {
                    ink.deleteTape(id: tape.id, scope: scope)
                }
            }
        }
    }

    // MARK: - Pointer Input Handling (Eraser, Lasso, Tape, Laser)

    private func handlePointerBegan(screenPoint: CGPoint, force: Double) {
        let worldPt = transform.screenToWorld(screenPoint)
        let now = Date().timeIntervalSinceReferenceDate

        switch ink.activeTool {
        case .none:
            return
        case .laser:
            ink.beginLaserTrail(at: worldPt, scope: scope, now: now)
        case .eraser:
            eraseStrokeModified = false
            eraseHistoryPushed = false
            let radius = 14.0 / Double(max(0.1, transform.zoom))
            if ink.eraseAt(
                worldPoint: worldPt,
                radius: radius,
                scope: scope,
                hiddenLayerIDs: hiddenLayerIDs,
                lockedLayerIDs: lockedLayerIDs,
                recordHistory: true,
                autoSave: false
            ) {
                eraseStrokeModified = true
                eraseHistoryPushed = true
            }
        case .lasso:
            guard isActiveLayerEditable else { return }
            if !ink.selectedStrokeIDs.isEmpty && isNearSelectedBounds(worldPt) {
                isDraggingSelectedLasso = true
                lastLassoDragWorld = worldPt
                ink.pushHistory(scope: scope)
            } else {
                isDraggingSelectedLasso = false
                ink.clearSelection()
                draftLasso = [worldPt]
            }
        case .tape:
            guard isActiveLayerEditable else { return }
            draftTapeOrigin = worldPt
            draftTapeCurrent = worldPt
        default:
            break
        }
    }

    private func handlePointerMoved(screenPoint: CGPoint, force: Double) {
        let worldPt = transform.screenToWorld(screenPoint)
        let now = Date().timeIntervalSinceReferenceDate

        switch ink.activeTool {
        case .laser:
            ink.appendLaserPoint(worldPt, scope: scope, now: now)
        case .eraser:
            let radius = 14.0 / Double(max(0.1, transform.zoom))
            if ink.eraseAt(
                worldPoint: worldPt,
                radius: radius,
                scope: scope,
                hiddenLayerIDs: hiddenLayerIDs,
                lockedLayerIDs: lockedLayerIDs,
                recordHistory: !eraseHistoryPushed,
                autoSave: false
            ) {
                eraseStrokeModified = true
                eraseHistoryPushed = true
            }
        case .lasso:
            guard isActiveLayerEditable else { return }
            if isDraggingSelectedLasso, let last = lastLassoDragWorld {
                ink.moveSelectedStrokes(dx: Double(worldPt.x - last.x), dy: Double(worldPt.y - last.y), scope: scope)
                lastLassoDragWorld = worldPt
            } else {
                draftLasso.append(worldPt)
            }
        case .tape:
            draftTapeCurrent = worldPt
        default:
            break
        }
    }

    private func handlePointerEnded() {
        let now = Date().timeIntervalSinceReferenceDate

        switch ink.activeTool {
        case .laser:
            ink.endLaserTrail(scope: scope, now: now)
        case .eraser:
            if eraseStrokeModified {
                ink.scheduleSave()
            }
            eraseStrokeModified = false
            eraseHistoryPushed = false
        case .lasso:
            if isDraggingSelectedLasso {
                isDraggingSelectedLasso = false
                lastLassoDragWorld = nil
                ink.scheduleSave()
            } else if draftLasso.count >= 3 {
                ink.selectStrokesInLasso(
                    draftLasso,
                    scope: scope,
                    hiddenLayerIDs: hiddenLayerIDs,
                    lockedLayerIDs: lockedLayerIDs
                )
                if ink.selectedStrokeIDs.isEmpty {
                    onLassoLoopCompleted?(draftLasso)
                }
            }
            draftLasso = []
        case .tape:
            if let a = draftTapeOrigin, let b = draftTapeCurrent {
                let rect = CGRect(
                    x: min(a.x, b.x),
                    y: min(a.y, b.y),
                    width: max(48, abs(b.x - a.x)),
                    height: max(24, abs(b.y - a.y))
                )
                let tape = TapeStrip(
                    layerId: activeLayerID,
                    x: Double(rect.minX),
                    y: Double(rect.minY),
                    width: Double(rect.width),
                    height: Double(rect.height),
                    colorHex: ink.tapeColorHex
                )
                ink.addTape(tape, scope: scope)
            }
            draftTapeOrigin = nil
            draftTapeCurrent = nil
        default:
            break
        }
    }

    private func isNearSelectedBounds(_ worldPt: CGPoint) -> Bool {
        let selected = ink.strokes(for: scope).filter { ink.selectedStrokeIDs.contains($0.id) }
        var minX = Double.infinity, maxX = -Double.infinity
        var minY = Double.infinity, maxY = -Double.infinity
        for s in selected {
            for p in s.points {
                minX = min(minX, p.x)
                maxX = max(maxX, p.x)
                minY = min(minY, p.y)
                maxY = max(maxY, p.y)
            }
        }
        guard minX <= maxX, minY <= maxY else { return false }
        let rect = CGRect(x: minX - 18, y: minY - 18, width: max(1, maxX - minX + 36), height: max(1, maxY - minY + 36))
        return rect.contains(worldPt)
    }

    // MARK: - Auxiliary Previews & 120Hz Laser Rendering

    private func drawDraftLasso(in context: inout GraphicsContext) {
        guard draftLasso.count >= 2 else { return }
        let screenPts = draftLasso.map { transform.worldToScreen($0) }
        var path = Path()
        path.move(to: screenPts[0])
        for p in screenPts.dropFirst() { path.addLine(to: p) }
        path.closeSubpath()
        context.fill(path, with: .color(Color(hex: "#38BDF8").opacity(0.14)))
        context.stroke(path, with: .color(Color(hex: "#38BDF8")), style: StrokeStyle(lineWidth: 1.8, dash: [6, 4]))
    }

    private func drawDraftTapePreview(in context: inout GraphicsContext) {
        guard let a = draftTapeOrigin, let b = draftTapeCurrent else { return }
        let sa = transform.worldToScreen(a)
        let sb = transform.worldToScreen(b)
        let rect = CGRect(x: min(sa.x, sb.x), y: min(sa.y, sb.y), width: max(24, abs(sb.x - sa.x)), height: max(16, abs(sb.y - sa.y)))
        let p = Path(roundedRect: rect, cornerRadius: 5)
        let col = Color(hex: ink.tapeColorHex)
        context.fill(p, with: .color(col.opacity(0.55)))
        context.stroke(p, with: .color(col), style: StrokeStyle(lineWidth: 1.8, dash: [5, 3]))
    }

    #if os(iOS)
    private func drawHoverCursor(in context: inout GraphicsContext) {
        guard let pt = hoverLocation else { return }
        if ink.activeTool == .eraser {
            let r: CGFloat = 14
            let rect = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
            context.stroke(Path(ellipseIn: rect), with: .color(Color(hex: "#F43F5E").opacity(0.85)), lineWidth: 1.5)
        } else if ink.activeTool == .laser {
            let r: CGFloat = 5
            let rect = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
            context.fill(Path(ellipseIn: rect), with: .color(ink.laserColor.swatchColor))
        } else {
            let r = max(2.5, ink.inkSize.width(for: ink.activeTool) * transform.zoom * 0.5)
            let rect = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
            context.stroke(Path(ellipseIn: rect), with: .color(ink.inkColor.color(for: theme).opacity(0.7)), lineWidth: 1.2)
        }
    }
    #endif

    private func drawLasers(in context: inout GraphicsContext, now: TimeInterval) {
        let trails = ink.laserTrailsByScope[scope] ?? []
        let activeFadeWindow: TimeInterval = 0.65
        let releaseFadeDuration: TimeInterval = 1.6

        for trail in trails where !trail.points.isEmpty {
            let releaseAlpha: Double
            if let endedAt = trail.endedAt {
                let elapsed = now - endedAt
                releaseAlpha = max(0, 1.0 - elapsed / releaseFadeDuration)
            } else {
                releaseAlpha = 1.0
            }
            guard releaseAlpha > 0.01 else { continue }

            let screenPts = trail.points.map { (pt: transform.worldToScreen($0.point), time: $0.time) }
            if screenPts.count >= 2 {
                for i in 1..<screenPts.count {
                    let prev = screenPts[i - 1]
                    let curr = screenPts[i]
                    let age = now - curr.time
                    let tailAlpha = trail.isActive ? max(0.05, 1.0 - age / activeFadeWindow) : 1.0
                    let alpha = tailAlpha * releaseAlpha
                    if alpha <= 0.02 { continue }

                    var seg = Path()
                    seg.move(to: prev.pt)
                    seg.addLine(to: curr.pt)

                    context.stroke(seg, with: .color(trail.color.haloColor.opacity(0.28 * alpha)), style: StrokeStyle(lineWidth: 13, lineCap: .round))
                    context.stroke(seg, with: .color(trail.color.swatchColor.opacity(0.75 * alpha)), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    context.stroke(seg, with: .color(trail.color.coreColor.opacity(0.95 * alpha)), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
                }
            }

            if let tip = screenPts.last?.pt {
                let haloRect = CGRect(x: tip.x - 10, y: tip.y - 10, width: 20, height: 20)
                context.fill(Path(ellipseIn: haloRect), with: .color(trail.color.haloColor.opacity(0.35 * releaseAlpha)))
                let coreRect = CGRect(x: tip.x - 4, y: tip.y - 4, width: 8, height: 8)
                context.fill(Path(ellipseIn: coreRect), with: .color(trail.color.coreColor.opacity(0.95 * releaseAlpha)))
            }
        }
    }
}
