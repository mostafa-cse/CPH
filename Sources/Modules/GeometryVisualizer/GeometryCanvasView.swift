import Observation
import SwiftUI

@Observable
public final class GeometryStore {
    public var points: [GeoPoint] = []
    public var segments: [GeoSegment] = []
    public var circles: [GeoCircle] = []
    public var selectedPointIDs: Set<UUID> = []
    public var queryPoint: GeoPoint?

    public var activeTool: GeoToolMode = .addPoint
    public var activeColorHex: String = "#38BDF8"
    public var snapInteger: Bool = true
    public var showLabels: Bool = true
    public var isMatrixYDown: Bool = false
    public var closePolygon: Bool = false
    public var rawInputText: String = ""

    public var convexHull: [GeoPoint] = []
    public var closestPair: (GeoPoint, GeoPoint)?
    public var mecCircle: GeoCircle?
    public var intersections: [GeoIntersectionHit] = []
    public var pipResult: GeoPointInPolygonResult?
    public var resultSummary: GeoResultSummary?

    private struct Snapshot: Codable {
        var points: [GeoPoint]
        var segments: [GeoSegment]
        var circles: [GeoCircle]
    }
    private var undoStack: [Snapshot] = []
    private var redoStack: [Snapshot] = []
    private let storageKey: String

    public init(storageKey: String = "geometry_scene_v1", seedPolygon: Bool = true) {
        self.storageKey = storageKey
        if let saved = WorkspaceStore.shared.loadCodable(Snapshot.self, key: storageKey) {
            points = saved.points
            segments = saved.segments
            circles = saved.circles
        } else if seedPolygon {
            let sample = "0 0\n5 0\n6 4\n2 5\n-1 3"
            rawInputText = sample
            let parsed = GeometryAlgorithms.parseRawInput(sample)
            points = parsed.points
            segments = parsed.segments
            circles = parsed.circles
        } else {
            let sample = "-3 1\n1 4\n4 2\n2 -2\n-2 -3"
            rawInputText = sample
            let parsed = GeometryAlgorithms.parseRawInput(sample)
            points = parsed.points
            segments = parsed.segments
            circles = parsed.circles
        }
        syncInputText()
    }

    public func pushUndo() {
        undoStack.append(Snapshot(points: points, segments: segments, circles: circles))
        if undoStack.count > 35 { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    public func undo() {
        guard let prev = undoStack.popLast() else { return }
        redoStack.append(Snapshot(points: points, segments: segments, circles: circles))
        points = prev.points; segments = prev.segments; circles = prev.circles
        clearOverlays()
        syncInputText()
        save()
    }

    public func redo() {
        guard let nxt = redoStack.popLast() else { return }
        undoStack.append(Snapshot(points: points, segments: segments, circles: circles))
        points = nxt.points; segments = nxt.segments; circles = nxt.circles
        clearOverlays()
        syncInputText()
        save()
    }

    public func clearOverlays() {
        convexHull = []
        closestPair = nil
        mecCircle = nil
        intersections = []
        pipResult = nil
        resultSummary = nil
    }

    public func syncInputText() {
        rawInputText = GeometryAlgorithms.serializeInput(points: points, segments: segments, circles: circles)
    }

    public func parseFromRaw(_ text: String) {
        pushUndo()
        rawInputText = text
        let parsed = GeometryAlgorithms.parseRawInput(text)
        points = parsed.points
        segments = parsed.segments
        circles = parsed.circles
        clearOverlays()
        save()
    }

    public func addPoint(x: Double, y: Double) {
        pushUndo()
        let sx = snapInteger ? x.rounded() : (x * 100).rounded() / 100
        let sy = snapInteger ? y.rounded() : (y * 100).rounded() / 100
        let lbl = GeometryAlgorithms.alphabetLabel(for: points.count)
        points.append(GeoPoint(x: sx, y: sy, label: lbl, colorHex: activeColorHex))
        clearOverlays()
        syncInputText()
        save()
    }

    public func transform(_ op: String) {
        guard !points.isEmpty else { return }
        pushUndo()
        switch op {
        case "center":
            let cx = (points.map(\.x).reduce(0, +) / Double(points.count)).rounded()
            let cy = (points.map(\.y).reduce(0, +) / Double(points.count)).rounded()
            for i in points.indices { points[i].x -= cx; points[i].y -= cy }
        case "rot90":
            for i in points.indices {
                let nx = points[i].y, ny = -points[i].x
                points[i].x = nx; points[i].y = ny
            }
        case "flipX":
            for i in points.indices { points[i].x = -points[i].x }
        case "flipY":
            for i in points.indices { points[i].y = -points[i].y }
        default: break
        }
        clearOverlays()
        syncInputText()
        save()
    }

    public func addRandomPoints(count: Int = 7) {
        pushUndo()
        for _ in 0..<count {
            let x = Double(Int.random(in: -7...7))
            let y = Double(Int.random(in: -5...5))
            points.append(GeoPoint(x: x, y: y, label: GeometryAlgorithms.alphabetLabel(for: points.count)))
        }
        clearOverlays()
        syncInputText()
        save()
    }

    public func save() {
        WorkspaceStore.shared.saveCodable(Snapshot(points: points, segments: segments, circles: circles), key: storageKey)
    }
}

public struct GeometryCanvasView: View {
    @Bindable public var store: GeometryStore
    @Bindable public var ink: InkController
    @Bindable public var workspace: AppWorkspaceState
    public let variant: GeoPlaneVariant

    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var viewportTransform = CanvasViewportTransform(pan: .zero, zoom: 1.0)
    @State private var hasCenteredOnce = false
    @State private var lastPanDrag: CGSize = .zero
    @State private var basePinchZoom: CGFloat?
    @State private var manualX: Double = 0
    @State private var manualY: Double = 0
    @State private var manualR: Double = 3
    @State private var draftSegStart: GeoPoint?
    @State private var draftSegEndWorld: CGPoint?
    @State private var draftCircleCenter: GeoPoint?
    @State private var draftCircleRadius: Double = 0
    @State private var cursorWorld: CGPoint = .zero
    @State private var canvasSize: CGSize = CGSize(width: 800, height: 600)
    @State private var isInspectorSheetPresented = false

    private let basePixelsPerUnit: CGFloat = 40.0
    private var inkScope: String {
        (variant == .points || workspace.syncPointsAndGeometry) ? "points_canvas" : "geometry_canvas"
    }

    public init(store: GeometryStore, ink: InkController, workspace: AppWorkspaceState, variant: GeoPlaneVariant) {
        self.store = store
        self.ink = ink
        self.workspace = workspace
        self.variant = variant
    }

    private var palette: CPHPalette { workspace.palette }
    private var isCompactWidth: Bool { sizeClass == .compact }

    public var body: some View {
        HStack(spacing: 0) {
            if workspace.isSidebarVisible && !isCompactWidth {
                sidebarContent
                    .frame(width: 320)
                Divider().overlay(palette.border)
            }

            ZStack {
                palette.canvasBackground.ignoresSafeArea()
                planeStage

                VStack {
                    if ink.activeTool != .none {
                        WhiteboardToolbarView(ink: ink, scope: inkScope, theme: workspace.themeMode)
                    } else {
                        topToolBar
                    }
                    Spacer()
                }
                .padding(.top, workspace.isFullDisplayMode ? 52 : 10)
                .padding(.horizontal, 12)

                VStack {
                    Spacer()
                    if let res = store.resultSummary {
                        resultBanner(res)
                            .padding(.horizontal, 14)
                    }
                    HStack {
                        Text(String(format: "X: %.2f, Y: %.2f · %.1f×", cursorWorld.x, cursorWorld.y, viewportTransform.zoom))
                            .font(CPHFont.mono(11, weight: .medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(.ultraThinMaterial, in: Capsule())
                        Spacer()
                        zoomPill
                    }
                    .padding(12)
                }
            }
        }
        .sheet(isPresented: $isInspectorSheetPresented) {
            NavigationStack {
                sidebarContent
                    .navigationTitle(variant == .points ? "Points Inspector" : "Geometry Inspector")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { isInspectorSheetPresented = false }
                        }
                    }
            }
        }
    }

    // MARK: - Sidebar

    private var sidebarContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Input & Export
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("COORDINATE INPUT (\(store.points.count) pts)")
                            .font(CPHFont.mono(11, weight: .bold))
                            .foregroundStyle(palette.textMuted)
                        Spacer()
                        Menu("Export") {
                            Button("Copy C++ Points") {
                                PlatformClipboard.copy(GeometryAlgorithms.exportCppPoints(store.points))
                                workspace.showToast("Copied C++ Point vector", kind: .success)
                            }
                            Button("Send Snapshot to Notebook") { exportSnapshotToNotebook() }
                        }
                        .font(.caption.weight(.semibold))
                    }

                    TextEditor(text: Binding(
                        get: { store.rawInputText },
                        set: { store.parseFromRaw($0) }
                    ))
                    .font(CPHFont.mono(12))
                    .frame(height: 112)
                    .padding(6)
                    .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.border, lineWidth: 1))
                    .scrollContentBackground(.hidden)

                    HStack(spacing: 6) {
                        Button("Undo") { store.undo() }
                        Button("Redo") { store.redo() }
                        Button("Random") { store.addRandomPoints() }
                        Button("Clear", role: .destructive) {
                            store.pushUndo()
                            store.points = []; store.segments = []; store.circles = []
                            store.queryPoint = nil
                            store.clearOverlays()
                            store.syncInputText()
                            store.save()
                        }
                    }
                    .buttonStyle(.bordered).controlSize(.small)
                }

                Divider().overlay(palette.border)

                // Quick Add Point / Circle
                VStack(alignment: .leading, spacing: 8) {
                    Text("ADD POINT / CIRCLE")
                        .font(CPHFont.mono(11, weight: .bold))
                        .foregroundStyle(palette.textMuted)
                    HStack(spacing: 6) {
                        TextField("x", value: $manualX, format: .number).textFieldStyle(.roundedBorder)
                        TextField("y", value: $manualY, format: .number).textFieldStyle(.roundedBorder)
                        Button("+ Pt") { store.addPoint(x: manualX, y: manualY) }
                            .buttonStyle(.borderedProminent).controlSize(.small)
                    }
                    .font(CPHFont.mono(11))

                    HStack(spacing: 6) {
                        TextField("r", value: $manualR, format: .number).textFieldStyle(.roundedBorder)
                        Button("+ Circle") {
                            store.pushUndo()
                            store.circles.append(GeoCircle(cx: manualX, cy: manualY, r: max(0.1, manualR), colorHex: store.activeColorHex))
                            store.syncInputText()
                            store.save()
                        }
                        .buttonStyle(.bordered).controlSize(.small)
                    }
                    .font(CPHFont.mono(11))

                    HStack(spacing: 6) {
                        ForEach(["#38BDF8", "#10B981", "#F59E0B", "#F43F5E", "#A855F7", "#14B8A6"], id: \.self) { hex in
                            Button {
                                store.activeColorHex = hex
                            } label: {
                                Circle().fill(Color(hex: hex)).frame(width: 20, height: 20)
                                    .overlay(Circle().stroke(store.activeColorHex == hex ? Color.white : Color.clear, lineWidth: 2))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider().overlay(palette.border)

                // Plane Options & Live Metrics
                VStack(alignment: .leading, spacing: 8) {
                    Text("PLANE & METRICS")
                        .font(CPHFont.mono(11, weight: .bold))
                        .foregroundStyle(palette.textMuted)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 120))], spacing: 6) {
                        Toggle("Snap Integer", isOn: $store.snapInteger).toggleStyle(.button).controlSize(.small)
                        Toggle("Labels", isOn: $store.showLabels).toggleStyle(.button).controlSize(.small)
                        Toggle("Y-Down Matrix", isOn: $store.isMatrixYDown).toggleStyle(.button).controlSize(.small)
                        Toggle("Close Polygon", isOn: $store.closePolygon).toggleStyle(.button).controlSize(.small)
                        Toggle("Sync Pts↔Geo", isOn: $workspace.syncPointsAndGeometry).toggleStyle(.button).controlSize(.small)
                    }

                    if store.points.count >= 2 {
                        let a = store.points[store.points.count - 2]
                        let b = store.points[store.points.count - 1]
                        let l2 = hypot(b.x - a.x, b.y - a.y)
                        let l1 = abs(b.x - a.x) + abs(b.y - a.y)
                        let linf = max(abs(b.x - a.x), abs(b.y - a.y))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Last Pair \(a.label)→\(b.label): L₂=\(String(format: "%.3f", l2)), L₁=\(GeometryAlgorithms.formatNum(l1)), L∞=\(GeometryAlgorithms.formatNum(linf))")
                                .font(CPHFont.mono(10))
                            if store.points.count >= 3 {
                                let m = GeometryAlgorithms.calcPolygonMetrics(store.points, isMatrixYDown: store.isMatrixYDown)
                                Text("Polygon: Area=\(String(format: "%.2f", m.area)) (\(m.orientation)) · Pick's B=\(m.boundaryLattice), I=\(GeometryAlgorithms.formatNum(m.interiorLattice))")
                                    .font(CPHFont.mono(10))
                            }
                        }
                        .padding(8)
                        .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
                    }
                }

                Divider().overlay(palette.border)

                // Point Transforms & Computational Geometry Solvers
                VStack(alignment: .leading, spacing: 8) {
                    Text(variant == .points ? "POINT TRANSFORMS & ALGOS" : "GEOMETRY ALGORITHMS")
                        .font(CPHFont.mono(11, weight: .bold))
                        .foregroundStyle(palette.textMuted)

                    HStack(spacing: 6) {
                        Button("Center") { store.transform("center") }
                        Button("Rot 90°") { store.transform("rot90") }
                        Button("Flip X") { store.transform("flipX") }
                        Button("Flip Y") { store.transform("flipY") }
                    }
                    .buttonStyle(.bordered).controlSize(.small)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 132))], spacing: 6) {
                        Button("Convex Hull") {
                            if let res = GeometryAlgorithms.computeConvexHull(store.points, includeCollinear: false) {
                                store.convexHull = res.hull
                                store.resultSummary = res.summary
                            } else {
                                workspace.showToast("Need ≥ 3 points", kind: .warning)
                            }
                        }
                        Button("Collinear Hull") {
                            if let res = GeometryAlgorithms.computeConvexHull(store.points, includeCollinear: true) {
                                store.convexHull = res.hull
                                store.resultSummary = res.summary
                            }
                        }
                        Button("Polygon & Pick's") {
                            let poly = store.points
                            guard poly.count >= 3 else {
                                workspace.showToast("Need ≥ 3 points", kind: .warning); return
                            }
                            let m = GeometryAlgorithms.calcPolygonMetrics(poly, isMatrixYDown: store.isMatrixYDown)
                            store.closePolygon = true
                            store.resultSummary = GeoResultSummary(
                                title: "Polygon Area & Pick's Theorem",
                                lines: [
                                    String(format: "Shoelace Area: %.2f (%@) | Perim: %.3f", m.area, m.orientation, m.perimeter),
                                    "Pick's: B = \(m.boundaryLattice) boundary, I = \(GeometryAlgorithms.formatNum(m.interiorLattice)) interior"
                                ]
                            )
                        }
                        Button("Closest Pair") {
                            if let res = GeometryAlgorithms.computeClosestPair(store.points) {
                                store.closestPair = res.pair
                                store.resultSummary = res.summary
                            }
                        }
                        Button("Min Enclosing Circle") {
                            if let res = GeometryAlgorithms.computeMinEnclosingCircle(store.points) {
                                store.mecCircle = res.circle
                                store.resultSummary = res.summary
                            }
                        }
                        Button("Seg Intersections") {
                            let res = GeometryAlgorithms.computeSegmentIntersections(
                                segments: store.segments,
                                polygonPoints: store.points,
                                closePolygon: store.closePolygon
                            )
                            store.intersections = res.hits
                            store.resultSummary = res.summary
                        }
                        Button("Point in Polygon") {
                            let q = store.queryPoint ?? store.points.last
                            let poly = store.queryPoint != nil ? store.points : Array(store.points.dropLast())
                            if let q, let res = GeometryAlgorithms.computePointInPolygon(query: q, polygon: poly) {
                                store.pipResult = res.result
                                store.resultSummary = res.summary
                            } else {
                                workspace.showToast("Use Query Q tool or add ≥ 4 points", kind: .info)
                            }
                        }
                        Button("Polar Sort (CCW)") {
                            guard store.points.count >= 2 else { return }
                            store.pushUndo()
                            let pivot = store.queryPoint ?? GeoPoint(x: 0, y: 0, label: "O")
                            let res = GeometryAlgorithms.polarSort(store.points, pivot: pivot)
                            store.points = res.sorted
                            store.resultSummary = res.summary
                            store.syncInputText()
                            store.save()
                        }
                    }
                    .buttonStyle(.bordered).controlSize(.small)
                }
            }
            .padding(12)
        }
        .background(palette.sidebarBackground)
    }

    // MARK: - Top Bar & Coordinate Plane Stage

    private var topToolBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                if isCompactWidth || !workspace.isSidebarVisible {
                    Button {
                        if isCompactWidth { isInspectorSheetPresented = true } else { workspace.isSidebarVisible = true }
                    } label: { Image(systemName: "sidebar.left") }
                    .buttonStyle(.bordered).controlSize(.small)
                }

                ForEach(GeoToolMode.allCases) { mode in
                    Button(mode.title) { store.activeTool = mode }
                        .buttonStyle(.bordered)
                        .tint(store.activeTool == mode ? palette.accent : palette.textSecondary)
                        .controlSize(.small)
                }

                Divider().frame(height: 16)
                Button { ink.selectTool(.fountainPen) } label: { Image(systemName: "pencil.tip") }
                    .buttonStyle(.borderless)
                    .help("Pen / Pencil")
                Button { ink.selectTool(.lasso) } label: { Image(systemName: "lasso") }
                    .buttonStyle(.borderless)
                    .help("Ink Lasso")
                Button { ink.selectTool(.laser) } label: {
                    Image(systemName: "laser.burst").foregroundStyle(Color(hex: "#F43F5E"))
                }
                .buttonStyle(.borderless)
                .help("Laser Pointer")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .frame(maxWidth: 660)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
    }

    private func unitToScreen(_ wx: Double, _ wy: Double) -> CGPoint {
        let s = Double(basePixelsPerUnit * viewportTransform.zoom)
        let sy = store.isMatrixYDown ? wy * s : -wy * s
        return CGPoint(x: Double(viewportTransform.pan.width) + wx * s, y: Double(viewportTransform.pan.height) + sy)
    }

    private func screenToUnit(_ pt: CGPoint) -> CGPoint {
        let s = Double(basePixelsPerUnit * viewportTransform.zoom)
        let wx = (Double(pt.x) - Double(viewportTransform.pan.width)) / s
        let rawY = (Double(pt.y) - Double(viewportTransform.pan.height)) / s
        let wy = store.isMatrixYDown ? rawY : -rawY
        return CGPoint(x: wx, y: wy)
    }

    private var planeStage: some View {
        GeometryReader { geo in
            ZStack {
                planeDrawingLayer
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { val in
                                let u = screenToUnit(val.location)
                                cursorWorld = CGPoint(
                                    x: store.snapInteger ? u.x.rounded() : u.x,
                                    y: store.snapInteger ? u.y.rounded() : u.y
                                )
                                if lastPanDrag == .zero && draftSegStart == nil && draftCircleCenter == nil {
                                    switch store.activeTool {
                                    case .addSegment:
                                        let su = screenToUnit(val.startLocation)
                                        let sx = Double(store.snapInteger ? su.x.rounded() : su.x)
                                        let sy = Double(store.snapInteger ? su.y.rounded() : su.y)
                                        draftSegStart = GeoPoint(x: sx, y: sy, label: GeometryAlgorithms.alphabetLabel(for: store.points.count))
                                        draftSegEndWorld = CGPoint(x: sx, y: sy)
                                    case .drawCircle:
                                        let su = screenToUnit(val.startLocation)
                                        let sx = Double(store.snapInteger ? su.x.rounded() : su.x)
                                        let sy = Double(store.snapInteger ? su.y.rounded() : su.y)
                                        draftCircleCenter = GeoPoint(x: sx, y: sy, label: "C")
                                        draftCircleRadius = 0
                                    default:
                                        lastPanDrag = val.translation
                                    }
                                } else if draftSegStart != nil {
                                    draftSegEndWorld = cursorWorld
                                } else if let c = draftCircleCenter {
                                    draftCircleRadius = hypot(Double(u.x) - c.x, Double(u.y) - c.y)
                                } else {
                                    let dx = val.translation.width - lastPanDrag.width
                                    let dy = val.translation.height - lastPanDrag.height
                                    lastPanDrag = val.translation
                                    viewportTransform.pan.width += dx
                                    viewportTransform.pan.height += dy
                                }
                            }
                            .onEnded { val in
                                let dist = hypot(val.translation.width, val.translation.height)
                                let u = screenToUnit(val.location)
                                let sx = Double(store.snapInteger ? u.x.rounded() : (u.x * 100).rounded() / 100)
                                let sy = Double(store.snapInteger ? u.y.rounded() : (u.y * 100).rounded() / 100)

                                if let start = draftSegStart, let end = draftSegEndWorld, hypot(Double(end.x) - start.x, Double(end.y) - start.y) > 0.05 {
                                    store.pushUndo()
                                    let p2 = GeoPoint(x: Double(end.x), y: Double(end.y), label: GeometryAlgorithms.alphabetLabel(for: store.points.count + 1))
                                    store.segments.append(GeoSegment(p1: start, p2: p2, colorHex: store.activeColorHex))
                                    store.syncInputText(); store.save()
                                } else if let center = draftCircleCenter, draftCircleRadius > 0.1 {
                                    store.pushUndo()
                                    let r = store.snapInteger ? max(1, draftCircleRadius.rounded()) : (draftCircleRadius * 100).rounded() / 100
                                    store.circles.append(GeoCircle(cx: center.x, cy: center.y, r: r, colorHex: store.activeColorHex))
                                    store.syncInputText(); store.save()
                                } else if dist < 6 {
                                    switch store.activeTool {
                                    case .addPoint:
                                        store.addPoint(x: sx, y: sy)
                                    case .queryPoint:
                                        store.queryPoint = GeoPoint(x: sx, y: sy, label: "Q")
                                    case .erase:
                                        if let hitIdx = store.points.firstIndex(where: {
                                            let s = unitToScreen($0.x, $0.y)
                                            return hypot(s.x - val.location.x, s.y - val.location.y) <= 18
                                        }) {
                                            store.pushUndo()
                                            store.points.remove(at: hitIdx)
                                            store.clearOverlays(); store.syncInputText(); store.save()
                                        }
                                    case .select:
                                        if let hit = store.points.first(where: {
                                            let s = unitToScreen($0.x, $0.y)
                                            return hypot(s.x - val.location.x, s.y - val.location.y) <= 18
                                        }) {
                                            if store.selectedPointIDs.contains(hit.id) {
                                                store.selectedPointIDs.remove(hit.id)
                                            } else {
                                                store.selectedPointIDs.insert(hit.id)
                                            }
                                        }
                                    default: break
                                    }
                                }
                                lastPanDrag = .zero
                                draftSegStart = nil; draftSegEndWorld = nil
                                draftCircleCenter = nil; draftCircleRadius = 0
                            }
                    )
                    .gesture(
                        MagnifyGesture()
                            .onChanged { val in
                                if basePinchZoom == nil { basePinchZoom = viewportTransform.zoom }
                                viewportTransform.zoom = min(5.0, max(0.25, (basePinchZoom ?? 1.0) * val.magnification))
                            }
                            .onEnded { _ in basePinchZoom = nil }
                    )

                WorldInkOverlayView(ink: ink, scope: inkScope, theme: workspace.themeMode, transform: viewportTransform)
            }
            .onAppear {
                canvasSize = geo.size
                if !hasCenteredOnce {
                    viewportTransform.pan = CGSize(width: geo.size.width * 0.5, height: geo.size.height * 0.5)
                    hasCenteredOnce = true
                }
            }
            .onChange(of: geo.size) { _, newSize in
                canvasSize = newSize
            }
        }
    }

    private var planeDrawingLayer: some View {
        Canvas { context, size in
            let pxPerUnit = basePixelsPerUnit * viewportTransform.zoom
            let stepUnits: Double = pxPerUnit < 16 ? 5 : (pxPerUnit > 90 ? 0.5 : 1)
            let topLeftU = screenToUnit(.zero)
            let botRightU = screenToUnit(CGPoint(x: size.width, y: size.height))
            let minX = Int(floor(min(topLeftU.x, botRightU.x) / stepUnits)) - 1
            let maxX = Int(ceil(max(topLeftU.x, botRightU.x) / stepUnits)) + 1
            let minY = Int(floor(min(topLeftU.y, botRightU.y) / stepUnits)) - 1
            let maxY = Int(ceil(max(topLeftU.y, botRightU.y) / stepUnits)) + 1

            // Grid lines
            for i in minX...maxX {
                let wx = Double(i) * stepUnits
                let sx = unitToScreen(wx, 0).x
                var p = Path(); p.move(to: CGPoint(x: sx, y: 0)); p.addLine(to: CGPoint(x: sx, y: size.height))
                let isOrigin = abs(wx) < 1e-9
                context.stroke(p, with: .color(isOrigin ? palette.textMuted : palette.gridLineMinor), lineWidth: isOrigin ? 1.5 : 0.7)
                if !isOrigin && abs(wx.rounded() - wx) < 1e-6 {
                    context.draw(Text("\(Int(wx.rounded()))").font(CPHFont.mono(9)).foregroundStyle(palette.textMuted),
                                 at: CGPoint(x: sx, y: min(max(12, viewportTransform.pan.height + 12), size.height - 12)))
                }
            }
            for j in minY...maxY {
                let wy = Double(j) * stepUnits
                let sy = unitToScreen(0, wy).y
                var p = Path(); p.move(to: CGPoint(x: 0, y: sy)); p.addLine(to: CGPoint(x: size.width, y: sy))
                let isOrigin = abs(wy) < 1e-9
                context.stroke(p, with: .color(isOrigin ? palette.textMuted : palette.gridLineMinor), lineWidth: isOrigin ? 1.5 : 0.7)
                if !isOrigin && abs(wy.rounded() - wy) < 1e-6 {
                    context.draw(Text("\(Int(wy.rounded()))").font(CPHFont.mono(9)).foregroundStyle(palette.textMuted),
                                 at: CGPoint(x: min(max(16, viewportTransform.pan.width - 14), size.width - 16), y: sy))
                }
            }

            // Polygon Outline
            if store.closePolygon && store.points.count >= 3 {
                var poly = Path()
                for (i, pt) in store.points.enumerated() {
                    let s = unitToScreen(pt.x, pt.y)
                    if i == 0 { poly.move(to: s) } else { poly.addLine(to: s) }
                }
                poly.closeSubpath()
                context.fill(poly, with: .color(palette.accent.opacity(0.10)))
                context.stroke(poly, with: .color(palette.accent.opacity(0.7)), lineWidth: 2)
            }

            // Convex Hull Overlay
            if store.convexHull.count >= 3 {
                var hullPath = Path()
                for (i, pt) in store.convexHull.enumerated() {
                    let s = unitToScreen(pt.x, pt.y)
                    if i == 0 { hullPath.move(to: s) } else { hullPath.addLine(to: s) }
                }
                hullPath.closeSubpath()
                context.fill(hullPath, with: .color(Color(hex: "#10B981").opacity(0.14)))
                context.stroke(hullPath, with: .color(Color(hex: "#10B981")), lineWidth: 2.6)
            }

            // Circles + MEC Overlay
            for circle in store.circles {
                let c = unitToScreen(circle.cx, circle.cy)
                let rPx = CGFloat(circle.r) * pxPerUnit
                let rect = CGRect(x: c.x - rPx, y: c.y - rPx, width: rPx * 2, height: rPx * 2)
                let col = Color(hex: circle.colorHex ?? "#A855F7")
                context.fill(Path(ellipseIn: rect), with: .color(col.opacity(0.08)))
                context.stroke(Path(ellipseIn: rect), with: .color(col), lineWidth: 2)
            }
            if let mec = store.mecCircle {
                let c = unitToScreen(mec.cx, mec.cy)
                let rPx = CGFloat(mec.r) * pxPerUnit
                let rect = CGRect(x: c.x - rPx, y: c.y - rPx, width: rPx * 2, height: rPx * 2)
                context.stroke(Path(ellipseIn: rect), with: .color(Color(hex: "#F59E0B")), style: StrokeStyle(lineWidth: 2.2, dash: [6, 4]))
            }
            if let dc = draftCircleCenter, draftCircleRadius > 0 {
                let c = unitToScreen(dc.x, dc.y)
                let rPx = CGFloat(draftCircleRadius) * pxPerUnit
                let rect = CGRect(x: c.x - rPx, y: c.y - rPx, width: rPx * 2, height: rPx * 2)
                context.stroke(Path(ellipseIn: rect), with: .color(palette.accent), style: StrokeStyle(lineWidth: 1.8, dash: [5, 4]))
            }

            // Segments
            for seg in store.segments {
                let a = unitToScreen(seg.p1.x, seg.p1.y)
                let b = unitToScreen(seg.p2.x, seg.p2.y)
                var p = Path(); p.move(to: a); p.addLine(to: b)
                context.stroke(p, with: .color(Color(hex: seg.colorHex ?? "#38BDF8")), lineWidth: 2.2)
            }
            if let s = draftSegStart, let e = draftSegEndWorld {
                var p = Path(); p.move(to: unitToScreen(s.x, s.y)); p.addLine(to: unitToScreen(Double(e.x), Double(e.y)))
                context.stroke(p, with: .color(palette.accent), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
            }

            // Closest Pair Bridge
            if let pair = store.closestPair {
                var p = Path()
                p.move(to: unitToScreen(pair.0.x, pair.0.y))
                p.addLine(to: unitToScreen(pair.1.x, pair.1.y))
                context.stroke(p, with: .color(Color(hex: "#F43F5E")), style: StrokeStyle(lineWidth: 2.5, dash: [5, 3]))
            }

            // Intersections
            for hit in store.intersections {
                let s = unitToScreen(hit.x, hit.y)
                let r: CGFloat = 6
                context.fill(Path(ellipseIn: CGRect(x: s.x - r, y: s.y - r, width: r * 2, height: r * 2)), with: .color(Color(hex: "#F43F5E")))
            }

            // Points
            for pt in store.points {
                let s = unitToScreen(pt.x, pt.y)
                let selected = store.selectedPointIDs.contains(pt.id)
                let r: CGFloat = selected ? 7.5 : 5.5
                let col = Color(hex: pt.colorHex ?? "#38BDF8")
                context.fill(Path(ellipseIn: CGRect(x: s.x - r, y: s.y - r, width: r * 2, height: r * 2)), with: .color(col))
                if selected {
                    context.stroke(Path(ellipseIn: CGRect(x: s.x - 10, y: s.y - 10, width: 20, height: 20)), with: .color(Color.white), lineWidth: 1.5)
                }
                if store.showLabels {
                    let prefix = pt.polarIdx.map { "#\($0) " } ?? ""
                    let lbl = "\(prefix)\(pt.label)(\(GeometryAlgorithms.formatNum(pt.x)),\(GeometryAlgorithms.formatNum(pt.y)))"
                    context.draw(Text(lbl).font(CPHFont.mono(10, weight: .semibold)).foregroundStyle(palette.textPrimary),
                                 at: CGPoint(x: s.x, y: s.y - 14))
                }
            }

            // Query Point Q
            if let q = store.queryPoint {
                let s = unitToScreen(q.x, q.y)
                let rect = CGRect(x: s.x - 7, y: s.y - 7, width: 14, height: 14)
                context.fill(Path(ellipseIn: rect), with: .color(Color(hex: "#FBBF24")))
                context.draw(Text("Q").font(CPHFont.mono(10, weight: .bold)).foregroundStyle(Color(hex: "#FBBF24")),
                             at: CGPoint(x: s.x, y: s.y - 14))
            }
        }
    }

    private func resultBanner(_ res: GeoResultSummary) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(res.title).font(.subheadline.weight(.bold)).foregroundStyle(palette.accent)
                Spacer()
                Button { store.clearOverlays() } label: { Image(systemName: "xmark") }.buttonStyle(.borderless)
            }
            ForEach(res.lines, id: \.self) { line in
                Text(line).font(CPHFont.mono(11)).foregroundStyle(palette.textPrimary)
            }
        }
        .padding(10)
        .frame(maxWidth: 560)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.border, lineWidth: 1))
    }

    private var zoomPill: some View {
        HStack(spacing: 6) {
            Button { viewportTransform.zoom = max(0.25, viewportTransform.zoom - 0.2) } label: { Image(systemName: "minus") }
            Button { viewportTransform.zoom = min(5.0, viewportTransform.zoom + 0.2) } label: { Image(systemName: "plus") }
            Button("0,0") {
                viewportTransform.zoom = 1.0
                viewportTransform.pan = CGSize(width: canvasSize.width * 0.5, height: canvasSize.height * 0.5)
            }
            .font(CPHFont.mono(11, weight: .semibold))
        }
        .buttonStyle(.borderless)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
    }

    @MainActor
    private func exportSnapshotToNotebook() {
        let saved = viewportTransform
        viewportTransform = CanvasViewportTransform(pan: CGSize(width: 320, height: 210), zoom: 0.9)
        let png = SnapshotExporter.renderPNG(
            view: planeDrawingLayer.frame(width: 640, height: 420).background(palette.canvasBackground)
        )
        viewportTransform = saved
        workspace.pendingSnapshot = VisualizerSnapshotPayload(
            sourceModule: variant == .points ? .points : .geometry,
            title: variant == .points ? "Points Plane" : "Geometry Plane",
            summary: "\(store.points.count) pts, \(store.segments.count) segs, \(store.circles.count) circles",
            pngData: png
        )
        workspace.activeModule = .notebooks
    }
}
