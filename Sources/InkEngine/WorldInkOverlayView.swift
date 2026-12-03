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

/// Shared world-anchored Ink, Highlighter, Pencil, Tape, Lasso, and 120Hz Glowing Laser overlay
/// layered seamlessly over Notebooks and all 5 Competitive Programming Visualizers.
public struct WorldInkOverlayView: View {
    @Bindable public var ink: InkController
    public let scope: String
    public let theme: CPHThemeMode
    public let transform: CanvasViewportTransform
    public var hiddenLayerIDs: Set<UUID> = []
    public var lockedLayerIDs: Set<UUID> = []
    public var activeLayerID: UUID? = nil

    @State private var draftPoints: [InkSamplePoint] = []
    @State private var draftLasso: [CGPoint] = []
    @State private var draftTapeOrigin: CGPoint?
    @State private var draftTapeCurrent: CGPoint?
    @State private var lastLassoDragWorld: CGPoint?
    @State private var isDraggingSelectedLasso: Bool = false

    public init(
        ink: InkController,
        scope: String,
        theme: CPHThemeMode,
        transform: CanvasViewportTransform,
        hiddenLayerIDs: Set<UUID> = [],
        lockedLayerIDs: Set<UUID> = [],
        activeLayerID: UUID? = nil
    ) {
        self.ink = ink
        self.scope = scope
        self.theme = theme
        self.transform = transform
        self.hiddenLayerIDs = hiddenLayerIDs
        self.lockedLayerIDs = lockedLayerIDs
        self.activeLayerID = activeLayerID
    }

    private var hasLiveLasers: Bool {
        !(ink.laserTrailsByScope[scope]?.isEmpty ?? true)
    }

    public var body: some View {
        ZStack {
            // 1. Static / World-Space Strokes + Active Draft Stroke + Lasso
            Canvas { context, _ in
                drawAllStrokes(in: &context)
                drawDraftStroke(in: &context)
                drawDraftLasso(in: &context)
                drawDraftTapePreview(in: &context)
                drawHoverCursor(in: &context)
            }
            .allowsHitTesting(false)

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

            // 4. Native Low-Latency Input Capture (iPad Apple Pencil / macOS Mouse & Tablet)
            captureLayer
        }
    }

    @ViewBuilder
    private var captureLayer: some View {
        let active = ink.activeTool != .none
        #if os(iOS)
        IPadInkInputCaptureView(
            isEnabled: active,
            pencilOnlyDraws: ink.pencilOnlyDraws && ink.activeTool != .laser,
            onHoverChanged: { ink.hoverLocation = $0 },
            onPointerBegan: { pt, force in handlePointerBegan(screenPoint: pt, force: force) },
            onPointerMoved: { pt, force in handlePointerMoved(screenPoint: pt, force: force) },
            onPointerEnded: { handlePointerEnded() },
            onDoubleTapPencil: { ink.togglePencilEraser() }
        )
        #elseif os(macOS)
        MacInkInputCaptureView(
            isEnabled: active,
            onHoverChanged: { ink.hoverLocation = $0 },
            onPointerBegan: { pt, force in handlePointerBegan(screenPoint: pt, force: force) },
            onPointerMoved: { pt, force in handlePointerMoved(screenPoint: pt, force: force) },
            onPointerEnded: { handlePointerEnded() }
        )
        #endif
    }

    // MARK: - Tape Strip Card

    private func tapeCard(_ tape: TapeStrip) -> some View {
        let topLeft = transform.worldToScreen(CGPoint(x: tape.x, y: tape.y))
        let w = max(24, CGFloat(tape.width) * transform.zoom)
        let h = max(16, CGFloat(tape.height) * transform.zoom)
        let locked = tape.layerId.map { lockedLayerIDs.contains($0) } ?? false

        return ZStack {
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(Color(hex: tape.colorHex).opacity(tape.isRevealed ? 0.16 : 0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .stroke(Color(hex: tape.colorHex), style: StrokeStyle(lineWidth: 1.5, dash: tape.isRevealed ? [5, 4] : []))
                )
            if !tape.isRevealed {
                Image(systemName: "eye.slash.fill")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color.black.opacity(0.65))
            }
        }
        .frame(width: w, height: h)
        .position(x: topLeft.x + w * 0.5, y: topLeft.y + h * 0.5)
        .onTapGesture {
            if ink.activeTool == .eraser && !locked {
                ink.deleteTape(id: tape.id, scope: scope)
            } else {
                ink.toggleTapeReveal(id: tape.id, scope: scope)
            }
        }
        .contextMenu {
            Button(tape.isRevealed ? "Cover Tape" : "Reveal Underneath") {
                ink.toggleTapeReveal(id: tape.id, scope: scope)
            }
            if !locked {
                Button("Remove Tape", role: .destructive) {
                    ink.deleteTape(id: tape.id, scope: scope)
                }
            }
        }
    }

    // MARK: - Pointer Handling

    private func isActiveLayerLocked() -> Bool {
        if let activeLayerID {
            return lockedLayerIDs.contains(activeLayerID)
        }
        return false
    }

    private func handlePointerBegan(screenPoint: CGPoint, force: Double) {
        let worldPt = transform.screenToWorld(screenPoint)
        let now = Date().timeIntervalSinceReferenceDate

        switch ink.activeTool {
        case .none:
            return
        case .laser:
            ink.beginLaserTrail(at: worldPt, scope: scope, now: now)
        case .eraser:
            guard !isActiveLayerLocked() else { return }
            let radius = 14.0 / Double(max(0.1, transform.zoom))
            ink.eraseAt(worldPoint: worldPt, radius: radius, scope: scope)
        case .lasso:
            guard !isActiveLayerLocked() else { return }
            if !ink.selectedStrokeIDs.isEmpty && isNearSelectedBounds(worldPt) {
                isDraggingSelectedLasso = true
                lastLassoDragWorld = worldPt
                ink.pushHistory(scope: scope)
            } else {
                isDraggingSelectedLasso = false
                draftLasso = [worldPt]
            }
        case .tape:
            guard !isActiveLayerLocked() else { return }
            draftTapeOrigin = worldPt
            draftTapeCurrent = worldPt
        case .fountainPen, .ballpointPen, .pencil, .highlighter:
            guard !isActiveLayerLocked() else { return }
            draftPoints = [InkSamplePoint(x: Double(worldPt.x), y: Double(worldPt.y), force: force, timestamp: now)]
        }
    }

    private func handlePointerMoved(screenPoint: CGPoint, force: Double) {
        let worldPt = transform.screenToWorld(screenPoint)
        let now = Date().timeIntervalSinceReferenceDate

        switch ink.activeTool {
        case .none:
            return
        case .laser:
            ink.appendLaserPoint(worldPt, scope: scope, now: now)
        case .eraser:
            guard !isActiveLayerLocked() else { return }
            let radius = 14.0 / Double(max(0.1, transform.zoom))
            ink.eraseAt(worldPoint: worldPt, radius: radius, scope: scope)
        case .lasso:
            guard !isActiveLayerLocked() else { return }
            if isDraggingSelectedLasso, let last = lastLassoDragWorld {
                ink.moveSelectedStrokes(dx: Double(worldPt.x - last.x), dy: Double(worldPt.y - last.y), scope: scope)
                lastLassoDragWorld = worldPt
            } else {
                draftLasso.append(worldPt)
            }
        case .tape:
            draftTapeCurrent = worldPt
        case .fountainPen, .ballpointPen, .pencil, .highlighter:
            guard !isActiveLayerLocked() else { return }
            if let last = draftPoints.last {
                let d = hypot(Double(worldPt.x) - last.x, Double(worldPt.y) - last.y)
                if d >= 0.7 / Double(max(0.2, transform.zoom)) {
                    draftPoints.append(InkSamplePoint(x: Double(worldPt.x), y: Double(worldPt.y), force: force, timestamp: now))
                }
            }
        }
    }

    private func handlePointerEnded() {
        let now = Date().timeIntervalSinceReferenceDate

        switch ink.activeTool {
        case .laser:
            ink.endLaserTrail(scope: scope, now: now)
        case .lasso:
            if isDraggingSelectedLasso {
                isDraggingSelectedLasso = false
                lastLassoDragWorld = nil
                ink.save()
            } else if draftLasso.count >= 3 {
                ink.selectStrokesInLasso(draftLasso, scope: scope)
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
        case .fountainPen, .ballpointPen, .pencil, .highlighter:
            guard !draftPoints.isEmpty else { return }
            var stroke = InkStroke(
                layerId: activeLayerID,
                tool: ink.activeTool,
                colorPreset: ink.inkColor,
                baseWidth: Double(ink.inkSize.width(for: ink.activeTool)),
                points: InkGeometry.simplify(draftPoints)
            )
            // Check brief hold-at-end for shape recognition (pause > 0.25s at tip).
            if ink.shapeRecognitionEnabled,
               draftPoints.count >= 8,
               let last = draftPoints.last,
               let earlier = draftPoints.dropLast(1).last,
               (last.timestamp - earlier.timestamp) > 0.22 || (now - last.timestamp) > 0.22,
               let snapped = ShapeRecognizer.recognizeAndSnap(points: draftPoints, stroke: stroke) {
                stroke = snapped
            }
            ink.addStroke(stroke, scope: scope)
            draftPoints = []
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

    // MARK: - Canvas Rendering

    private func drawAllStrokes(in context: inout GraphicsContext) {
        let all = ink.strokes(for: scope).filter { s in
            guard let lid = s.layerId else { return true }
            return !hiddenLayerIDs.contains(lid)
        }
        // Highlighter drawn behind pen/pencil strokes (Noteful style).
        for s in all where s.tool == .highlighter {
            renderStroke(s, in: &context)
        }
        for s in all where s.tool != .highlighter {
            renderStroke(s, in: &context)
        }
    }

    private func drawDraftStroke(in context: inout GraphicsContext) {
        guard !draftPoints.isEmpty else { return }
        let draft = InkStroke(
            layerId: activeLayerID,
            tool: ink.activeTool,
            colorPreset: ink.inkColor,
            baseWidth: Double(ink.inkSize.width(for: ink.activeTool)),
            points: draftPoints
        )
        renderStroke(draft, in: &context)
    }

    private func renderStroke(_ stroke: InkStroke, in context: inout GraphicsContext) {
        let pts = stroke.points
        guard !pts.isEmpty else { return }
        let color = stroke.resolvedColor(theme: theme)
        let isSelected = ink.selectedStrokeIDs.contains(stroke.id)
        let screenPts = pts.map { transform.worldToScreen($0.cgPoint) }
        let baseW = CGFloat(stroke.baseWidth) * transform.zoom

        if stroke.tool == .highlighter {
            let path = smoothQuadPath(screenPts)
            context.drawLayer { ctx in
                ctx.opacity = 0.36
                ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: baseW, lineCap: .round, lineJoin: .round))
            }
        } else if stroke.tool == .fountainPen && screenPts.count >= 3 {
            // Velocity & pressure-sensitive variable width segments.
            for i in 0..<(screenPts.count - 1) {
                let p0 = screenPts[i]
                let p1 = screenPts[i + 1]
                let force = CGFloat(pts[i].force)
                let dist = hypot(p1.x - p0.x, p1.y - p0.y)
                let speedFactor = max(0.55, min(1.35, 1.25 - dist * 0.015))
                let w = max(1.2, baseW * (0.6 + force * 0.8) * speedFactor)
                var seg = Path()
                seg.move(to: p0)
                seg.addLine(to: p1)
                context.stroke(seg, with: .color(color), style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
            }
        } else if stroke.tool == .pencil {
            // Graphite textured dual-pass stroke.
            let path = smoothQuadPath(screenPts)
            context.drawLayer { ctx in
                ctx.opacity = 0.72
                ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: baseW, lineCap: .round, lineJoin: .round))
                ctx.opacity = 0.32
                ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: max(1, baseW * 1.35), lineCap: .round, lineJoin: .round, dash: [1.5, 2.0]))
            }
        } else {
            let path = smoothQuadPath(screenPts)
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: baseW, lineCap: .round, lineJoin: .round))
        }

        if isSelected {
            let path = smoothQuadPath(screenPts)
            context.stroke(path, with: .color(Color(hex: "#38BDF8").opacity(0.65)), style: StrokeStyle(lineWidth: baseW + 5, lineCap: .round, lineJoin: .round))
        }
    }

    private func smoothQuadPath(_ pts: [CGPoint]) -> Path {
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

    private func drawDraftLasso(in context: inout GraphicsContext) {
        guard draftLasso.count >= 2 else { return }
        let pts = draftLasso.map { transform.worldToScreen($0) }
        var path = Path()
        path.addLines(pts)
        path.closeSubpath()
        context.fill(path, with: .color(Color(hex: "#38BDF8").opacity(0.10)))
        context.stroke(path, with: .color(Color(hex: "#38BDF8")), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
    }

    private func drawDraftTapePreview(in context: inout GraphicsContext) {
        guard let a = draftTapeOrigin, let b = draftTapeCurrent else { return }
        let sa = transform.worldToScreen(a)
        let sb = transform.worldToScreen(b)
        let rect = CGRect(x: min(sa.x, sb.x), y: min(sa.y, sb.y), width: max(48, abs(sb.x - sa.x)), height: max(24, abs(sb.y - sa.y)))
        context.fill(Path(roundedRect: rect, cornerRadius: 5), with: .color(Color(hex: ink.tapeColorHex).opacity(0.75)))
    }

    private func drawHoverCursor(in context: inout GraphicsContext) {
        guard let pt = ink.hoverLocation, ink.activeTool != .none else { return }
        if ink.activeTool == .laser {
            let r: CGFloat = 7
            let rect = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
            context.fill(Path(ellipseIn: rect), with: .color(ink.laserColor.haloColor.opacity(0.45)))
            context.stroke(Path(ellipseIn: rect), with: .color(ink.laserColor.coreColor), lineWidth: 1.2)
        } else {
            let r = ink.activeTool == .eraser ? 14.0 : max(3.0, ink.inkSize.width(for: ink.activeTool) * transform.zoom * 0.5)
            let rect = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
            context.stroke(Path(ellipseIn: rect), with: .color(Color.white.opacity(0.6)), lineWidth: 1)
        }
    }

    private func drawLasers(in context: inout GraphicsContext, now: TimeInterval) {
        let trails = ink.laserTrailsByScope[scope] ?? []
        for trail in trails {
            let pts = trail.points
            guard !pts.isEmpty else { continue }
            let globalFade: Double = {
                if trail.isActive { return 1.0 }
                guard let ended = trail.endedAt else { return 0.0 }
                return max(0.0, 1.0 - (now - ended) / ink.laserLifetime)
            }()
            guard globalFade > 0.01 else { continue }

            if pts.count >= 2 {
                for i in 0..<(pts.count - 1) {
                    let age = now - pts[i + 1].time
                    let pointFade = trail.isActive ? max(0.0, 1.0 - age / (ink.laserLifetime * 0.85)) : globalFade
                    let alpha = min(globalFade, pointFade)
                    guard alpha > 0.01 else { continue }

                    let progress = Double(i + 1) / Double(max(1, pts.count - 1))
                    let a = transform.worldToScreen(pts[i].point)
                    let b = transform.worldToScreen(pts[i + 1].point)
                    var seg = Path()
                    seg.move(to: a)
                    seg.addLine(to: b)

                    let outerWidth = CGFloat(4.0 + 7.5 * progress)
                    let coreWidth = CGFloat(1.5 + 3.0 * progress)

                    context.drawLayer { ctx in
                        ctx.opacity = alpha * 0.35
                        ctx.stroke(seg, with: .color(trail.color.haloColor), style: StrokeStyle(lineWidth: outerWidth, lineCap: .round))
                        ctx.opacity = alpha * 0.95
                        ctx.stroke(seg, with: .color(trail.color.coreColor), style: StrokeStyle(lineWidth: coreWidth, lineCap: .round))
                    }
                }
            }

            if let tip = pts.last {
                let sTip = transform.worldToScreen(tip.point)
                let outerR: CGFloat = 11
                let coreR: CGFloat = 4
                context.drawLayer { ctx in
                    ctx.opacity = globalFade * 0.42
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: sTip.x - outerR, y: sTip.y - outerR, width: outerR * 2, height: outerR * 2)),
                        with: .color(trail.color.haloColor)
                    )
                    ctx.opacity = globalFade
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: sTip.x - coreR, y: sTip.y - coreR, width: coreR * 2, height: coreR * 2)),
                        with: .color(trail.color.coreColor)
                    )
                }
            }
        }
    }
}
