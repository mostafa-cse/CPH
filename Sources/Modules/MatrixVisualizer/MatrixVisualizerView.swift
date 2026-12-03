import Observation
import SwiftUI

@Observable
public final class MatrixStore {
    public var items: [MatrixGridEntry] = []
    public var activeItemIndex: Int = 0
    public var selectionMode: MatrixSelectionMode = .rect
    public var inputMode: MatrixInputMode = .auto
    public var dirMode: MatrixDirMode = .four
    public var selectedCoords: Set<GridCoord> = []
    public var activeColorHex: String = "#38BDF8"
    public var autoPaintOnSelect: Bool = false

    public var showPrefixTable: Bool = false
    public var showDiffArray: Bool = false
    public var showHeatmap: Bool = false
    public var showSubscripts: Bool = false
    public var show1DIndex: Bool = false
    public var slidingWindowK: Int = 3
    public var slidingWindowStep: Int = 0
    public var rangeDelta: Int = 1

    public var activeOverlay: MatrixAlgoOverlay?

    private var undoStack: [[MatrixGridEntry]] = []
    private var redoStack: [[MatrixGridEntry]] = []
    private let storageKey = "matrix_items_v1"

    public init() {
        if let saved = WorkspaceStore.shared.loadCodable([MatrixGridEntry].self, key: storageKey), !saved.isEmpty {
            items = saved
        } else {
            var starter = MatrixGridEntry(name: "Grid 1", kind: .grid, rows: 6, cols: 6)
            let sample = "3 1 4 1 5 9\n2 6 5 3 5 8\n9 7 9 3 2 3\n8 4 6 2 6 4\n3 3 8 3 2 7\n9 5 0 2 8 8"
            starter = MatrixAlgorithms.parseBatchInput(sample, into: starter, mode: .auto, isOneIndexed: false, isReversed: false)
            items = [starter]
        }
    }

    public var activeItem: MatrixGridEntry {
        get { items[min(max(0, activeItemIndex), max(0, items.count - 1))] }
        set {
            let idx = min(max(0, activeItemIndex), max(0, items.count - 1))
            guard items.indices.contains(idx) else { return }
            items[idx] = newValue
            save()
        }
    }

    public var submatrixStats: SubmatrixStats {
        guard !selectedCoords.isEmpty else { return .empty }
        let sorted = selectedCoords.sorted { ($0.r, $0.c) < ($1.r, $1.c) }
        let minR = sorted.map(\.r).min() ?? 0
        let maxR = sorted.map(\.r).max() ?? 0
        let minC = sorted.map(\.c).min() ?? 0
        let maxC = sorted.map(\.c).max() ?? 0
        let range = "(\(minR),\(minC))..(\(maxR),\(maxC))"
        return MatrixAlgorithms.computeSubmatrixStats(activeItem, selected: sorted, rangeText: range)
    }

    public func pushUndo() {
        undoStack.append(items)
        if undoStack.count > 35 { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    public func undo() {
        guard let prev = undoStack.popLast() else { return }
        redoStack.append(items)
        items = prev
        activeOverlay = nil
        save()
    }

    public func redo() {
        guard let nxt = redoStack.popLast() else { return }
        undoStack.append(items)
        items = nxt
        activeOverlay = nil
        save()
    }

    public func addItem(kind: MatrixBoardKind, cloneActive: Bool = false) {
        pushUndo()
        let base = activeItem
        if cloneActive {
            var copy = base
            copy.id = UUID()
            copy.name = "\(base.name) Copy"
            copy.offsetX += Double(base.cols * 44 + 80)
            items.append(copy)
        } else {
            let n = items.count + 1
            let entry = MatrixGridEntry(
                name: kind == .chess ? "Board \(n)" : "Grid \(n)",
                kind: kind,
                rows: kind == .chess ? 8 : 6,
                cols: kind == .chess ? 8 : 6,
                offsetX: base.offsetX + Double(base.cols * 44 + 80),
                offsetY: base.offsetY
            )
            items.append(entry)
        }
        activeItemIndex = items.count - 1
        activeOverlay = nil
        save()
    }

    public func removeActiveItem() {
        guard items.count > 1 else { return }
        pushUndo()
        items.remove(at: activeItemIndex)
        activeItemIndex = min(activeItemIndex, items.count - 1)
        activeOverlay = nil
        save()
    }

    public func resizeActive(rows: Int, cols: Int) {
        pushUndo()
        activeItem = MatrixAlgorithms.resizePreserving(activeItem, newRows: rows, newCols: cols)
        activeOverlay = nil
    }

    public func parseInput(_ raw: String, isOneIdx: Bool, isRev: Bool) {
        pushUndo()
        activeItem = MatrixAlgorithms.parseBatchInput(raw, into: activeItem, mode: inputMode, isOneIndexed: isOneIdx, isReversed: isRev)
        activeOverlay = nil
    }

    public func buildSelection(from start: GridCoord, to end: GridCoord) {
        let item = activeItem
        var next = Set<GridCoord>()
        let rLo = max(0, min(start.r, end.r))
        let rHi = min(item.rows - 1, max(start.r, end.r))
        let cLo = max(0, min(start.c, end.c))
        let cHi = min(item.cols - 1, max(start.c, end.c))

        switch selectionMode {
        case .cell:
            if end.r >= 0 && end.r < item.rows && end.c >= 0 && end.c < item.cols {
                next.insert(end)
            }
        case .rect:
            if rLo <= rHi && cLo <= cHi {
                for r in rLo...rHi { for c in cLo...cHi { next.insert(GridCoord(r, c)) } }
            }
        case .row:
            if rLo <= rHi {
                for r in rLo...rHi { for c in 0..<item.cols { next.insert(GridCoord(r, c)) } }
            }
        case .col:
            if cLo <= cHi {
                for r in 0..<item.rows { for c in cLo...cHi { next.insert(GridCoord(r, c)) } }
            }
        case .diag:
            let diff = start.r - start.c
            for r in 0..<item.rows {
                let c = r - diff
                if c >= 0 && c < item.cols { next.insert(GridCoord(r, c)) }
            }
        case .antidiag:
            let sum = start.r + start.c
            for r in 0..<item.rows {
                let c = sum - r
                if c >= 0 && c < item.cols { next.insert(GridCoord(r, c)) }
            }
        }
        selectedCoords = next
        if autoPaintOnSelect {
            applyColorToSelection(activeColorHex)
        }
    }

    public func applyColorToSelection(_ hex: String?) {
        guard !selectedCoords.isEmpty else { return }
        pushUndo()
        var item = activeItem
        for coord in selectedCoords where coord.r < item.rows && coord.c < item.cols {
            item.cells[coord.r][coord.c].colorHex = hex
        }
        activeItem = item
    }

    public func stepSlidingWindow(deltaStep: Int) {
        let item = activeItem
        let k = max(1, min(min(item.rows, item.cols), slidingWindowK))
        let totalR = item.rows - k + 1
        let totalC = item.cols - k + 1
        let total = max(1, totalR * totalC)
        slidingWindowStep = (slidingWindowStep + deltaStep + total) % total
        let sr = slidingWindowStep / totalC
        let sc = slidingWindowStep % totalC
        var coords: [GridCoord] = []
        for r in sr..<(sr + k) {
            for c in sc..<(sc + k) {
                coords.append(GridCoord(r, c))
            }
        }
        selectedCoords = Set(coords)
        let stats = submatrixStats
        activeOverlay = MatrixAlgoOverlay(
            kind: .slidingWindow,
            values: Array(repeating: Array(repeating: nil, count: item.cols), count: item.rows),
            summaryText: "\(k)×\(k) Window #\(slidingWindowStep + 1)/\(total) · Sum = \(stats.sumText)"
        )
    }

    public func save() {
        WorkspaceStore.shared.saveCodable(items, key: storageKey)
    }
}

public struct MatrixVisualizerView: View {
    @Bindable public var store: MatrixStore
    @Bindable public var ink: InkController
    @Bindable public var workspace: AppWorkspaceState

    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var viewportTransform = CanvasViewportTransform(pan: CGSize(width: 80, height: 80), zoom: 1.0)
    @State private var lastPanDrag: CGSize = .zero
    @State private var basePinchZoom: CGFloat?
    @State private var rowInput: Int = 6
    @State private var colInput: Int = 6
    @State private var qsR1: Int = 0
    @State private var qsC1: Int = 0
    @State private var qsR2: Int = 2
    @State private var qsC2: Int = 2
    @State private var editingCoord: GridCoord?
    @State private var editingText: String = ""
    @State private var dragStartCell: GridCoord?
    @State private var draggingBoardIdx: Int?
    @State private var isInspectorSheetPresented = false

    private let inkScope = "matrix_canvas"
    private let cellSize: CGFloat = 44

    public init(store: MatrixStore, ink: InkController, workspace: AppWorkspaceState) {
        self.store = store
        self.ink = ink
        self.workspace = workspace
    }

    private var palette: CPHPalette { workspace.palette }
    private var isCompactWidth: Bool { sizeClass == .compact }

    public var body: some View {
        HStack(spacing: 0) {
            if workspace.isSidebarVisible && !isCompactWidth {
                sidebarContent
                    .frame(width: 325)
                Divider().overlay(palette.border)
            }

            ZStack {
                palette.canvasBackground.ignoresSafeArea()
                matrixCanvasStage

                VStack {
                    if ink.activeTool != .none {
                        WhiteboardToolbarView(ink: ink, scope: inkScope, theme: workspace.themeMode)
                    } else {
                        topActionBar
                    }
                    Spacer()
                }
                .padding(.top, workspace.isFullDisplayMode ? 52 : 10)
                .padding(.horizontal, 12)

                VStack {
                    Spacer()
                    if let ov = store.activeOverlay {
                        Text(ov.summaryText)
                            .font(CPHFont.mono(12, weight: .semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay(Capsule().stroke(palette.accent, lineWidth: 1))
                    }
                    HStack {
                        Text("Grid: \(store.activeItem.rows)×\(store.activeItem.cols) · Zoom \(Int(viewportTransform.zoom * 100))%")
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
                    .navigationTitle("Matrix Inspector")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { isInspectorSheetPresented = false }
                        }
                    }
            }
        }
        .alert("Edit Cell", isPresented: Binding(
            get: { editingCoord != nil },
            set: { if !$0 { editingCoord = nil } }
        )) {
            TextField("Value (# for wall, S/E for path)", text: $editingText)
            Button("Save") {
                if let coord = editingCoord {
                    store.pushUndo()
                    var item = store.activeItem
                    item.cells[coord.r][coord.c].val = editingText
                    item.cells[coord.r][coord.c].isWall = (editingText == "#")
                    if editingText == "S" && !item.startCells.contains(coord) { item.startCells.append(coord) }
                    if editingText == "E" || editingText == "T" { item.endCell = coord }
                    item.inputText = MatrixAlgorithms.serializeMatrixIO(item)
                    store.activeItem = item
                }
                editingCoord = nil
            }
            Button("Cancel", role: .cancel) { editingCoord = nil }
        }
        .onAppear {
            rowInput = store.activeItem.rows
            colInput = store.activeItem.cols
        }
    }

    // MARK: - Sidebar

    private var sidebarContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Multi-grid & Mixed Chessboard Switcher
                VStack(alignment: .leading, spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(Array(store.items.enumerated()), id: \.element.id) { idx, item in
                                Button(item.name) {
                                    store.activeItemIndex = idx
                                    rowInput = item.rows
                                    colInput = item.cols
                                    store.activeOverlay = nil
                                }
                                .buttonStyle(.bordered)
                                .tint(store.activeItemIndex == idx ? palette.accent : palette.textMuted)
                                .controlSize(.small)
                            }
                            Button("+ Grid") { store.addItem(kind: .grid) }
                                .buttonStyle(.borderedProminent).controlSize(.small)
                            Button("+ Chess") { store.addItem(kind: .chess) }
                                .buttonStyle(.bordered).controlSize(.small)
                        }
                    }
                    HStack(spacing: 6) {
                        Button("Clone") { store.addItem(kind: store.activeItem.kind, cloneActive: true) }
                            .buttonStyle(.bordered).controlSize(.small)
                        Button("Remove", role: .destructive) { store.removeActiveItem() }
                            .buttonStyle(.bordered).controlSize(.small)
                            .disabled(store.items.count <= 1)
                        Button("Undo") { store.undo() }.buttonStyle(.bordered).controlSize(.small)
                        Button("Redo") { store.redo() }.buttonStyle(.bordered).controlSize(.small)
                    }
                }

                Divider().overlay(palette.border)

                // Dimensions + Generators
                VStack(alignment: .leading, spacing: 8) {
                    Text("DIMENSIONS (\(store.activeItem.rows)×\(store.activeItem.cols))")
                        .font(CPHFont.mono(11, weight: .bold))
                        .foregroundStyle(palette.textMuted)
                    HStack {
                        Stepper("R: \(rowInput)", value: $rowInput, in: 1...100)
                            .font(CPHFont.mono(11))
                        Stepper("C: \(colInput)", value: $colInput, in: 1...100)
                            .font(CPHFont.mono(11))
                    }
                    HStack(spacing: 6) {
                        Button("Apply") { store.resizeActive(rows: rowInput, cols: colInput) }
                            .buttonStyle(.borderedProminent).controlSize(.small)
                        Button("Random") {
                            store.pushUndo()
                            store.activeItem = MatrixAlgorithms.fillRandom(store.activeItem)
                        }.buttonStyle(.bordered).controlSize(.small)
                        Button("Maze") {
                            store.pushUndo()
                            store.activeItem = MatrixAlgorithms.generateMaze(store.activeItem)
                        }.buttonStyle(.bordered).controlSize(.small)
                        Button("Clear") {
                            store.pushUndo()
                            var next = store.activeItem
                            next.cells = Array(repeating: Array(repeating: MatrixCell(), count: next.cols), count: next.rows)
                            store.activeItem = next
                            store.activeOverlay = nil
                        }.buttonStyle(.bordered).controlSize(.small)
                    }
                }

                Divider().overlay(palette.border)

                // Two-Way Input
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("INPUT")
                            .font(CPHFont.mono(11, weight: .bold))
                            .foregroundStyle(palette.textMuted)
                        Spacer()
                        Picker("Mode", selection: $store.inputMode) {
                            Text("Auto").tag(MatrixInputMode.auto)
                            Text("Matrix").tag(MatrixInputMode.matrix)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 126)
                        Menu("Export") {
                            Button("Copy C++ Matrix") {
                                PlatformClipboard.copy(MatrixAlgorithms.exportCpp(store.activeItem))
                                workspace.showToast("Copied C++ 2D vector", kind: .success)
                            }
                            Button("Copy R C & Matrix") {
                                PlatformClipboard.copy(MatrixAlgorithms.serializeMatrixIO(store.activeItem))
                                workspace.showToast("Copied matrix I/O", kind: .success)
                            }
                            Button("Send Snapshot to Notebook") { exportSnapshotToNotebook() }
                        }
                        .font(.caption.weight(.semibold))
                    }

                    TextEditor(text: Binding(
                        get: { store.activeItem.inputText },
                        set: { store.parseInput($0, isOneIdx: workspace.indexingMode == .one, isRev: workspace.isReversedIndexing) }
                    ))
                    .font(CPHFont.mono(12))
                    .frame(height: 100)
                    .padding(6)
                    .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.border, lineWidth: 1))
                    .scrollContentBackground(.hidden)
                }

                Divider().overlay(palette.border)

                // Selection Mode & Quick Range
                VStack(alignment: .leading, spacing: 8) {
                    Text("SELECTION & COLOR")
                        .font(CPHFont.mono(11, weight: .bold))
                        .foregroundStyle(palette.textMuted)
                    Picker("Selection", selection: $store.selectionMode) {
                        ForEach(MatrixSelectionMode.allCases) { m in
                            Text(m.title).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack(spacing: 4) {
                        TextField("r1", value: $qsR1, format: .number).textFieldStyle(.roundedBorder)
                        TextField("c1", value: $qsC1, format: .number).textFieldStyle(.roundedBorder)
                        TextField("r2", value: $qsR2, format: .number).textFieldStyle(.roundedBorder)
                        TextField("c2", value: $qsC2, format: .number).textFieldStyle(.roundedBorder)
                        Button("Go") {
                            let r1 = workspace.fromDisplayIndex(qsR1, count: store.activeItem.rows)
                            let c1 = workspace.fromDisplayIndex(qsC1, count: store.activeItem.cols)
                            let r2 = workspace.fromDisplayIndex(qsR2, count: store.activeItem.rows)
                            let c2 = workspace.fromDisplayIndex(qsC2, count: store.activeItem.cols)
                            store.buildSelection(from: GridCoord(r1, c1), to: GridCoord(r2, c2))
                        }
                        .buttonStyle(.borderedProminent).controlSize(.small)
                    }
                    .font(CPHFont.mono(11))

                    HStack(spacing: 6) {
                        ForEach(["#38BDF8", "#10B981", "#F59E0B", "#F43F5E", "#A855F7", "#14B8A6"], id: \.self) { hex in
                            Button {
                                store.activeColorHex = hex
                                store.applyColorToSelection(hex)
                            } label: {
                                Circle().fill(Color(hex: hex)).frame(width: 20, height: 20)
                                    .overlay(Circle().stroke(store.activeColorHex == hex ? Color.white : Color.clear, lineWidth: 2))
                            }
                            .buttonStyle(.plain)
                        }
                        Button("Clear") { store.applyColorToSelection(nil) }
                            .buttonStyle(.bordered).controlSize(.mini)
                        Spacer()
                        Toggle("Auto", isOn: $store.autoPaintOnSelect)
                            .toggleStyle(.button).controlSize(.mini)
                    }
                }

                Divider().overlay(palette.border)

                // 2D Submatrix Calculator & BigInt Stats
                let st = store.submatrixStats
                VStack(alignment: .leading, spacing: 6) {
                    Text("2D PREFIX & SUBMATRIX STATS")
                        .font(CPHFont.mono(11, weight: .bold))
                        .foregroundStyle(palette.textMuted)
                    VStack(alignment: .leading, spacing: 3) {
                        statLine("Range", st.rangeText)
                        statLine("Area / Sum", "\(st.area) / \(st.sumText)")
                        statLine("Min / Max", "\(st.minText) / \(st.maxText)")
                        statLine("Avg / XOR", "\(st.avgText) / \(st.xorText)")
                        statLine("GCD", st.gcdText)
                    }
                    .padding(8)
                    .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 118))], spacing: 6) {
                        Toggle("Prefix Table", isOn: $store.showPrefixTable).toggleStyle(.button).controlSize(.small)
                        Toggle("Diff Array", isOn: $store.showDiffArray).toggleStyle(.button).controlSize(.small)
                        Toggle("Heatmap", isOn: $store.showHeatmap).toggleStyle(.button).controlSize(.small)
                        Toggle("(r,c) Subscript", isOn: $store.showSubscripts).toggleStyle(.button).controlSize(.small)
                        Toggle("1D Index", isOn: $store.show1DIndex).toggleStyle(.button).controlSize(.small)
                    }
                }

                Divider().overlay(palette.border)

                // Solvers, Sliding Window & Transforms
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("ALGORITHMS")
                            .font(CPHFont.mono(11, weight: .bold))
                            .foregroundStyle(palette.textMuted)
                        Spacer()
                        Picker("Dir", selection: $store.dirMode) {
                            Text("4-Dir").tag(MatrixDirMode.four)
                            Text("8-Dir").tag(MatrixDirMode.eight)
                        }
                        .pickerStyle(.segmented).frame(width: 115)
                    }

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 118))], spacing: 6) {
                        Button("2D Kadane") {
                            let res = MatrixAlgorithms.runKadane2D(store.activeItem)
                            store.activeOverlay = res.overlay
                            store.selectedCoords = Set(res.selection)
                        }
                        Button("BFS Path") { store.activeOverlay = MatrixAlgorithms.runBFS(store.activeItem, dirMode: store.dirMode) }
                        Button("Dijkstra") { store.activeOverlay = MatrixAlgorithms.runDijkstra(store.activeItem, dirMode: store.dirMode) }
                        Button("Components") { store.activeOverlay = MatrixAlgorithms.runComponents(store.activeItem, dirMode: store.dirMode) }
                        Button("DP Min Path") { store.activeOverlay = MatrixAlgorithms.runDPMinPath(store.activeItem) }
                        Button("DP Ways") { store.activeOverlay = MatrixAlgorithms.runDPWays(store.activeItem) }
                        Button("Spiral") { store.activeOverlay = MatrixAlgorithms.runSpiralOverlay(store.activeItem) }
                        Button("Rings") { store.activeOverlay = MatrixAlgorithms.runRingLayersOverlay(store.activeItem) }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    HStack(spacing: 6) {
                        Stepper("Win k=\(store.slidingWindowK)", value: $store.slidingWindowK, in: 1...12)
                            .font(CPHFont.mono(11))
                        Button("Prev") { store.stepSlidingWindow(deltaStep: -1) }
                            .buttonStyle(.bordered).controlSize(.small)
                        Button("Next") { store.stepSlidingWindow(deltaStep: 1) }
                            .buttonStyle(.borderedProminent).controlSize(.small)
                    }

                    HStack(spacing: 6) {
                        Stepper("Δ=\(store.rangeDelta)", value: $store.rangeDelta, in: -100...100)
                            .font(CPHFont.mono(11))
                        Button("+Δ") {
                            store.pushUndo()
                            store.activeItem = MatrixAlgorithms.applyRangeDelta(store.activeItem, coords: Array(store.selectedCoords), delta: store.rangeDelta)
                        }
                        .buttonStyle(.bordered).controlSize(.small)
                        Button("-Δ") {
                            store.pushUndo()
                            store.activeItem = MatrixAlgorithms.applyRangeDelta(store.activeItem, coords: Array(store.selectedCoords), delta: -store.rangeDelta)
                        }
                        .buttonStyle(.bordered).controlSize(.small)
                    }

                    HStack(spacing: 6) {
                        Button("Rot 90°") { store.pushUndo(); store.activeItem = MatrixAlgorithms.rotateCW(store.activeItem) }
                        Button("Transpose") { store.pushUndo(); store.activeItem = MatrixAlgorithms.transpose(store.activeItem) }
                        Button("Flip H") { store.pushUndo(); store.activeItem = MatrixAlgorithms.flipH(store.activeItem) }
                        Button("Flip V") { store.pushUndo(); store.activeItem = MatrixAlgorithms.flipV(store.activeItem) }
                    }
                    .buttonStyle(.bordered).controlSize(.small)
                }
            }
            .padding(12)
        }
        .background(palette.sidebarBackground)
    }

    private func statLine(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(palette.textMuted)
            Spacer()
            Text(value).font(CPHFont.mono(11, weight: .bold)).foregroundStyle(palette.textPrimary).lineLimit(1)
        }
    }

    // MARK: - Canvas Rendering & Interaction

    private var topActionBar: some View {
        HStack(spacing: 8) {
            if isCompactWidth || !workspace.isSidebarVisible {
                Button {
                    if isCompactWidth { isInspectorSheetPresented = true } else { workspace.isSidebarVisible = true }
                } label: { Image(systemName: "sidebar.left") }
                .buttonStyle(.bordered).controlSize(.small)
            }
            Button { ink.selectTool(.fountainPen) } label: { Label("Pen", systemImage: "pencil.tip") }
                .buttonStyle(.borderless).font(.caption)
            Button { ink.selectTool(.lasso) } label: { Label("Lasso", systemImage: "lasso") }
                .buttonStyle(.borderless).font(.caption)
            Button { ink.selectTool(.laser) } label: { Label("Laser", systemImage: "laser.burst").foregroundStyle(Color(hex: "#F43F5E")) }
                .buttonStyle(.borderless).font(.caption)
            if store.activeOverlay != nil {
                Button("Clear Overlay") { store.activeOverlay = nil }
                    .buttonStyle(.bordered).controlSize(.small)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
    }

    private var matrixCanvasStage: some View {
        ZStack {
            matrixDrawingLayer
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { val in
                            if dragStartCell == nil && draggingBoardIdx == nil && lastPanDrag == .zero {
                                if let bIdx = hitTestHeaderPill(at: val.startLocation) {
                                    draggingBoardIdx = bIdx
                                    store.activeItemIndex = bIdx
                                    lastPanDrag = val.translation
                                } else if let hit = hitTestCell(at: val.startLocation) {
                                    store.activeItemIndex = hit.itemIdx
                                    dragStartCell = hit.coord
                                    store.buildSelection(from: hit.coord, to: hit.coord)
                                } else {
                                    lastPanDrag = val.translation
                                }
                            } else if let bIdx = draggingBoardIdx {
                                let dx = Double((val.translation.width - lastPanDrag.width) / max(0.2, viewportTransform.zoom))
                                let dy = Double((val.translation.height - lastPanDrag.height) / max(0.2, viewportTransform.zoom))
                                lastPanDrag = val.translation
                                store.items[bIdx].offsetX += dx
                                store.items[bIdx].offsetY += dy
                            } else if let start = dragStartCell, let cur = hitTestCell(at: val.location), cur.itemIdx == store.activeItemIndex {
                                store.buildSelection(from: start, to: cur.coord)
                            } else {
                                let dx = val.translation.width - lastPanDrag.width
                                let dy = val.translation.height - lastPanDrag.height
                                lastPanDrag = val.translation
                                viewportTransform.pan.width += dx
                                viewportTransform.pan.height += dy
                            }
                        }
                        .onEnded { val in
                            if hypot(val.translation.width, val.translation.height) < 5,
                               let hit = hitTestCell(at: val.location) {
                                if store.selectedCoords == [hit.coord] {
                                    editingCoord = hit.coord
                                    editingText = store.items[hit.itemIdx].cells[hit.coord.r][hit.coord.c].val
                                }
                            }
                            lastPanDrag = .zero
                            dragStartCell = nil
                            draggingBoardIdx = nil
                            store.save()
                        }
                )
                .gesture(
                    MagnifyGesture()
                        .onChanged { val in
                            if basePinchZoom == nil { basePinchZoom = viewportTransform.zoom }
                            viewportTransform.zoom = min(3.0, max(0.25, (basePinchZoom ?? 1.0) * val.magnification))
                        }
                        .onEnded { _ in basePinchZoom = nil }
                )

            WorldInkOverlayView(ink: ink, scope: inkScope, theme: workspace.themeMode, transform: viewportTransform)
        }
    }

    private var matrixDrawingLayer: some View {
        let prefixOverlay = store.showPrefixTable ? MatrixAlgorithms.computePrefixOverlay(store.activeItem) : nil
        let diffOverlay = store.showDiffArray ? MatrixAlgorithms.computeDiffOverlay(store.activeItem) : nil

        return Canvas { context, _ in
            let sz = cellSize * viewportTransform.zoom
            for (itemIdx, item) in store.items.enumerated() {
                let isActive = itemIdx == store.activeItemIndex
                let origin = viewportTransform.worldToScreen(CGPoint(x: item.offsetX, y: item.offsetY))

                // Draggable Header Pill
                let pillRect = CGRect(x: origin.x, y: origin.y - 38, width: 128, height: 24)
                context.fill(Path(roundedRect: pillRect, cornerRadius: 6), with: .color(isActive ? palette.accent : palette.surfaceElevated))
                context.draw(
                    Text("\(item.name) (\(item.rows)×\(item.cols))")
                        .font(CPHFont.mono(10, weight: .bold))
                        .foregroundStyle(isActive ? Color.white : palette.textSecondary),
                    at: CGPoint(x: pillRect.midX, y: pillRect.midY)
                )

                // Heatmap min/max range for active grid
                var minNum = Double.infinity, maxNum = -Double.infinity
                if isActive && store.showHeatmap {
                    for row in item.cells {
                        for cell in row where !cell.isWall {
                            let v = MatrixAlgorithms.numericValue(cell.val)
                            minNum = min(minNum, v); maxNum = max(maxNum, v)
                        }
                    }
                }

                // Row & Col Index Headers (0-idx / 1-idx / Rev)
                for c in 0..<item.cols {
                    let dispC = workspace.displayIndex(c, count: item.cols)
                    context.draw(
                        Text("\(dispC)").font(CPHFont.mono(max(8, 10 * viewportTransform.zoom))).foregroundStyle(palette.textMuted),
                        at: CGPoint(x: origin.x + (CGFloat(c) + 0.5) * sz, y: origin.y - 9)
                    )
                }
                for r in 0..<item.rows {
                    let dispR = workspace.displayIndex(r, count: item.rows)
                    context.draw(
                        Text("\(dispR)").font(CPHFont.mono(max(8, 10 * viewportTransform.zoom))).foregroundStyle(palette.textMuted),
                        at: CGPoint(x: origin.x - 14, y: origin.y + (CGFloat(r) + 0.5) * sz)
                    )
                }

                // Cells
                for r in 0..<item.rows {
                    for c in 0..<item.cols {
                        let cell = item.cells[r][c]
                        let rect = CGRect(x: origin.x + CGFloat(c) * sz, y: origin.y + CGFloat(r) * sz, width: sz, height: sz)
                        let isSelected = isActive && store.selectedCoords.contains(GridCoord(r, c))

                        var fill: Color = item.kind == .chess
                            ? (((r + c) % 2 == 0) ? palette.chessLight : palette.chessDark)
                            : palette.surface

                        if cell.isWall {
                            fill = Color(hex: "#0F172A")
                        } else if let hex = cell.colorHex {
                            fill = Color(hex: hex).opacity(0.38)
                        } else if isActive, let algoCol = store.activeOverlay?.cellColors?[r][c] {
                            fill = Color(hex: algoCol).opacity(0.42)
                        } else if isActive && store.showHeatmap && maxNum > minNum {
                            let t = (MatrixAlgorithms.numericValue(cell.val) - minNum) / (maxNum - minNum)
                            fill = Color(hex: "#155DFC").opacity(0.12 + t * 0.62)
                        }

                        context.fill(Path(rect), with: .color(fill))
                        context.stroke(
                            Path(rect),
                            with: .color(isSelected ? Color(hex: "#38BDF8") : palette.border),
                            lineWidth: isSelected ? 2.2 : 0.8
                        )

                        let displayVal: String = {
                            if isActive, let ov = store.activeOverlay, r < ov.values.count, c < ov.values[r].count, let v = ov.values[r][c] {
                                return v
                            }
                            if isActive, let p = prefixOverlay, let v = p.values[r][c] { return v }
                            if isActive, let d = diffOverlay, let v = d.values[r][c] { return v }
                            return cell.val
                        }()

                        context.draw(
                            Text(displayVal)
                                .font(CPHFont.mono(max(9, 13 * viewportTransform.zoom), weight: .semibold))
                                .foregroundStyle(cell.isWall ? Color(hex: "#F43F5E") : palette.textPrimary),
                            at: CGPoint(x: rect.midX, y: rect.midY)
                        )

                        if isActive && (store.showSubscripts || store.show1DIndex) {
                            let sub = store.show1DIndex
                                ? "\(r * item.cols + c)"
                                : "\(workspace.displayIndex(r, count: item.rows)),\(workspace.displayIndex(c, count: item.cols))"
                            context.draw(
                                Text(sub).font(CPHFont.mono(max(6, 7.5 * viewportTransform.zoom))).foregroundStyle(palette.textMuted),
                                at: CGPoint(x: rect.minX + 12 * viewportTransform.zoom, y: rect.maxY - 8 * viewportTransform.zoom)
                            )
                        }
                    }
                }

                // Path overlay (BFS / Dijkstra / DP Min / Spiral)
                if isActive, let path = store.activeOverlay?.path, path.count >= 2 {
                    var pathShape = Path()
                    for (i, coord) in path.enumerated() {
                        let pt = CGPoint(
                            x: origin.x + (CGFloat(coord.c) + 0.5) * sz,
                            y: origin.y + (CGFloat(coord.r) + 0.5) * sz
                        )
                        if i == 0 { pathShape.move(to: pt) } else { pathShape.addLine(to: pt) }
                    }
                    context.stroke(pathShape, with: .color(Color(hex: "#FBBF24")), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                }
            }
        }
    }

    private func hitTestHeaderPill(at screenPt: CGPoint) -> Int? {
        for (idx, item) in store.items.enumerated().reversed() {
            let origin = viewportTransform.worldToScreen(CGPoint(x: item.offsetX, y: item.offsetY))
            let rect = CGRect(x: origin.x, y: origin.y - 38, width: 128, height: 26)
            if rect.contains(screenPt) { return idx }
        }
        return nil
    }

    private func hitTestCell(at screenPt: CGPoint) -> (itemIdx: Int, coord: GridCoord)? {
        let sz = cellSize * viewportTransform.zoom
        for (idx, item) in store.items.enumerated().reversed() {
            let origin = viewportTransform.worldToScreen(CGPoint(x: item.offsetX, y: item.offsetY))
            let c = Int(floor((screenPt.x - origin.x) / sz))
            let r = Int(floor((screenPt.y - origin.y) / sz))
            if r >= 0 && r < item.rows && c >= 0 && c < item.cols {
                return (idx, GridCoord(r, c))
            }
        }
        return nil
    }

    private var zoomPill: some View {
        HStack(spacing: 6) {
            Button { viewportTransform.zoom = max(0.25, viewportTransform.zoom - 0.15) } label: { Image(systemName: "minus") }
            Button { viewportTransform.zoom = min(3.0, viewportTransform.zoom + 0.15) } label: { Image(systemName: "plus") }
            Button("1:1") { viewportTransform.zoom = 1.0; viewportTransform.pan = CGSize(width: 80, height: 80) }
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
        viewportTransform = CanvasViewportTransform(pan: CGSize(width: 48, height: 54), zoom: 0.9)
        let png = SnapshotExporter.renderPNG(
            view: matrixDrawingLayer.frame(width: 640, height: 420).background(palette.canvasBackground)
        )
        viewportTransform = saved
        workspace.pendingSnapshot = VisualizerSnapshotPayload(
            sourceModule: .matrix,
            title: store.activeItem.name,
            summary: "\(store.activeItem.rows)×\(store.activeItem.cols) matrix",
            pngData: png
        )
        workspace.activeModule = .notebooks
    }
}
