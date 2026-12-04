import Observation
import SwiftUI
#if os(macOS)
import AppKit
#endif

@Observable
public final class GeometryStore {
    public var points: [GeoPoint] = []
    public var segments: [GeoSegment] = []
    public var circles: [GeoCircle] = []
    public var notes: [GeoCanvasNote] = []

    public var selectedPointIDsOrdered: [UUID] = []
    public var selectedSegmentID: UUID?
    public var selectedCircleID: UUID?

    public var activeColorHex: String = "#38BDF8"
    public var snapInteger: Bool = true
    public var showLabels: Bool = true
    public var isMatrixYDown: Bool = false
    public var closePolygon: Bool = false
    public var rawInputText: String = ""

    private struct Snapshot: Codable {
        var points: [GeoPoint]
        var segments: [GeoSegment]
        var circles: [GeoCircle]
    }
    private var undoStack: [Snapshot] = []
    private var redoStack: [Snapshot] = []
    private let maxUndo = 45
    private let storageKey: String
    private let notesStorageKey = "points_canvas_notes_v1"

    public init(storageKey: String = "points_scene_v1", seedPolygon: Bool = false) {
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
        }
        if let savedNotes = WorkspaceStore.shared.loadCodable([GeoCanvasNote].self, key: notesStorageKey) {
            notes = savedNotes
        }
        syncInputText()
    }

    public var canUndo: Bool { !undoStack.isEmpty }
    public var canRedo: Bool { !redoStack.isEmpty }

    public var selectedPoints: [GeoPoint] {
        let map = Dictionary(uniqueKeysWithValues: points.map { ($0.id, $0) })
        return selectedPointIDsOrdered.compactMap { map[$0] }
    }

    public func pushUndo() {
        undoStack.append(Snapshot(points: points, segments: segments, circles: circles))
        if undoStack.count > maxUndo { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    public func undo() {
        guard let prev = undoStack.popLast() else { return }
        redoStack.append(Snapshot(points: points, segments: segments, circles: circles))
        points = prev.points
        segments = prev.segments
        circles = prev.circles
        selectedPointIDsOrdered.removeAll()
        selectedSegmentID = nil
        selectedCircleID = nil
        syncInputText()
        save()
    }

    public func redo() {
        guard let nxt = redoStack.popLast() else { return }
        undoStack.append(Snapshot(points: points, segments: segments, circles: circles))
        points = nxt.points
        segments = nxt.segments
        circles = nxt.circles
        selectedPointIDsOrdered.removeAll()
        selectedSegmentID = nil
        selectedCircleID = nil
        syncInputText()
        save()
    }

    public func clearSelection() {
        selectedPointIDsOrdered.removeAll()
        selectedSegmentID = nil
        selectedCircleID = nil
    }

    public func syncInputText() {
        rawInputText = GeometryAlgorithms.serializeInput(points: points, segments: segments, circles: circles)
    }

    public func parseFromRaw(_ text: String, recordUndo: Bool = true) {
        if recordUndo { pushUndo() }
        rawInputText = text
        let parsed = GeometryAlgorithms.parseRawInput(text)

        // Preserve custom colors for points matching coordinates
        var remainingOld = points
        var nextPts: [GeoPoint] = []
        for p in parsed.points {
            if let idx = remainingOld.firstIndex(where: { abs($0.x - p.x) < 1e-6 && abs($0.y - p.y) < 1e-6 }) {
                var kept = remainingOld.remove(at: idx)
                kept.label = p.label
                nextPts.append(kept)
            } else {
                var fresh = p
                fresh.colorHex = "#38BDF8"
                nextPts.append(fresh)
            }
        }
        points = nextPts

        // Remap segments cleanly to current point IDs
        var nextSegs: [GeoSegment] = []
        for s in parsed.segments {
            let mp1 = points.first { abs($0.x - s.p1.x) < 1e-6 && abs($0.y - s.p1.y) < 1e-6 } ?? s.p1
            let mp2 = points.first { abs($0.x - s.p2.x) < 1e-6 && abs($0.y - s.p2.y) < 1e-6 } ?? s.p2
            let oldColor = segments.first {
                (abs($0.p1.x - mp1.x) < 1e-6 && abs($0.p1.y - mp1.y) < 1e-6 && abs($0.p2.x - mp2.x) < 1e-6 && abs($0.p2.y - mp2.y) < 1e-6) ||
                (abs($0.p1.x - mp2.x) < 1e-6 && abs($0.p1.y - mp2.y) < 1e-6 && abs($0.p2.x - mp1.x) < 1e-6 && abs($0.p2.y - mp1.y) < 1e-6)
            }?.colorHex
            nextSegs.append(GeoSegment(p1: mp1, p2: mp2, colorHex: oldColor))
        }
        segments = nextSegs

        circles = parsed.circles.enumerated().map { idx, c in
            var copy = c
            if idx < circles.count, abs(circles[idx].cx - c.cx) < 1e-6, abs(circles[idx].cy - c.cy) < 1e-6 {
                copy.colorHex = circles[idx].colorHex
            }
            return copy
        }

        let validPtIDs = Set(points.map(\.id))
        selectedPointIDsOrdered = selectedPointIDsOrdered.filter { validPtIDs.contains($0) }
        save()
    }

    @discardableResult
    public func addPoint(x: Double, y: Double, syncText: Bool = true, recordUndo: Bool = true) -> GeoPoint {
        if recordUndo { pushUndo() }
        let sx = snapInteger ? x.rounded() : (x * 100).rounded() / 100
        let sy = snapInteger ? y.rounded() : (y * 100).rounded() / 100
        let lbl = GeometryAlgorithms.alphabetLabel(for: points.count)
        let pt = GeoPoint(x: sx, y: sy, label: lbl, colorHex: activeColorHex)
        points.append(pt)
        if syncText { syncInputText() }
        save()
        return pt
    }

    @discardableResult
    public func addSegment(between a: GeoPoint, and b: GeoPoint, recordUndo: Bool = true) -> GeoSegment? {
        guard a.id != b.id else { return nil }
        let exists = segments.contains {
            ($0.p1.id == a.id && $0.p2.id == b.id) || ($0.p1.id == b.id && $0.p2.id == a.id)
        }
        guard !exists else { return nil }
        if recordUndo { pushUndo() }
        let seg = GeoSegment(p1: a, p2: b, colorHex: activeColorHex)
        segments.append(seg)
        syncInputText()
        save()
        return seg
    }

    @discardableResult
    public func addCircle(cx: Double, cy: Double, r: Double, alsoAddCenter: Bool = false, recordUndo: Bool = true) -> GeoCircle {
        if recordUndo { pushUndo() }
        let sx = snapInteger ? cx.rounded() : (cx * 100).rounded() / 100
        let sy = snapInteger ? cy.rounded() : (cy * 100).rounded() / 100
        let sr = snapInteger ? max(1, r.rounded()) : max(0.1, (r * 100).rounded() / 100)
        if alsoAddCenter && !points.contains(where: { abs($0.x - sx) < 1e-6 && abs($0.y - sy) < 1e-6 }) {
            let pt = GeoPoint(x: sx, y: sy, label: GeometryAlgorithms.alphabetLabel(for: points.count), colorHex: activeColorHex)
            points.append(pt)
        }
        let c = GeoCircle(cx: sx, cy: sy, r: sr, colorHex: activeColorHex)
        circles.append(c)
        selectedCircleID = c.id
        selectedSegmentID = nil
        selectedPointIDsOrdered.removeAll()
        syncInputText()
        save()
        return c
    }

    public func addShape(_ kind: GeoShapeKind, cx: Double, cy: Double, size: Double) {
        pushUndo()
        let generated = GeometryAlgorithms.generateShape(
            kind,
            cx: cx,
            cy: cy,
            size: size,
            snapInteger: snapInteger,
            startLabelIndex: points.count,
            colorHex: activeColorHex
        )
        points.append(contentsOf: generated.points)
        segments.append(contentsOf: generated.segments)
        selectedPointIDsOrdered = generated.points.map(\.id)
        selectedSegmentID = nil
        selectedCircleID = nil
        syncInputText()
        save()
    }

    public func movePoint(id: UUID, toX nx: Double, y ny: Double) {
        guard let idx = points.firstIndex(where: { $0.id == id }) else { return }
        let sx = snapInteger ? nx.rounded() : (nx * 100).rounded() / 100
        let sy = snapInteger ? ny.rounded() : (ny * 100).rounded() / 100
        points[idx].x = sx
        points[idx].y = sy
        for sIdx in segments.indices {
            if segments[sIdx].p1.id == id {
                segments[sIdx].p1.x = sx
                segments[sIdx].p1.y = sy
            }
            if segments[sIdx].p2.id == id {
                segments[sIdx].p2.x = sx
                segments[sIdx].p2.y = sy
            }
        }
    }

    public func deletePoint(id: UUID) {
        pushUndo()
        points.removeAll { $0.id == id }
        selectedPointIDsOrdered.removeAll { $0 == id }
        segments.removeAll { $0.p1.id == id || $0.p2.id == id }
        syncInputText()
        save()
    }

    public func deleteSegment(id: UUID) {
        pushUndo()
        if selectedSegmentID == id { selectedSegmentID = nil }
        segments.removeAll { $0.id == id }
        syncInputText()
        save()
    }

    public func deleteCircle(id: UUID) {
        pushUndo()
        if selectedCircleID == id { selectedCircleID = nil }
        circles.removeAll { $0.id == id }
        syncInputText()
        save()
    }

    public func deleteSelection() {
        guard !selectedPointIDsOrdered.isEmpty || selectedSegmentID != nil || selectedCircleID != nil else { return }
        pushUndo()
        let ptSet = Set(selectedPointIDsOrdered)
        if !ptSet.isEmpty {
            points.removeAll { ptSet.contains($0.id) }
            segments.removeAll { ptSet.contains($0.p1.id) || ptSet.contains($0.p2.id) }
        }
        if let sid = selectedSegmentID {
            segments.removeAll { $0.id == sid }
        }
        if let cid = selectedCircleID {
            circles.removeAll { $0.id == cid }
        }
        clearSelection()
        syncInputText()
        save()
    }

    public func applyColorToSelection(_ hex: String?, recordUndo: Bool = true) {
        let hasSel = !selectedPointIDsOrdered.isEmpty || selectedSegmentID != nil || selectedCircleID != nil
        guard hasSel else { return }
        if recordUndo { pushUndo() }
        let ptSet = Set(selectedPointIDsOrdered)
        for i in points.indices where ptSet.contains(points[i].id) {
            points[i].colorHex = hex
        }
        if let sid = selectedSegmentID, let sIdx = segments.firstIndex(where: { $0.id == sid }) {
            segments[sIdx].colorHex = hex
        }
        if let cid = selectedCircleID, let cIdx = circles.firstIndex(where: { $0.id == cid }) {
            circles[cIdx].colorHex = hex
        }
        save()
    }

    public func clearAllColors() {
        pushUndo()
        for i in points.indices { points[i].colorHex = "#38BDF8" }
        for i in segments.indices { segments[i].colorHex = "#38BDF8" }
        for i in circles.indices { circles[i].colorHex = "#38BDF8" }
        save()
    }

    public func clearAll() {
        if !points.isEmpty || !segments.isEmpty || !circles.isEmpty {
            pushUndo()
        }
        points = []
        segments = []
        circles = []
        clearSelection()
        rawInputText = ""
        save()
    }

    // MARK: - Canvas Notes

    public func addNote(canvasSize: CGSize) {
        let count = notes.count
        let w = min(310.0, max(220.0, Double(canvasSize.width) * 0.45))
        let h = min(230.0, max(170.0, Double(canvasSize.height) * 0.35))
        let maxX = max(16.0, Double(canvasSize.width) - w - 20.0)
        let maxY = max(20.0, Double(canvasSize.height) - h - 24.0)
        let note = GeoCanvasNote(
            title: count == 0 ? "Note" : "Note \(count + 1)",
            text: "",
            fontSize: 16,
            x: min(maxX, 24.0 + Double((count * 26) % 140)),
            y: min(maxY, 24.0 + Double((count * 26) % 110)),
            width: w,
            height: h
        )
        notes.append(note)
        saveNotes()
    }

    public func deleteNote(id: UUID) {
        notes.removeAll { $0.id == id }
        saveNotes()
    }

    public func save() {
        WorkspaceStore.shared.saveCodable(Snapshot(points: points, segments: segments, circles: circles), key: storageKey)
    }

    public func saveNotes() {
        WorkspaceStore.shared.saveCodable(notes, key: notesStorageKey)
    }
}

public struct GeometryCanvasView: View {
    @Bindable public var store: GeometryStore
    @Bindable public var ink: InkController
    @Bindable public var workspace: AppWorkspaceState
    public let variant: GeoPlaneVariant

    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var viewportTransform = CanvasViewportTransform(pan: .zero, zoom: 1.0)
    @State private var hasInitializedView = false
    @State private var lastPanDrag: CGSize = .zero
    @State private var basePinchZoom: CGFloat?
    @State private var didPushInputUndo = false

    @State private var manualX: Double = 0
    @State private var manualY: Double = 0
    @State private var manualR: Double = 3

    // Interactive Dynamic Circle Drawing (`Draw Circle` button / shortcut C)
    @State private var isDrawingDynamicCircle = false
    @State private var dynamicCircleCenter: GeoPoint?
    @State private var dynamicCircleRadius: Double = 3

    // Drag / Hover / Connect state
    @State private var draggedPointID: UUID?
    @State private var didPushDragUndo = false
    @State private var dragStartScreen: CGPoint?
    @State private var draggedPointMoved = false
    @State private var draggingCircleEdgeID: UUID?
    @State private var connectingPointID: UUID?
    @State private var lastPointTap: (time: TimeInterval, id: UUID)?
    @State private var lastEmptyTap: (time: TimeInterval, pt: CGPoint)?

    @State private var hoverPointID: UUID?
    @State private var hoverSegmentID: UUID?
    @State private var hoverCircleID: UUID?
    @State private var hoverScreenPt: CGPoint = .zero
    @State private var cursorWorld: CGPoint = .zero
    @State private var canvasSize: CGSize = CGSize(width: 800, height: 600)
    @State private var isInspectorSheetPresented = false

    private let basePixelsPerUnit: CGFloat = 40.0
    private let inkScope = "points_canvas"
    private let swatchColors = ["#38BDF8", "#10B981", "#F59E0B", "#F43F5E", "#A855F7", "#14B8A6"]

    public init(store: GeometryStore, ink: InkController, workspace: AppWorkspaceState, variant: GeoPlaneVariant = .points) {
        self.store = store
        self.ink = ink
        self.workspace = workspace
        self.variant = variant
    }

    private var palette: CPHPalette { workspace.palette }
    @State private var containerWidth: CGFloat = 1000
    private var isCompactWidth: Bool { sizeClass == .compact || containerWidth < 760 }

    public var body: some View {
        GeometryReader { rootGeo in
            let compact = sizeClass == .compact || rootGeo.size.width < 760
            let sidebarW: CGFloat = rootGeo.size.width < 1050 ? 276 : 326

            HStack(spacing: 0) {
                if workspace.isSidebarVisible && !compact {
                    sidebarContent
                        .frame(width: sidebarW)
                    Divider().overlay(palette.border)
                }

                planeStage
            }
            .onAppear { containerWidth = rootGeo.size.width }
            .onChange(of: rootGeo.size.width) { _, newW in containerWidth = newW }
        }
        .sheet(isPresented: $isInspectorSheetPresented) {
            NavigationStack {
                sidebarContent
                    .navigationTitle("Points & Geometry")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { isInspectorSheetPresented = false }
                        }
                    }
            }
            .frame(minWidth: 300, idealWidth: 420, minHeight: 460)
        }
    }

    // MARK: - Sidebar (Clean trace-matrix.github.io Parity + Geometrical Shapes)

    private var sidebarContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                inputSection
                Divider().overlay(palette.border)
                pointShapesAndColorSection
                Divider().overlay(palette.border)
                inspectorSection
            }
            .padding(12)
        }
        .background(palette.sidebarBackground)
    }

    private var inputSection: some View {
        let countText = store.circles.isEmpty
            ? "\(store.points.count) pts"
            : "\(store.points.count) pts · \(store.circles.count) cir"

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("INPUT")
                    .font(CPHFont.mono(11, weight: .bold))
                    .foregroundStyle(palette.textMuted)
                Spacer()
                Text(countText)
                    .font(CPHFont.mono(10.5, weight: .bold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(palette.border, lineWidth: 0.85))
                    .foregroundStyle(palette.accent)

                Button("Copy") {
                    PlatformClipboard.copy(GeometryAlgorithms.exportCppPoints(store.points))
                    workspace.showToast("Copied C++ Point vector", kind: .success)
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(palette.accent)

                Menu {
                    Button("Copy C++ Points") {
                        PlatformClipboard.copy(GeometryAlgorithms.exportCppPoints(store.points))
                        workspace.showToast("Copied C++ Point vector", kind: .success)
                    }
                    Button("Copy Coordinates Input") {
                        PlatformClipboard.copy(store.rawInputText)
                        workspace.showToast("Copied coordinates input", kind: .success)
                    }
                    Divider()
                    Button("Send Snapshot to Notebook") { exportSnapshotToNotebook() }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.textMuted)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Export Options")
            }

            ZStack(alignment: .topLeading) {
                if store.rawInputText.isEmpty {
                    Text("x y  |  x1 y1 x2 y2  |  c x y r\ne.g.\n0 0\n4 0\n4 3")
                        .font(CPHFont.mono(11.5))
                        .foregroundStyle(palette.textMuted.opacity(0.55))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 10)
                        .allowsHitTesting(false)
                }
                TextEditor(text: Binding(
                    get: { store.rawInputText },
                    set: { val in
                        let shouldUndo = !didPushInputUndo
                        didPushInputUndo = true
                        store.parseFromRaw(val, recordUndo: shouldUndo)
                    }
                ))
                .font(CPHFont.mono(12))
                .frame(height: 110)
                .padding(6)
                .scrollContentBackground(.hidden)
            }
            .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.border, lineWidth: 1))

            HStack(spacing: 6) {
                sidebarActionButton("Undo", systemImage: "arrow.uturn.backward", disabled: !store.canUndo) {
                    didPushInputUndo = false
                    store.undo()
                }
                sidebarActionButton("Redo", systemImage: "arrow.uturn.forward", disabled: !store.canRedo) {
                    didPushInputUndo = false
                    store.redo()
                }
                sidebarActionButton("Clear", systemImage: "trash", isDestructive: true, disabled: store.points.isEmpty && store.segments.isEmpty && store.circles.isEmpty) {
                    didPushInputUndo = false
                    store.clearAll()
                    workspace.showToast("Cleared all points, shapes & circles", kind: .info)
                }
            }

            Button {
                store.addNote(canvasSize: canvasSize)
                workspace.showToast("Added canvas note", kind: .info)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "note.text")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text("Note")
                        .font(.system(size: 11.5, weight: .semibold))
                    if !store.notes.isEmpty {
                        Text("\(store.notes.count)")
                            .font(CPHFont.mono(10, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1.5)
                            .background(palette.accent.opacity(0.22), in: Capsule())
                            .foregroundStyle(palette.accent)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6.5)
                .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(palette.border, lineWidth: 1))
                .foregroundStyle(palette.textPrimary)
            }
            .buttonStyle(.plain)
        }
    }

    private var pointShapesAndColorSection: some View {
        let customColorBinding = Binding<Color>(
            get: { Color(hex: store.activeColorHex) },
            set: { newCol in
                let hex = newCol.hexString
                store.activeColorHex = hex
                store.applyColorToSelection(hex, recordUndo: false)
            }
        )

        return VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("POINT, SHAPES & COLOR")
                    .font(CPHFont.mono(11, weight: .bold))
                    .foregroundStyle(palette.textMuted)
                Spacer()
                Button("Clear Colors") {
                    store.clearAllColors()
                    workspace.showToast("Reset all colors", kind: .info)
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(palette.accent)
            }

            // Add Point (x, y)
            HStack(alignment: .bottom, spacing: 6) {
                coordInputField(label: "x", value: $manualX) {
                    didPushInputUndo = false
                    store.addPoint(x: manualX, y: manualY)
                }
                coordInputField(label: "y", value: $manualY) {
                    didPushInputUndo = false
                    store.addPoint(x: manualX, y: manualY)
                }
                Button("Add Point") {
                    didPushInputUndo = false
                    store.addPoint(x: manualX, y: manualY)
                }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .padding(.horizontal, 12)
                .frame(height: 28)
                .background(palette.accent, in: RoundedRectangle(cornerRadius: 6))
                .foregroundStyle(palette.accentInk)
            }

            // Radius & Circle Controls (Add Circle | Draw Circle)
            HStack(alignment: .bottom, spacing: 6) {
                coordInputField(label: "r (radius)", value: Binding(
                    get: { manualR },
                    set: { newR in
                        manualR = newR
                        if let cid = store.selectedCircleID, let idx = store.circles.firstIndex(where: { $0.id == cid }), newR > 0 {
                            store.circles[idx].r = newR
                            store.syncInputText()
                            store.save()
                        }
                    }
                )) {
                    didPushInputUndo = false
                    store.addCircle(cx: manualX, cy: manualY, r: max(0.1, manualR), alsoAddCenter: true)
                }
                .frame(width: 84)

                Button("Add Circle") {
                    didPushInputUndo = false
                    store.addCircle(cx: manualX, cy: manualY, r: max(0.1, manualR), alsoAddCenter: true)
                    workspace.showToast("Added circle at (\(GeometryAlgorithms.formatNum(manualX)), \(GeometryAlgorithms.formatNum(manualY))) r=\(GeometryAlgorithms.formatNum(manualR))", kind: .success)
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity)
                .frame(height: 28)
                .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 0.9))
                .foregroundStyle(palette.textPrimary)

                Button(isDrawingDynamicCircle ? (dynamicCircleCenter == nil ? "Center..." : "Radius...") : "Draw Circle") {
                    toggleDynamicCircleMode()
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity)
                .frame(height: 28)
                .background(isDrawingDynamicCircle ? palette.accent : palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(isDrawingDynamicCircle ? palette.accent : palette.border, lineWidth: 0.9))
                .foregroundStyle(isDrawingDynamicCircle ? palette.accentInk : palette.textPrimary)
                .help("Pick/use center and set radius dynamically on canvas (C)")
            }

            // Geometrical Shapes Strip (integrated into Points)
            VStack(alignment: .leading, spacing: 5) {
                Text("GEOMETRICAL SHAPES AT (x, y)")
                    .font(CPHFont.mono(9.5, weight: .bold))
                    .foregroundStyle(palette.textMuted)
                HStack(spacing: 5) {
                    shapeQuickButton("Tri", icon: "triangle") {
                        store.addShape(.triangle, cx: manualX, cy: manualY, size: manualR)
                        workspace.showToast("Added Triangle", kind: .success)
                    }
                    shapeQuickButton("Right △", icon: "square.split.diagonal") {
                        store.addShape(.rightTriangle, cx: manualX, cy: manualY, size: manualR)
                        workspace.showToast("Added Right Triangle", kind: .success)
                    }
                    shapeQuickButton("Square", icon: "square") {
                        store.addShape(.square, cx: manualX, cy: manualY, size: manualR)
                        workspace.showToast("Added Square", kind: .success)
                    }
                    shapeQuickButton("Rect", icon: "rectangle") {
                        store.addShape(.rectangle, cx: manualX, cy: manualY, size: manualR)
                        workspace.showToast("Added Rectangle", kind: .success)
                    }
                }
                HStack(spacing: 5) {
                    shapeQuickButton("Pentagon", icon: "pentagon") {
                        store.addShape(.pentagon, cx: manualX, cy: manualY, size: manualR)
                        workspace.showToast("Added Pentagon", kind: .success)
                    }
                    shapeQuickButton("Hexagon", icon: "hexagon") {
                        store.addShape(.hexagon, cx: manualX, cy: manualY, size: manualR)
                        workspace.showToast("Added Hexagon", kind: .success)
                    }
                    shapeQuickButton("Octagon", icon: "octagon") {
                        store.addShape(.octagon, cx: manualX, cy: manualY, size: manualR)
                        workspace.showToast("Added Octagon", kind: .success)
                    }
                }
            }

            // Color Palette + Custom ColorPicker + Reset
            HStack(spacing: 6) {
                ForEach(swatchColors, id: \.self) { hex in
                    let isSel = store.activeColorHex.uppercased() == hex.uppercased()
                    Button {
                        store.activeColorHex = hex
                        store.applyColorToSelection(hex)
                    } label: {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color(hex: hex))
                            .frame(width: 22, height: 22)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .stroke(isSel ? Color.white : Color.clear, lineWidth: 2)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .stroke(isSel ? palette.accent : palette.border.opacity(0.5), lineWidth: isSel ? 1 : 0.6)
                            )
                    }
                    .buttonStyle(.plain)
                }

                CPHCompactColorPicker(selection: customColorBinding, helpText: "Pick custom color")

                Spacer(minLength: 2)

                Button {
                    store.applyColorToSelection("#38BDF8")
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .frame(width: 22, height: 22)
                        .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, style: StrokeStyle(lineWidth: 1, dash: [2.5, 2])))
                        .foregroundStyle(palette.textMuted)
                }
                .buttonStyle(.plain)
                .help("Reset color of selected items")
            }
        }
    }

    private func coordInputField(label: String, value: Binding<Double>, onSubmit: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(CPHFont.mono(9.5, weight: .medium))
                .foregroundStyle(palette.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            TextField(label, value: value, format: .number)
                .textFieldStyle(.plain)
                .font(CPHFont.mono(11.5, weight: .semibold))
                .padding(.horizontal, 8)
                .frame(height: 28)
                .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 0.9))
                .onSubmit(onSubmit)
        }
    }

    private func shapeQuickButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 9.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity)
            .frame(height: 26)
            .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 0.9))
            .foregroundStyle(palette.textPrimary)
        }
        .buttonStyle(.plain)
    }

    private var inspectorSection: some View {
        let info = computeLiveInspectorMetrics()
        let distPts = store.selectedPoints.count >= 2 ? store.selectedPoints : store.points
        let distStats = GeometryAlgorithms.computeDistanceStats(distPts)

        return VStack(alignment: .leading, spacing: 8) {
            Text("INSPECTOR")
                .font(CPHFont.mono(11, weight: .bold))
                .foregroundStyle(palette.textMuted)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Selected:")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.textMuted)
                    Spacer()
                    Text(info.selectedText)
                        .font(CPHFont.mono(11, weight: .bold))
                        .foregroundStyle(palette.accent)
                        .lineLimit(1)
                }
                inspectorLine(info.m1Label, info.m1Val)
                inspectorLine(info.m2Label, info.m2Val)
                inspectorLine(info.m3Label, info.m3Val)
                inspectorLine(
                    "Manhattan (Max/Min/Sum):",
                    distStats.map {
                        "\(GeometryAlgorithms.formatNum($0.maxManhattan)) / \(GeometryAlgorithms.formatNum($0.minManhattan)) / \(GeometryAlgorithms.formatNum($0.sumManhattan))"
                    } ?? "- / - / -"
                )
                inspectorLine(
                    "Chebyshev (Max/Min/Sum):",
                    distStats.map {
                        "\(GeometryAlgorithms.formatNum($0.maxChebyshev)) / \(GeometryAlgorithms.formatNum($0.minChebyshev)) / \(GeometryAlgorithms.formatNum($0.sumChebyshev))"
                    } ?? "- / - / -"
                )
            }
            .padding(9)
            .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.border, lineWidth: 0.9))

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 8, alignment: .leading),
                    GridItem(.flexible(), spacing: 8, alignment: .leading)
                ],
                spacing: 6
            ) {
                Toggle("Snap Integer", isOn: $store.snapInteger)
                Toggle("Point Labels", isOn: $store.showLabels)
                Toggle("Y-Down Matrix", isOn: $store.isMatrixYDown)
                Toggle("Close Polygon", isOn: $store.closePolygon)
            }
            .toggleStyle(CPHCheckboxToggleStyle(palette: palette))
            .font(.system(size: 11))
            .foregroundStyle(palette.textSecondary)
        }
    }

    private func inspectorLine(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(palette.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 6)
            Text(value)
                .font(CPHFont.mono(11, weight: .bold))
                .foregroundStyle(palette.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
    }

    private struct LiveInspectorData {
        var selectedText: String
        var m1Label: String; var m1Val: String
        var m2Label: String; var m2Val: String
        var m3Label: String; var m3Val: String
    }

    private func computeLiveInspectorMetrics() -> LiveInspectorData {
        if let cid = store.selectedCircleID, let c = store.circles.first(where: { $0.id == cid }) {
            let area = Double.pi * c.r * c.r
            let circ = 2 * Double.pi * c.r
            return LiveInspectorData(
                selectedText: "Circle (\(GeometryAlgorithms.formatNum(c.cx)), \(GeometryAlgorithms.formatNum(c.cy)))",
                m1Label: "Radius (r):", m1Val: GeometryAlgorithms.formatNum(c.r),
                m2Label: "Area (πr²):", m2Val: String(format: "%.3f", area),
                m3Label: "Circumference:", m3Val: String(format: "%.3f", circ)
            )
        }

        let sel = store.selectedPoints
        if sel.count == 1 {
            let p = sel[0]
            let mag = hypot(p.x, p.y)
            let ang = atan2(p.y, p.x) * 180.0 / Double.pi
            let l1 = abs(p.x) + abs(p.y)
            let linf = max(abs(p.x), abs(p.y))
            return LiveInspectorData(
                selectedText: "\(p.label)(\(GeometryAlgorithms.formatNum(p.x)), \(GeometryAlgorithms.formatNum(p.y)))",
                m1Label: "Dist to Origin:", m1Val: String(format: "%.3f", mag),
                m2Label: "Polar Angle:", m2Val: String(format: "%.1f°", ang),
                m3Label: "L1 / L∞:", m3Val: "\(GeometryAlgorithms.formatNum(l1)) / \(GeometryAlgorithms.formatNum(linf))"
            )
        }

        if sel.count == 2 {
            let a = sel[0], b = sel[1]
            let dx = b.x - a.x, dy = b.y - a.y
            let l2 = hypot(dx, dy)
            let l1 = abs(dx) + abs(dy)
            let slope = abs(dx) < 1e-9 ? "∞" : String(format: "%.3f", dy / dx)
            let mx = (a.x + b.x) * 0.5, my = (a.y + b.y) * 0.5
            return LiveInspectorData(
                selectedText: "\(a.label)(\(GeometryAlgorithms.formatNum(a.x)),\(GeometryAlgorithms.formatNum(a.y))) — \(b.label)(\(GeometryAlgorithms.formatNum(b.x)),\(GeometryAlgorithms.formatNum(b.y)))",
                m1Label: "Length (L2):", m1Val: String(format: "%.4f", l2),
                m2Label: "L1 / Slope:", m2Val: "\(GeometryAlgorithms.formatNum(l1)) / \(slope)",
                m3Label: "Midpoint:", m3Val: String(format: "(%.2f, %.2f)", mx, my)
            )
        }

        if sel.count == 3 {
            let a = sel[0], b = sel[1], c = sel[2]
            let cross = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
            let dot = (b.x - a.x) * (c.x - a.x) + (b.y - a.y) * (c.y - a.y)
            let turn = cross > 1e-9 ? "CCW" : (cross < -1e-9 ? "CW" : "Collinear")
            let denom = hypot(b.x - a.x, b.y - a.y) * hypot(c.x - a.x, c.y - a.y)
            let ang = denom > 1e-9 ? (acos(max(-1, min(1, dot / denom))) * 180.0 / Double.pi) : 0
            return LiveInspectorData(
                selectedText: "\(a.label) → \(b.label) → \(c.label)",
                m1Label: "Cross / Turn:", m1Val: "\(GeometryAlgorithms.formatNum(cross)) (\(turn))",
                m2Label: "Angle ∠BAC:", m2Val: String(format: "%.1f°", ang),
                m3Label: "Dot Product:", m3Val: GeometryAlgorithms.formatNum(dot)
            )
        }

        let poly = sel.count >= 4 ? sel : (store.points.count >= 3 ? store.points : [])
        if poly.count >= 3 {
            let m = GeometryAlgorithms.calcPolygonMetrics(poly, isMatrixYDown: store.isMatrixYDown)
            return LiveInspectorData(
                selectedText: "\(sel.count >= 4 ? "Sel" : "All") Poly (\(poly.count) v)",
                m1Label: "Shoelace Area:", m1Val: String(format: "%.2f (%@)", m.area, m.orientation),
                m2Label: "Perimeter:", m2Val: String(format: "%.3f", m.perimeter),
                m3Label: "Pick's B / I:", m3Val: "\(m.boundaryLattice) / \(GeometryAlgorithms.formatNum(m.interiorLattice))"
            )
        }

        return LiveInspectorData(
            selectedText: "None",
            m1Label: "Metric 1:", m1Val: "-",
            m2Label: "Metric 2:", m2Val: "-",
            m3Label: "Metric 3:", m3Val: "-"
        )
    }

    private func sidebarActionButton(
        _ title: String,
        systemImage: String,
        isDestructive: Bool = false,
        disabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 10, weight: .semibold))
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5.5)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isDestructive ? Color.red.opacity(disabled ? 0.06 : 0.14) : palette.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(isDestructive ? Color.red.opacity(disabled ? 0.22 : 0.42) : palette.border, lineWidth: 0.9)
            )
            .foregroundStyle(
                disabled
                    ? palette.textMuted.opacity(0.72)
                    : (isDestructive ? Color.red.opacity(0.95) : palette.textPrimary)
            )
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    // MARK: - Coordinate Plane Stage & Interactions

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
                palette.canvasBackground.ignoresSafeArea()

                #if os(macOS)
                MacCanvasScrollMonitorView(
                    onScrollPan: { delta in
                        viewportTransform.pan.width += delta.width
                        viewportTransform.pan.height += delta.height
                    },
                    onScrollZoom: { delta, anchor in
                        applyAnchoredZoom(delta: delta, anchor: anchor)
                    }
                )
                .frame(width: geo.size.width, height: geo.size.height)
                .allowsHitTesting(false)
                #endif

                planeDrawingLayer
                    .contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let pt):
                            hoverScreenPt = pt
                            let u = screenToUnit(pt)
                            cursorWorld = CGPoint(x: Double(u.x), y: Double(u.y))
                            if isDrawingDynamicCircle, let c = dynamicCircleCenter {
                                let d = hypot(Double(u.x) - c.x, Double(u.y) - c.y)
                                let r = store.snapInteger ? max(1, d.rounded()) : max(0.1, (d * 100).rounded() / 100)
                                dynamicCircleRadius = r
                                manualR = r
                            }
                            hoverPointID = hitTestPoint(at: pt)?.id
                            hoverSegmentID = hoverPointID == nil ? hitTestSegment(at: pt)?.id : nil
                            hoverCircleID = (hoverPointID == nil && hoverSegmentID == nil) ? hitTestCircleEdge(at: pt)?.id : nil
                        case .ended:
                            hoverPointID = nil
                            hoverSegmentID = nil
                            hoverCircleID = nil
                        }
                    }
                    .gesture(planeCanvasGesture)
                    #if os(iOS)
                    .simultaneousGesture(
                        MagnifyGesture()
                            .onChanged { val in
                                if basePinchZoom == nil { basePinchZoom = viewportTransform.zoom }
                                viewportTransform.zoom = min(5.0, max(0.2, (basePinchZoom ?? 1.0) * val.magnification))
                            }
                            .onEnded { _ in basePinchZoom = nil }
                    )
                    #endif
                    .contextMenu {
                        if let pt = hitTestPoint(at: hoverScreenPt) {
                            Button("Connect Segment from \(pt.label)") {
                                connectingPointID = pt.id
                                workspace.showToast("Connecting from \(pt.label) — click target point", kind: .info)
                            }
                            Button("Delete Point \(pt.label)", role: .destructive) {
                                store.deletePoint(id: pt.id)
                            }
                        } else if let seg = hitTestSegment(at: hoverScreenPt) {
                            Button("Delete Segment \(seg.p1.label)—\(seg.p2.label)", role: .destructive) {
                                store.deleteSegment(id: seg.id)
                            }
                        } else if let circ = hitTestCircleEdge(at: hoverScreenPt) {
                            Button("Delete Circle r=\(GeometryAlgorithms.formatNum(circ.r))", role: .destructive) {
                                store.deleteCircle(id: circ.id)
                            }
                        } else {
                            Button("Add Point Here") {
                                let u = screenToUnit(hoverScreenPt)
                                store.addPoint(x: Double(u.x), y: Double(u.y))
                            }
                            Button("Fit All") { fitPoints(animated: true) }
                            Button("Reset Origin (0,0)") { resetOrigin(animated: true) }
                        }
                    }

                // Persistent Draggable / Resizable Canvas Notes
                ForEach($store.notes) { $note in
                    GeoCanvasNoteCard(
                        note: $note,
                        canvasSize: geo.size,
                        palette: palette,
                        onSave: { store.saveNotes() },
                        onDelete: { store.deleteNote(id: note.id) }
                    )
                }

                WorldInkOverlayView(
                    ink: ink,
                    scope: inkScope,
                    theme: workspace.themeMode,
                    transform: viewportTransform,
                    onScrollPan: { delta in
                        viewportTransform.pan.width += delta.width
                        viewportTransform.pan.height += delta.height
                    },
                    onScrollZoom: { delta, anchor in
                        applyAnchoredZoom(delta: delta, anchor: anchor)
                    }
                )
                .allowsHitTesting(ink.activeTool != .none)

                // Top-Right View Control Cluster (+ | − | Fit | 0,0 | Esc) & Bottom-Left Status Pill
                VStack {
                    let hasTopCenterOverlay = ink.activeTool != .none || (connectingPointID != nil && store.points.contains(where: { $0.id == connectingPointID }))
                    let splitToolbar = canvasSize.width < 680 && hasTopCenterOverlay

                    VStack(spacing: 8) {
                        HStack(spacing: 8) {
                            if isCompactWidth || !workspace.isSidebarVisible {
                                Button {
                                    if isCompactWidth {
                                        isInspectorSheetPresented = true
                                    } else {
                                        withAnimation(.snappy(duration: 0.2)) { workspace.isSidebarVisible = true }
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: "sidebar.left")
                                        if isCompactWidth {
                                            Text("Points")
                                                .lineLimit(1)
                                                .fixedSize(horizontal: true, vertical: false)
                                        }
                                    }
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(palette.surface.opacity(0.94), in: Capsule())
                                    .overlay(Capsule().stroke(palette.border, lineWidth: 1))
                                    .foregroundStyle(palette.textPrimary)
                                }
                                .buttonStyle(.plain)
                            }

                            Spacer(minLength: 4)

                            if !splitToolbar {
                                pointsTopOverlayCenter
                                if hasTopCenterOverlay {
                                    Spacer(minLength: 4)
                                }
                            }

                            floatingViewCluster
                        }

                        if splitToolbar {
                            pointsTopOverlayCenter
                        }
                    }
                    .padding(.top, workspace.isFullDisplayMode ? 50 : 12)
                    .padding(.horizontal, 12)

                    Spacer()

                    HStack {
                        floatingStatusPill
                        Spacer()
                    }
                    .padding(.bottom, 12)
                    .padding(.horizontal, 12)
                }
            }
            .onAppear {
                canvasSize = geo.size
                if !hasInitializedView {
                    hasInitializedView = true
                    if store.points.isEmpty && store.circles.isEmpty {
                        resetOrigin(in: geo.size, animated: false)
                    } else {
                        fitPoints(in: geo.size, animated: false)
                    }
                }
            }
            .onChange(of: geo.size) { _, newSize in
                canvasSize = newSize
            }
        }
        .onKeyPress(.escape) {
            cancelAllActivities()
            return .handled
        }
        .onKeyPress(.delete) {
            if ink.activeTool == .none {
                store.deleteSelection()
                return .handled
            }
            return .ignored
        }
        .onKeyPress(characters: CharacterSet(charactersIn: "fFcC0+-=")) { press in
            switch press.characters.lowercased() {
            case "f":
                fitPoints(animated: true)
                return .handled
            case "c":
                toggleDynamicCircleMode()
                return .handled
            case "0":
                resetOrigin(animated: true)
                return .handled
            case "+", "=":
                zoomAtCenter(factor: 1.25)
                return .handled
            case "-":
                zoomAtCenter(factor: 0.8)
                return .handled
            default:
                return .ignored
            }
        }
    }

    @ViewBuilder
    private var pointsTopOverlayCenter: some View {
        if ink.activeTool != .none {
            WhiteboardToolbarView(ink: ink, scope: inkScope, theme: workspace.themeMode)
        } else if let cid = connectingPointID, let cPt = store.points.first(where: { $0.id == cid }) {
            HStack(spacing: 6) {
                Circle().fill(Color(hex: "#38BDF8")).frame(width: 7, height: 7)
                Text("Connecting from \(cPt.label) — click target point")
                    .font(CPHFont.mono(11, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Button("Cancel") { connectingPointID = nil }
                    .font(.system(size: 10.5, weight: .semibold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .foregroundStyle(palette.accent)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(palette.surface.opacity(0.95), in: Capsule())
            .overlay(Capsule().stroke(palette.accent.opacity(0.6), lineWidth: 1))
        }
    }

    private var floatingViewCluster: some View {
        HStack(spacing: 2) {
            clusterButton("+", help: "Zoom in (+)") { zoomAtCenter(factor: 1.25) }
            clusterButton("−", help: "Zoom out (−)") { zoomAtCenter(factor: 0.8) }
            clusterButton("Fit", help: "Fit Points to Screen (F)") { fitPoints(animated: true) }
            clusterButton("0,0", help: "Reset Origin & Zoom (0)") { resetOrigin(animated: true) }
            Rectangle()
                .fill(palette.border)
                .frame(width: 1, height: 14)
                .padding(.horizontal, 2)
            Button {
                cancelAllActivities()
            } label: {
                Text("Esc")
                    .font(CPHFont.mono(10.5, weight: .bold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .foregroundStyle(Color(hex: "#FB7185"))
                    .padding(.horizontal, 8)
                    .frame(height: 26)
            }
            .buttonStyle(.plain)
            .help("Cancel selection, connect, circle & tools (Esc)")
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 3)
        .fixedSize(horizontal: true, vertical: false)
        .background(palette.surface.opacity(0.94), in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.border, lineWidth: 1))
    }

    private func clusterButton(_ title: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(CPHFont.mono(11, weight: .semibold))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(palette.textSecondary)
                .padding(.horizontal, 8)
                .frame(height: 26)
        }
        .buttonStyle(.plain)
        .help(help)
    }

    private var floatingStatusPill: some View {
        let refPt = store.selectedPoints.last
        let dist = hypot(Double(cursorWorld.x) - (refPt?.x ?? 0), Double(cursorWorld.y) - (refPt?.y ?? 0))
        let row = HStack(spacing: 10) {
            Text(String(format: "X: %.2f, Y: %.2f", Double(cursorWorld.x), Double(cursorWorld.y)))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            Divider().frame(height: 11)
            Text(String(format: "Dist: %.2f", dist))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            Divider().frame(height: 11)
            Text(String(format: "%.1f×", viewportTransform.zoom))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        .font(CPHFont.mono(11, weight: .medium))
        .foregroundStyle(palette.textSecondary)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)

        return ViewThatFits(in: .horizontal) {
            row
                .fixedSize(horizontal: true, vertical: false)
                .background(palette.surface.opacity(0.94), in: Capsule())
                .overlay(Capsule().stroke(palette.border, lineWidth: 1))
            ScrollView(.horizontal, showsIndicators: false) {
                row
            }
            .frame(maxWidth: max(200, canvasSize.width - 24))
            .background(palette.surface.opacity(0.94), in: Capsule())
            .overlay(Capsule().stroke(palette.border, lineWidth: 1))
        }
    }

    private func toggleDynamicCircleMode() {
        if isDrawingDynamicCircle {
            isDrawingDynamicCircle = false
            dynamicCircleCenter = nil
            return
        }
        connectingPointID = nil
        if let center = store.selectedPoints.last {
            manualX = center.x
            manualY = center.y
            dynamicCircleCenter = center
            dynamicCircleRadius = max(1, manualR)
            workspace.showToast("Center \(center.label)(\(GeometryAlgorithms.formatNum(center.x)), \(GeometryAlgorithms.formatNum(center.y))) — move & click to set radius", kind: .info)
        } else {
            dynamicCircleCenter = nil
            workspace.showToast("Click a point on canvas for the circle center", kind: .info)
        }
        isDrawingDynamicCircle = true
    }

    private var planeCanvasGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { val in
                guard ink.activeTool == .none else { return }
                hoverScreenPt = val.location
                let u = screenToUnit(val.location)
                cursorWorld = u

                if isDrawingDynamicCircle, let c = dynamicCircleCenter {
                    let dist = hypot(Double(u.x) - c.x, Double(u.y) - c.y)
                    let r = store.snapInteger ? max(1, dist.rounded()) : max(0.1, (dist * 100).rounded() / 100)
                    dynamicCircleRadius = r
                    manualR = r
                    return
                }

                let shiftHeld: Bool = {
                    #if os(macOS)
                    return NSEvent.modifierFlags.contains(.shift)
                    #else
                    return false
                    #endif
                }()

                if draggedPointID == nil && draggingCircleEdgeID == nil && lastPanDrag == .zero {
                    dragStartScreen = val.startLocation
                    draggedPointMoved = false
                    if shiftHeld {
                        lastPanDrag = val.translation
                    } else if let hitPt = hitTestPoint(at: val.startLocation) {
                        draggedPointID = hitPt.id
                        didPushDragUndo = false
                    } else if let hitCirc = hitTestCircleEdge(at: val.startLocation) {
                        store.selectedCircleID = hitCirc.id
                        store.selectedSegmentID = nil
                        store.selectedPointIDsOrdered.removeAll()
                        draggingCircleEdgeID = hitCirc.id
                        manualX = hitCirc.cx; manualY = hitCirc.cy; manualR = hitCirc.r
                        didPushDragUndo = false
                    } else {
                        lastPanDrag = val.translation
                    }
                } else if let ptID = draggedPointID {
                    let distPx = hypot(val.translation.width, val.translation.height)
                    if distPx >= 4 {
                        draggedPointMoved = true
                        if !didPushDragUndo {
                            store.pushUndo()
                            didPushDragUndo = true
                        }
                        store.movePoint(id: ptID, toX: Double(u.x), y: Double(u.y))
                        if let pt = store.points.first(where: { $0.id == ptID }) {
                            manualX = pt.x
                            manualY = pt.y
                        }
                    }
                } else if let cID = draggingCircleEdgeID, let cIdx = store.circles.firstIndex(where: { $0.id == cID }) {
                    if !didPushDragUndo {
                        store.pushUndo()
                        didPushDragUndo = true
                    }
                    let c = store.circles[cIdx]
                    let d = hypot(Double(u.x) - c.cx, Double(u.y) - c.cy)
                    let r = store.snapInteger ? max(1, d.rounded()) : max(0.1, (d * 100).rounded() / 100)
                    store.circles[cIdx].r = r
                    manualR = r
                } else {
                    let dx = val.translation.width - lastPanDrag.width
                    let dy = val.translation.height - lastPanDrag.height
                    lastPanDrag = val.translation
                    viewportTransform.pan.width += dx
                    viewportTransform.pan.height += dy
                }
            }
            .onEnded { val in
                guard ink.activeTool == .none else { return }
                let moved = hypot(val.translation.width, val.translation.height)
                let u = screenToUnit(val.location)
                let wx = Double(store.snapInteger ? u.x.rounded() : (u.x * 100).rounded() / 100)
                let wy = Double(store.snapInteger ? u.y.rounded() : (u.y * 100).rounded() / 100)

                if isDrawingDynamicCircle {
                    if dynamicCircleCenter == nil {
                        let center = hitTestPoint(at: val.location) ?? store.addPoint(x: wx, y: wy)
                        manualX = center.x; manualY = center.y
                        store.selectedPointIDsOrdered = [center.id]
                        dynamicCircleCenter = center
                        dynamicCircleRadius = max(1, manualR)
                        workspace.showToast("Center \(center.label) — move & click to set radius", kind: .info)
                    } else if let center = dynamicCircleCenter {
                        let dist = hypot(Double(u.x) - center.x, Double(u.y) - center.y)
                        let r = store.snapInteger ? max(1, dist.rounded()) : max(0.1, (dist * 100).rounded() / 100)
                        store.addCircle(cx: center.x, cy: center.y, r: r, alsoAddCenter: false)
                        manualR = r
                        isDrawingDynamicCircle = false
                        dynamicCircleCenter = nil
                        workspace.showToast("Added circle r=\(GeometryAlgorithms.formatNum(r))", kind: .success)
                    }
                } else if draggingCircleEdgeID != nil {
                    if didPushDragUndo {
                        store.syncInputText()
                        store.save()
                    }
                } else if let ptID = draggedPointID {
                    if draggedPointMoved {
                        store.syncInputText()
                        store.save()
                    } else if let cid = connectingPointID, let startPt = store.points.first(where: { $0.id == cid }),
                              let targetPt = store.points.first(where: { $0.id == ptID }), startPt.id != targetPt.id {
                        _ = store.addSegment(between: startPt, and: targetPt)
                        workspace.showToast("Connected \(startPt.label) — \(targetPt.label)", kind: .success)
                        connectingPointID = nil
                    } else {
                        let now = Date().timeIntervalSinceReferenceDate
                        if let prev = lastPointTap, prev.id == ptID, (now - prev.time) < 0.36 {
                            // Double-Click Point -> Enter Connect Segment Mode
                            lastPointTap = nil
                            connectingPointID = ptID
                            if let pt = store.points.first(where: { $0.id == ptID }) {
                                workspace.showToast("Connecting from \(pt.label) — click another point", kind: .info)
                            }
                        } else {
                            lastPointTap = (now, ptID)
                            connectingPointID = nil
                            store.selectedSegmentID = nil
                            store.selectedCircleID = nil
                            if let i = store.selectedPointIDsOrdered.firstIndex(of: ptID) {
                                store.selectedPointIDsOrdered.remove(at: i)
                            } else {
                                store.selectedPointIDsOrdered.append(ptID)
                            }
                            if let lastPt = store.selectedPoints.last {
                                manualX = lastPt.x
                                manualY = lastPt.y
                            }
                        }
                    }
                } else if moved < 6 {
                    connectingPointID = nil
                    if let seg = hitTestSegment(at: val.location) {
                        store.selectedCircleID = nil
                        store.selectedSegmentID = seg.id
                        store.selectedPointIDsOrdered = [seg.p1.id, seg.p2.id]
                    } else if let circ = hitTestCircleEdge(at: val.location) {
                        store.selectedSegmentID = nil
                        store.selectedPointIDsOrdered.removeAll()
                        store.selectedCircleID = circ.id
                        manualX = circ.cx; manualY = circ.cy; manualR = circ.r
                    } else {
                        let now = Date().timeIntervalSinceReferenceDate
                        if let prev = lastEmptyTap, (now - prev.time) < 0.36, hypot(val.location.x - prev.pt.x, val.location.y - prev.pt.y) < 28 {
                            // Double-Click Empty Canvas -> Add Point!
                            lastEmptyTap = nil
                            let exists = store.points.contains { abs($0.x - wx) < 1e-6 && abs($0.y - wy) < 1e-6 }
                            if !exists {
                                let added = store.addPoint(x: wx, y: wy)
                                manualX = added.x; manualY = added.y
                                workspace.showToast("Added point \(added.label) (\(GeometryAlgorithms.formatNum(added.x)), \(GeometryAlgorithms.formatNum(added.y)))", kind: .success)
                            }
                        } else {
                            lastEmptyTap = (now, val.location)
                            store.clearSelection()
                        }
                    }
                }

                lastPanDrag = .zero
                draggedPointID = nil
                didPushDragUndo = false
                draggedPointMoved = false
                draggingCircleEdgeID = nil
            }
    }

    // MARK: - Plane Rendering (Adaptive Desmos-Grade Grid & Primitives)

    private var planeDrawingLayer: some View {
        Canvas { context, size in
            let pxPerUnit = Double(basePixelsPerUnit * viewportTransform.zoom)
            let isDark = workspace.themeMode.isDark

            // Adaptive 1 / 2 / 5 × 10^k Grid Interval (matching point-vis.js)
            let rawInterval = 65.0 / max(4.0, pxPerUnit)
            let power = pow(10.0, floor(log10(rawInterval)))
            let norm = rawInterval / power
            let step: Double = norm >= 5 ? 5 * power : (norm >= 2 ? 2 * power : power)
            let subDiv = Int((step / power).rounded()) == 2 ? 4.0 : 5.0
            let subStep = step / subDiv

            let pTL = screenToUnit(.zero)
            let pBR = screenToUnit(CGPoint(x: size.width, y: size.height))
            let minX = min(Double(pTL.x), Double(pBR.x))
            let maxX = max(Double(pTL.x), Double(pBR.x))
            let minY = min(Double(pTL.y), Double(pBR.y))
            let maxY = max(Double(pTL.y), Double(pBR.y))

            // 1. Minor Subdivisions
            if subStep * pxPerUnit >= 9 {
                var subPath = Path()
                var x = floor(minX / subStep) * subStep
                while x <= maxX + subStep * 0.5 {
                    if abs(x / step - (x / step).rounded()) > 1e-4 {
                        let sx = unitToScreen(x, 0).x
                        subPath.move(to: CGPoint(x: sx, y: 0))
                        subPath.addLine(to: CGPoint(x: sx, y: size.height))
                    }
                    x += subStep
                }
                var y = floor(minY / subStep) * subStep
                while y <= maxY + subStep * 0.5 {
                    if abs(y / step - (y / step).rounded()) > 1e-4 {
                        let sy = unitToScreen(0, y).y
                        subPath.move(to: CGPoint(x: 0, y: sy))
                        subPath.addLine(to: CGPoint(x: size.width, y: sy))
                    }
                    y += subStep
                }
                context.stroke(subPath, with: .color(isDark ? Color.white.opacity(0.05) : Color.black.opacity(0.05)), lineWidth: 1)
            }

            // 2. Major Grid Lines
            var majorPath = Path()
            let startX = floor(minX / step) * step
            var x = startX
            while x <= maxX + step * 0.5 {
                if abs(x) > 1e-6 {
                    let sx = unitToScreen(x, 0).x
                    majorPath.move(to: CGPoint(x: sx, y: 0))
                    majorPath.addLine(to: CGPoint(x: sx, y: size.height))
                }
                x += step
            }
            let startY = floor(minY / step) * step
            var y = startY
            while y <= maxY + step * 0.5 {
                if abs(y) > 1e-6 {
                    let sy = unitToScreen(0, y).y
                    majorPath.move(to: CGPoint(x: 0, y: sy))
                    majorPath.addLine(to: CGPoint(x: size.width, y: sy))
                }
                y += step
            }
            context.stroke(majorPath, with: .color(isDark ? Color(hex: "#94A3B8").opacity(0.22) : Color(hex: "#64748B").opacity(0.22)), lineWidth: 1)

            // 3. Axes X=0, Y=0 & Ticks
            let originPt = unitToScreen(0, 0)
            var axes = Path()
            axes.move(to: CGPoint(x: 0, y: originPt.y))
            axes.addLine(to: CGPoint(x: size.width, y: originPt.y))
            axes.move(to: CGPoint(x: originPt.x, y: 0))
            axes.addLine(to: CGPoint(x: originPt.x, y: size.height))
            context.stroke(axes, with: .color(Color(hex: "#64748B")), lineWidth: 1.8)

            x = startX
            while x <= maxX + step * 0.5 {
                if abs(x) > 1e-6 {
                    let sx = unitToScreen(x, 0).x
                    if sx >= -20 && sx <= size.width + 20 {
                        let labelY = min(max(14, originPt.y + 13), size.height - 14)
                        context.draw(
                            Text(GeometryAlgorithms.formatNum(x))
                                .font(CPHFont.mono(10, weight: .medium))
                                .foregroundStyle(palette.textMuted),
                            at: CGPoint(x: sx, y: labelY)
                        )
                    }
                }
                x += step
            }
            y = startY
            while y <= maxY + step * 0.5 {
                if abs(y) > 1e-6 {
                    let sy = unitToScreen(0, y).y
                    if sy >= -20 && sy <= size.height + 20 {
                        let labelX = min(max(22, originPt.x - 14), size.width - 18)
                        context.draw(
                            Text(GeometryAlgorithms.formatNum(y))
                                .font(CPHFont.mono(10, weight: .medium))
                                .foregroundStyle(palette.textMuted),
                            at: CGPoint(x: labelX, y: sy)
                        )
                    }
                }
                y += step
            }
            if originPt.x >= 0 && originPt.x <= size.width && originPt.y >= 0 && originPt.y <= size.height {
                context.draw(
                    Text("0").font(CPHFont.mono(10, weight: .semibold)).foregroundStyle(palette.textMuted),
                    at: CGPoint(x: originPt.x - 10, y: originPt.y + 11)
                )
            }

            // 4. Circles (with center dot, dashed radius line & `r = ...` pill)
            for circle in store.circles {
                let c = unitToScreen(circle.cx, circle.cy)
                let rPx = CGFloat(circle.r * pxPerUnit)
                let rect = CGRect(x: c.x - rPx, y: c.y - rPx, width: rPx * 2, height: rPx * 2)
                let isSel = store.selectedCircleID == circle.id
                let isHov = hoverCircleID == circle.id
                let col = isSel ? Color(hex: "#F59E0B") : (isHov ? Color(hex: "#7DD3FC") : Color(hex: circle.colorHex ?? "#38BDF8"))
                context.fill(Path(ellipseIn: rect), with: .color(col.opacity(isSel ? 0.14 : 0.08)))
                context.stroke(Path(ellipseIn: rect), with: .color(col), lineWidth: isSel ? 2.6 : 2.0)

                context.fill(Path(ellipseIn: CGRect(x: c.x - 3.5, y: c.y - 3.5, width: 7, height: 7)), with: .color(col))

                if store.showLabels || isSel || isHov {
                    var rLine = Path()
                    rLine.move(to: c)
                    rLine.addLine(to: CGPoint(x: c.x + rPx, y: c.y))
                    context.stroke(rLine, with: .color(isSel ? Color(hex: "#F59E0B").opacity(0.75) : Color(hex: "#94A3B8").opacity(0.55)), style: StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
                    context.draw(
                        Text("r=\(GeometryAlgorithms.formatNum(circle.r))")
                            .font(CPHFont.mono(10, weight: .semibold))
                            .foregroundStyle(isSel ? Color(hex: "#FBBF24") : palette.textPrimary),
                        at: CGPoint(x: c.x + rPx * 0.5, y: c.y - 11)
                    )
                }
            }

            // Dynamic Circle Preview
            if isDrawingDynamicCircle, let dc = dynamicCircleCenter {
                let sc = unitToScreen(dc.x, dc.y)
                let rPx = CGFloat(dynamicCircleRadius * pxPerUnit)
                let rect = CGRect(x: sc.x - rPx, y: sc.y - rPx, width: rPx * 2, height: rPx * 2)
                context.fill(Path(ellipseIn: rect), with: .color(Color(hex: "#38BDF8").opacity(0.12)))
                context.stroke(Path(ellipseIn: rect), with: .color(Color(hex: "#38BDF8")), style: StrokeStyle(lineWidth: 2, dash: [6, 4]))

                var radLine = Path()
                radLine.move(to: sc)
                radLine.addLine(to: hoverScreenPt)
                context.stroke(radLine, with: .color(Color(hex: "#FBBF24")), lineWidth: 1.8)
                context.draw(
                    Text("r = \(GeometryAlgorithms.formatNum(dynamicCircleRadius))")
                        .font(CPHFont.mono(10.5, weight: .bold))
                        .foregroundStyle(Color(hex: "#FBBF24")),
                    at: CGPoint(x: (sc.x + hoverScreenPt.x) * 0.5, y: (sc.y + hoverScreenPt.y) * 0.5 - 12)
                )
            }

            // 5. Auto-Closed Polygon Fill
            if store.closePolygon && store.points.count >= 3 {
                var poly = Path()
                for (i, pt) in store.points.enumerated() {
                    let s = unitToScreen(pt.x, pt.y)
                    if i == 0 { poly.move(to: s) } else { poly.addLine(to: s) }
                }
                poly.closeSubpath()
                context.fill(poly, with: .color(Color(hex: "#38BDF8").opacity(0.10)))
                context.stroke(poly, with: .color(Color(hex: "#38BDF8").opacity(0.75)), lineWidth: 1.8)
            }

            // 6. User Segments (with Midpoint Length Pill)
            for seg in store.segments {
                let a = unitToScreen(seg.p1.x, seg.p1.y)
                let b = unitToScreen(seg.p2.x, seg.p2.y)
                let isSel = store.selectedSegmentID == seg.id
                let isHov = hoverSegmentID == seg.id
                let baseCol = Color(hex: seg.colorHex ?? "#38BDF8")
                let strokeCol = isSel ? Color(hex: "#F59E0B") : baseCol

                var p = Path(); p.move(to: a); p.addLine(to: b)
                context.stroke(p, with: .color(strokeCol.opacity(isSel || isHov ? 0.35 : 0.18)), lineWidth: isSel ? 6 : 4)
                context.stroke(p, with: .color(strokeCol), lineWidth: isSel ? 2.8 : 2.2)

                let mid = CGPoint(x: (a.x + b.x) * 0.5, y: (a.y + b.y) * 0.5)
                let dist = hypot(seg.p2.x - seg.p1.x, seg.p2.y - seg.p1.y)
                let distStr = GeometryAlgorithms.formatNum(dist)
                let pillW = max(24, CGFloat(distStr.count) * 6.8 + 10)
                let pillRect = CGRect(x: mid.x - pillW * 0.5, y: mid.y - 8, width: pillW, height: 16)
                context.fill(Path(roundedRect: pillRect, cornerRadius: 4), with: .color(palette.surface.opacity(0.92)))
                context.stroke(Path(roundedRect: pillRect, cornerRadius: 4), with: .color(strokeCol.opacity(0.8)), lineWidth: 0.9)
                context.draw(
                    Text(distStr).font(CPHFont.mono(9.5, weight: .semibold)).foregroundStyle(palette.textPrimary),
                    at: mid
                )
            }

            // 7. Selected Points Path Preview
            let selPts = store.selectedPoints
            if selPts.count >= 2 && store.selectedSegmentID == nil {
                var p = Path()
                for (i, pt) in selPts.enumerated() {
                    let s = unitToScreen(pt.x, pt.y)
                    if i == 0 { p.move(to: s) } else { p.addLine(to: s) }
                }
                context.stroke(p, with: .color(Color(hex: "#38BDF8").opacity(0.7)), style: StrokeStyle(lineWidth: 1.8, dash: [4, 3]))
            }

            // 8. Connecting Segment Preview Line
            if let cid = connectingPointID, let startPt = store.points.first(where: { $0.id == cid }) {
                let sc1 = unitToScreen(startPt.x, startPt.y)
                let targetSc: CGPoint = {
                    if let hID = hoverPointID, hID != cid, let hPt = store.points.first(where: { $0.id == hID }) {
                        return unitToScreen(hPt.x, hPt.y)
                    }
                    return hoverScreenPt
                }()
                var p = Path(); p.move(to: sc1); p.addLine(to: targetSc)
                context.stroke(p, with: .color(Color(hex: "#38BDF8")), style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
            }

            // 9. Points + Halo + Coordinate Pill
            let selSet = Set(store.selectedPointIDsOrdered)
            for pt in store.points {
                let s = unitToScreen(pt.x, pt.y)
                let isSel = selSet.contains(pt.id)
                let isHov = hoverPointID == pt.id
                let isConn = connectingPointID == pt.id
                let r: CGFloat = isHov ? 7.5 : ((isSel || isConn) ? 7.0 : 5.5)

                if isSel || isHov || isConn {
                    let halo = CGRect(x: s.x - (r + 5), y: s.y - (r + 5), width: (r + 5) * 2, height: (r + 5) * 2)
                    context.fill(Path(ellipseIn: halo), with: .color(isSel ? Color(hex: "#38BDF8").opacity(0.32) : Color.white.opacity(0.18)))
                }

                let dotRect = CGRect(x: s.x - r, y: s.y - r, width: r * 2, height: r * 2)
                context.fill(Path(ellipseIn: dotRect), with: .color(Color(hex: pt.colorHex ?? "#0284C7")))
                context.stroke(Path(ellipseIn: dotRect), with: .color(isSel ? Color(hex: "#FDE047") : Color.white), lineWidth: isSel ? 2.2 : 1.6)

                if store.showLabels {
                    let lbl = "\(pt.label) (\(GeometryAlgorithms.formatNum(pt.x)), \(GeometryAlgorithms.formatNum(pt.y)))"
                    let pillW = CGFloat(lbl.count) * 6.8 + 10
                    let pillRect = CGRect(x: s.x + r + 5, y: s.y - 9, width: pillW, height: 18)
                    context.fill(Path(roundedRect: pillRect, cornerRadius: 4), with: .color(palette.surface.opacity(0.88)))
                    context.stroke(Path(roundedRect: pillRect, cornerRadius: 4), with: .color(isSel ? palette.accent : palette.border), lineWidth: 0.9)
                    context.draw(
                        Text(lbl).font(CPHFont.mono(10.5, weight: .semibold)).foregroundStyle(palette.textPrimary),
                        at: CGPoint(x: pillRect.midX, y: pillRect.midY)
                    )
                }
            }
        }
    }

    // MARK: - Hit-Testing, Zoom & Cancel

    private func hitTestPoint(at screenPt: CGPoint) -> GeoPoint? {
        for pt in store.points.reversed() {
            let s = unitToScreen(pt.x, pt.y)
            if hypot(s.x - screenPt.x, s.y - screenPt.y) <= 14 {
                return pt
            }
        }
        return nil
    }

    private func hitTestSegment(at screenPt: CGPoint) -> GeoSegment? {
        for seg in store.segments.reversed() {
            let a = unitToScreen(seg.p1.x, seg.p1.y)
            let b = unitToScreen(seg.p2.x, seg.p2.y)
            let d2 = InkGeometry.distSqToSegment(
                px: Double(screenPt.x), py: Double(screenPt.y),
                ax: Double(a.x), ay: Double(a.y),
                bx: Double(b.x), by: Double(b.y)
            )
            if d2 <= 10.0 * 10.0 {
                return seg
            }
        }
        return nil
    }

    private func hitTestCircleEdge(at screenPt: CGPoint) -> GeoCircle? {
        let pxPerUnit = basePixelsPerUnit * viewportTransform.zoom
        for c in store.circles.reversed() {
            let center = unitToScreen(c.cx, c.cy)
            let rPx = CGFloat(c.r) * pxPerUnit
            let dist = abs(hypot(screenPt.x - center.x, screenPt.y - center.y) - rPx)
            if dist <= 10 {
                return c
            }
        }
        return nil
    }

    private func applyAnchoredZoom(delta: CGFloat, anchor: CGPoint) {
        let oldZoom = viewportTransform.zoom
        let factor = 1.0 + delta
        let newZoom = min(5.0, max(0.2, oldZoom * factor))
        viewportTransform.pan = CGSize(
            width: anchor.x - (anchor.x - viewportTransform.pan.width) * (newZoom / oldZoom),
            height: anchor.y - (anchor.y - viewportTransform.pan.height) * (newZoom / oldZoom)
        )
        viewportTransform.zoom = newZoom
    }

    private func zoomAtCenter(factor: CGFloat) {
        let anchor = CGPoint(x: canvasSize.width * 0.5, y: canvasSize.height * 0.5)
        let oldZoom = viewportTransform.zoom
        let newZoom = min(5.0, max(0.2, oldZoom * factor))
        withAnimation(.snappy(duration: 0.16)) {
            viewportTransform.pan = CGSize(
                width: anchor.x - (anchor.x - viewportTransform.pan.width) * (newZoom / oldZoom),
                height: anchor.y - (anchor.y - viewportTransform.pan.height) * (newZoom / oldZoom)
            )
            viewportTransform.zoom = newZoom
        }
    }

    private func resetOrigin(in explicitSize: CGSize? = nil, animated: Bool) {
        let sz = explicitSize ?? canvasSize
        let apply = {
            viewportTransform.zoom = 1.0
            viewportTransform.pan = CGSize(width: sz.width * 0.5, height: sz.height * 0.5)
        }
        if animated {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) { apply() }
        } else {
            apply()
        }
    }

    private func fitPoints(in explicitSize: CGSize? = nil, animated: Bool) {
        let sz = explicitSize ?? canvasSize
        guard !store.points.isEmpty || !store.circles.isEmpty else {
            resetOrigin(in: sz, animated: animated)
            return
        }
        var minX = Double.infinity, maxX = -Double.infinity
        var minY = Double.infinity, maxY = -Double.infinity
        for p in store.points {
            minX = min(minX, p.x); maxX = max(maxX, p.x)
            minY = min(minY, p.y); maxY = max(maxY, p.y)
        }
        for c in store.circles {
            minX = min(minX, c.cx - c.r); maxX = max(maxX, c.cx + c.r)
            minY = min(minY, c.cy - c.r); maxY = max(maxY, c.cy + c.r)
        }
        let spanX = max(3.0, maxX - minX)
        let spanY = max(3.0, maxY - minY)
        let pad = 90.0
        let scaleX = max(8.0, Double(sz.width) - pad * 2) / spanX
        let scaleY = max(8.0, Double(sz.height) - pad * 2) / spanY
        let targetZoom = CGFloat(max(0.2, min(3.0, min(scaleX, scaleY) / Double(basePixelsPerUnit))))

        let midX = (minX + maxX) * 0.5
        let midY = (minY + maxY) * 0.5
        let pxPerUnit = Double(basePixelsPerUnit * targetZoom)

        let apply = {
            viewportTransform.zoom = targetZoom
            viewportTransform.pan = CGSize(
                width: Double(sz.width) * 0.5 - midX * pxPerUnit,
                height: Double(sz.height) * 0.5 + (store.isMatrixYDown ? -midY * pxPerUnit : midY * pxPerUnit)
            )
        }
        if animated {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) { apply() }
        } else {
            apply()
        }
    }

    private func cancelAllActivities() {
        isDrawingDynamicCircle = false
        dynamicCircleCenter = nil
        connectingPointID = nil
        store.clearSelection()
        if ink.activeTool != .none {
            ink.activeTool = .none
        }
        workspace.showToast("Cancelled active selection & tools", kind: .info)
    }

    @MainActor
    private func exportSnapshotToNotebook() {
        let saved = viewportTransform
        fitPoints(in: CGSize(width: 640, height: 420), animated: false)
        let png = SnapshotExporter.renderPNG(
            view: planeDrawingLayer.frame(width: 640, height: 420).background(palette.canvasBackground)
        )
        viewportTransform = saved
        workspace.pendingSnapshot = VisualizerSnapshotPayload(
            sourceModule: .points,
            title: "Points & Geometry",
            summary: "\(store.points.count) pts, \(store.segments.count) segs, \(store.circles.count) circles",
            pngData: png
        )
        workspace.activeModule = .notebooks
    }
}

// MARK: - Draggable / Resizable / Collapsible Canvas Note Card

private struct GeoCanvasNoteCard: View {
    @Binding var note: GeoCanvasNote
    let canvasSize: CGSize
    let palette: CPHPalette
    let onSave: () -> Void
    let onDelete: () -> Void

    @State private var isEditingTitle = false
    @State private var dragStartOrigin: CGPoint?
    @State private var resizeStartSize: CGSize?

    var body: some View {
        let displayW = min(max(220, note.width), max(220, Double(canvasSize.width) - 24))
        let displayH = note.isCollapsed ? 38.0 : min(max(140, note.height), max(160, Double(canvasSize.height) - 24))

        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.textMuted)

                if isEditingTitle {
                    TextField("Note", text: $note.title)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                        .onSubmit {
                            isEditingTitle = false
                            if note.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { note.title = "Note" }
                            onSave()
                        }
                } else {
                    Text(note.title)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                        .onTapGesture(count: 2) { isEditingTitle = true }
                }

                Spacer(minLength: 4)

                HStack(spacing: 3) {
                    Button {
                        note.fontSize = max(10, note.fontSize - 1)
                        onSave()
                    } label: {
                        Text("−").font(CPHFont.mono(11, weight: .bold))
                            .frame(width: 18, height: 18)
                    }
                    .buttonStyle(.plain)
                    Text("\(Int(note.fontSize))")
                        .font(CPHFont.mono(10, weight: .semibold))
                        .foregroundStyle(palette.textSecondary)
                    Button {
                        note.fontSize = min(44, note.fontSize + 1)
                        onSave()
                    } label: {
                        Text("+").font(CPHFont.mono(11, weight: .bold))
                            .frame(width: 18, height: 18)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .background(palette.surface, in: RoundedRectangle(cornerRadius: 5))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(palette.border, lineWidth: 0.7))

                Button {
                    withAnimation(.snappy(duration: 0.16)) { note.isCollapsed.toggle() }
                    onSave()
                } label: {
                    Image(systemName: note.isCollapsed ? "chevron.down" : "minus")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(palette.textMuted)
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(.plain)

                Button(action: onDelete) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(palette.textMuted)
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 9)
            .frame(height: 36)
            .background(palette.surfaceElevated)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { val in
                        if dragStartOrigin == nil {
                            dragStartOrigin = CGPoint(x: note.x, y: note.y)
                        }
                        if let start = dragStartOrigin {
                            let maxX = max(8, Double(canvasSize.width) - displayW - 8)
                            let maxY = max(8, Double(canvasSize.height) - 44)
                            note.x = max(8, min(maxX, Double(start.x + val.translation.width)))
                            note.y = max(8, min(maxY, Double(start.y + val.translation.height)))
                        }
                    }
                    .onEnded { _ in
                        dragStartOrigin = nil
                        onSave()
                    }
            )

            if !note.isCollapsed {
                Divider().overlay(palette.border)
                ZStack(alignment: .bottomTrailing) {
                    TextEditor(text: Binding(
                        get: { note.text },
                        set: { note.text = $0; onSave() }
                    ))
                    .font(.system(size: note.fontSize))
                    .foregroundStyle(palette.textPrimary)
                    .padding(8)
                    .scrollContentBackground(.hidden)
                    .background(palette.surface.opacity(0.95))

                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(palette.textMuted)
                        .padding(6)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 1)
                                .onChanged { val in
                                    if resizeStartSize == nil {
                                        resizeStartSize = CGSize(width: note.width, height: note.height)
                                    }
                                    if let start = resizeStartSize {
                                        let maxW = max(220, Double(canvasSize.width) - 24)
                                        let maxH = max(140, Double(canvasSize.height) - 24)
                                        note.width = max(220, min(maxW, Double(start.width + val.translation.width)))
                                        note.height = max(140, min(maxH, Double(start.height + val.translation.height)))
                                    }
                                }
                                .onEnded { _ in
                                    resizeStartSize = nil
                                    onSave()
                                }
                        )
                }
            }
        }
        .frame(width: displayW, height: displayH)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(palette.border, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.28), radius: 10, y: 4)
        .position(x: note.x + displayW * 0.5, y: note.y + displayH * 0.5)
    }
}
