import Observation
import SwiftUI
#if os(macOS)
import AppKit
#endif

@Observable
public final class MatrixStore {
    public var items: [MatrixGridEntry] = []
    public var activeItemIndex: Int = 0
    public var notes: [MatrixCanvasNote] = []

    public var selectionMode: MatrixSelectionMode = .rect
    public var selectionAnchorRect: (r1: Int, c1: Int, r2: Int, c2: Int)?
    public var selectedCoords: Set<GridCoord> = []

    public var inputMode: MatrixInputMode = .auto
    public var activeColorHex: String? = "#38BDF8"
    public var autoPaintOnSelect: Bool = false

    public var showPrefixTable: Bool = false
    public var showHeatmap: Bool = false
    public var showSubscripts: Bool = false

    private var undoStack: [[MatrixGridEntry]] = []
    private var redoStack: [[MatrixGridEntry]] = []
    private let maxUndo = 40
    private let storageKey = "matrix_items_v1"
    private let notesStorageKey = "matrix_canvas_notes_v1"

    public init() {
        if let saved = WorkspaceStore.shared.loadCodable([MatrixGridEntry].self, key: storageKey), !saved.isEmpty {
            items = saved
        } else {
            let starter = MatrixGridEntry(name: "Grid 1", kind: .grid, rows: 10, cols: 10)
            items = [starter]
        }
        if let savedNotes = WorkspaceStore.shared.loadCodable([MatrixCanvasNote].self, key: notesStorageKey) {
            notes = savedNotes
        }
    }

    public var canUndo: Bool { !undoStack.isEmpty }
    public var canRedo: Bool { !redoStack.isEmpty }

    public var activeItem: MatrixGridEntry {
        get { items[min(max(0, activeItemIndex), max(0, items.count - 1))] }
        set {
            let idx = min(max(0, activeItemIndex), max(0, items.count - 1))
            guard items.indices.contains(idx) else { return }
            items[idx] = newValue
            save()
        }
    }

    public func submatrixStats(using workspace: AppWorkspaceState? = nil) -> SubmatrixStats {
        let valid = selectedCoords.filter { $0.r >= 0 && $0.r < activeItem.rows && $0.c >= 0 && $0.c < activeItem.cols }
        guard !valid.isEmpty else { return .empty }
        let sorted = valid.sorted { ($0.r, $0.c) < ($1.r, $1.c) }
        let item = activeItem

        let rangeText: String
        if let rect = selectionAnchorRect, selectionMode != .diag && selectionMode != .antidiag {
            let dr1 = workspace?.displayIndex(rect.r1, count: item.rows) ?? rect.r1
            let dc1 = workspace?.displayIndex(rect.c1, count: item.cols) ?? rect.c1
            let dr2 = workspace?.displayIndex(rect.r2, count: item.rows) ?? rect.r2
            let dc2 = workspace?.displayIndex(rect.c2, count: item.cols) ?? rect.c2
            let h = rect.r2 - rect.r1 + 1
            let w = rect.c2 - rect.c1 + 1
            rangeText = "[\(dr1),\(dc1)]x[\(dr2),\(dc2)]  (\(h)×\(w))"
        } else if let first = sorted.first, (selectionMode == .diag || selectionMode == .antidiag) {
            let dr = workspace?.displayIndex(first.r, count: item.rows) ?? first.r
            let dc = workspace?.displayIndex(first.c, count: item.cols) ?? first.c
            let prefix = selectionMode == .antidiag ? "Anti" : "Diag"
            let val = selectionMode == .antidiag ? (dr + dc) : (dr - dc)
            rangeText = "\(prefix)=\(val)  (\(sorted.count) cells)"
        } else {
            let minR = sorted.map(\.r).min() ?? 0
            let maxR = sorted.map(\.r).max() ?? 0
            let minC = sorted.map(\.c).min() ?? 0
            let maxC = sorted.map(\.c).max() ?? 0
            let dr1 = workspace?.displayIndex(minR, count: item.rows) ?? minR
            let dc1 = workspace?.displayIndex(minC, count: item.cols) ?? minC
            let dr2 = workspace?.displayIndex(maxR, count: item.rows) ?? maxR
            let dc2 = workspace?.displayIndex(maxC, count: item.cols) ?? maxC
            rangeText = "[\(dr1),\(dc1)]x[\(dr2),\(dc2)]  (\(maxR - minR + 1)×\(maxC - minC + 1))"
        }

        return MatrixAlgorithms.computeSubmatrixStats(item, selected: sorted, rangeText: rangeText)
    }

    public var submatrixStats: SubmatrixStats {
        submatrixStats(using: nil)
    }

    public func pushUndo() {
        undoStack.append(items)
        if undoStack.count > maxUndo { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    public func undo() {
        guard let prev = undoStack.popLast() else { return }
        redoStack.append(items)
        items = prev
        activeItemIndex = min(activeItemIndex, max(0, items.count - 1))
        clampSelection()
        save()
    }

    public func redo() {
        guard let nxt = redoStack.popLast() else { return }
        undoStack.append(items)
        items = nxt
        activeItemIndex = min(activeItemIndex, max(0, items.count - 1))
        clampSelection()
        save()
    }

    private func clampSelection() {
        let item = activeItem
        selectedCoords = selectedCoords.filter { $0.r >= 0 && $0.r < item.rows && $0.c >= 0 && $0.c < item.cols }
        if selectedCoords.isEmpty { selectionAnchorRect = nil }
    }

    public func clearSelection() {
        selectedCoords.removeAll()
        selectionAnchorRect = nil
    }

    public func addItem(kind: MatrixBoardKind, cloneActive: Bool = false, defaultRows: Int = 10, defaultCols: Int = 10) {
        pushUndo()
        let base = activeItem
        var maxRight = 0.0
        for item in items {
            maxRight = max(maxRight, item.offsetX + Double(item.cols) * 48.0)
        }
        let offsetX = maxRight + 88.0
        let offsetY = base.offsetY

        if cloneActive {
            var copy = base
            copy.id = UUID()
            copy.name = "\(base.name) Copy"
            copy.offsetX = offsetX
            copy.offsetY = offsetY
            items.append(copy)
        } else {
            let n = items.count + 1
            let r = kind == .chess ? 8 : max(1, min(100, defaultRows))
            let c = kind == .chess ? 8 : max(1, min(100, defaultCols))
            let entry = MatrixGridEntry(
                name: kind == .chess ? "Chess \(n)" : "Grid \(n)",
                kind: kind,
                rows: r,
                cols: c,
                offsetX: offsetX,
                offsetY: offsetY
            )
            items.append(entry)
        }
        activeItemIndex = items.count - 1
        clearSelection()
        save()
    }

    public func removeActiveItem() {
        guard items.count > 1 else { return }
        pushUndo()
        items.remove(at: activeItemIndex)
        activeItemIndex = min(activeItemIndex, items.count - 1)
        clearSelection()
        save()
    }

    public func resizeActive(rows: Int, cols: Int, isOneIdx: Bool = false, isRev: Bool = false) {
        pushUndo()
        var next = MatrixAlgorithms.resizePreserving(activeItem, newRows: rows, newCols: cols)
        next.inputText = MatrixAlgorithms.formatBatchInput(
            next,
            mode: inputMode,
            isOneIndexed: isOneIdx,
            isReversed: isRev,
            existingInput: next.inputText
        )
        activeItem = next
        clampSelection()
    }

    public func clearActiveGridValues() {
        pushUndo()
        var next = activeItem
        let defaultVal = next.kind == .chess ? "." : "0"
        next.cells = Array(
            repeating: Array(repeating: MatrixCell(val: defaultVal), count: next.cols),
            count: next.rows
        )
        next.startCells = []
        next.endCell = nil
        next.inputText = ""
        activeItem = next
    }

    public func parseInput(_ raw: String, isOneIdx: Bool, isRev: Bool, recordUndo: Bool = true) {
        if recordUndo { pushUndo() }
        activeItem = MatrixAlgorithms.parseBatchInput(
            raw,
            into: activeItem,
            mode: inputMode,
            isOneIndexed: isOneIdx,
            isReversed: isRev
        )
        clampSelection()
    }

    public func syncInputFromGrid(isOneIdx: Bool, isRev: Bool) {
        var next = activeItem
        next.inputText = MatrixAlgorithms.formatBatchInput(
            next,
            mode: inputMode,
            isOneIndexed: isOneIdx,
            isReversed: isRev,
            existingInput: next.inputText
        )
        activeItem = next
    }

    public func setCellValue(_ val: String, at coord: GridCoord, isOneIdx: Bool, isRev: Bool) {
        guard coord.r >= 0 && coord.r < activeItem.rows && coord.c >= 0 && coord.c < activeItem.cols else { return }
        let trimmed = val.trimmingCharacters(in: .whitespacesAndNewlines)
        let defaultVal = activeItem.kind == .chess ? "." : "0"
        let finalVal = trimmed.isEmpty ? defaultVal : trimmed
        let existing = activeItem.cells[coord.r][coord.c].val

        if finalVal != existing {
            pushUndo()
        }
        var item = activeItem
        item.cells[coord.r][coord.c].val = finalVal
        item.cells[coord.r][coord.c].isWall = (finalVal == "#")
        if finalVal == "S" && !item.startCells.contains(coord) { item.startCells.append(coord) }
        if finalVal == "E" || finalVal == "T" { item.endCell = coord }
        item.inputText = MatrixAlgorithms.formatBatchInput(
            item,
            mode: inputMode,
            isOneIndexed: isOneIdx,
            isReversed: isRev,
            existingInput: item.inputText
        )
        activeItem = item
    }

    public func buildSelection(
        from start: GridCoord,
        to end: GridCoord,
        modeOverride: MatrixSelectionMode? = nil,
        applyAutoPaint: Bool = false
    ) {
        let item = activeItem
        let mode = modeOverride ?? selectionMode
        var next = Set<GridCoord>()
        let rLo = max(0, min(start.r, end.r))
        let rHi = min(item.rows - 1, max(start.r, end.r))
        let cLo = max(0, min(start.c, end.c))
        let cHi = min(item.cols - 1, max(start.c, end.c))

        switch mode {
        case .cell:
            let rr = max(0, min(item.rows - 1, end.r))
            let cc = max(0, min(item.cols - 1, end.c))
            next.insert(GridCoord(rr, cc))
            selectionAnchorRect = (rr, cc, rr, cc)
        case .rect:
            if rLo <= rHi && cLo <= cHi {
                for r in rLo...rHi { for c in cLo...cHi { next.insert(GridCoord(r, c)) } }
                selectionAnchorRect = (rLo, cLo, rHi, cHi)
            }
        case .row:
            if rLo <= rHi && item.cols > 0 {
                for r in rLo...rHi { for c in 0..<item.cols { next.insert(GridCoord(r, c)) } }
                selectionAnchorRect = (rLo, 0, rHi, item.cols - 1)
            }
        case .col:
            if cLo <= cHi && item.rows > 0 {
                for r in 0..<item.rows { for c in cLo...cHi { next.insert(GridCoord(r, c)) } }
                selectionAnchorRect = (0, cLo, item.rows - 1, cHi)
            }
        case .diag:
            let cr = max(0, min(item.rows - 1, end.r))
            let cc = max(0, min(item.cols - 1, end.c))
            let diff = cr - cc
            for r in 0..<item.rows {
                let c = r - diff
                if c >= 0 && c < item.cols { next.insert(GridCoord(r, c)) }
            }
            selectionAnchorRect = nil
        case .antidiag:
            let cr = max(0, min(item.rows - 1, end.r))
            let cc = max(0, min(item.cols - 1, end.c))
            let sum = cr + cc
            for r in 0..<item.rows {
                let c = sum - r
                if c >= 0 && c < item.cols { next.insert(GridCoord(r, c)) }
            }
            selectionAnchorRect = nil
        }

        selectedCoords = next
        if applyAutoPaint && autoPaintOnSelect {
            applyColorToSelection(activeColorHex)
        }
    }

    public func toggleCellInSelection(_ coord: GridCoord) {
        let item = activeItem
        guard coord.r >= 0, coord.r < item.rows, coord.c >= 0, coord.c < item.cols else { return }
        if selectedCoords.contains(coord) {
            selectedCoords.remove(coord)
        } else {
            selectedCoords.insert(coord)
            if autoPaintOnSelect {
                applyColorToSelection(activeColorHex)
            }
        }
        selectionAnchorRect = nil
    }

    public var hasColoredCellsInActiveItem: Bool {
        activeItem.cells.contains { row in row.contains { $0.colorHex != nil } }
    }

    public var hasColoredCellsInSelection: Bool {
        let item = activeItem
        return selectedCoords.contains { coord in
            coord.r >= 0 && coord.r < item.rows && coord.c >= 0 && coord.c < item.cols && item.cells[coord.r][coord.c].colorHex != nil
        }
    }

    public func applyColorToSelection(_ hex: String?, recordUndo: Bool = true) {
        guard !selectedCoords.isEmpty else { return }
        var item = activeItem
        let hasChange = selectedCoords.contains { coord in
            coord.r >= 0 && coord.r < item.rows && coord.c >= 0 && coord.c < item.cols && item.cells[coord.r][coord.c].colorHex != hex
        }
        guard hasChange else { return }
        if recordUndo { pushUndo() }
        for coord in selectedCoords where coord.r >= 0 && coord.r < item.rows && coord.c >= 0 && coord.c < item.cols {
            item.cells[coord.r][coord.c].colorHex = hex
        }
        activeItem = item
    }

    public func revokeCellColor(at coord: GridCoord, itemIdx: Int? = nil) {
        let idx = itemIdx ?? activeItemIndex
        guard items.indices.contains(idx) else { return }
        let b = items[idx]
        guard coord.r >= 0, coord.r < b.rows, coord.c >= 0, coord.c < b.cols else { return }
        if idx == activeItemIndex && selectedCoords.contains(coord) {
            applyColorToSelection(nil)
            return
        }
        guard b.cells[coord.r][coord.c].colorHex != nil else { return }
        pushUndo()
        items[idx].cells[coord.r][coord.c].colorHex = nil
        save()
    }

    public func clearAllColors() {
        guard hasColoredCellsInActiveItem else { return }
        pushUndo()
        var item = activeItem
        for r in 0..<item.rows {
            for c in 0..<item.cols {
                item.cells[r][c].colorHex = nil
            }
        }
        activeItem = item
    }

    // MARK: - Canvas Notes

    public func addNote(canvasSize: CGSize) {
        let count = notes.count
        let w = min(310.0, max(220.0, Double(canvasSize.width) * 0.45))
        let h = min(230.0, max(170.0, Double(canvasSize.height) * 0.35))
        let maxX = max(16.0, Double(canvasSize.width) - w - 20.0)
        let maxY = max(20.0, Double(canvasSize.height) - h - 24.0)
        let note = MatrixCanvasNote(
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
        WorkspaceStore.shared.saveCodable(items, key: storageKey)
    }

    public func saveNotes() {
        WorkspaceStore.shared.saveCodable(notes, key: notesStorageKey)
    }
}

public struct MatrixVisualizerView: View {
    @Bindable public var store: MatrixStore
    @Bindable public var ink: InkController
    @Bindable public var workspace: AppWorkspaceState

    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var viewportTransform = CanvasViewportTransform(pan: CGSize(width: 80, height: 80), zoom: 1.0)
    @State private var stageSize: CGSize = CGSize(width: 800, height: 600)
    @State private var hasFittedInitial = false
    @State private var lastPanDrag: CGSize = .zero
    @State private var basePinchZoom: CGFloat?

    @State private var rowInput: Int = 10
    @State private var colInput: Int = 10
    @State private var qsR1: Int = 0
    @State private var qsC1: Int = 0
    @State private var qsR2: Int = 0
    @State private var qsC2: Int = 0
    @State private var didPushInputUndo = false

    @State private var editingCoord: GridCoord?
    @State private var editingItemIdx: Int?
    @State private var editingText: String = ""
    @FocusState private var isInlineEditorFocused: Bool

    @State private var dragStartCell: GridCoord?
    @State private var draggingBoardIdx: Int?
    @State private var didPushBoardDragUndo = false
    @State private var draggingHeaderAxis: (isRow: Bool, startIdx: Int, itemIdx: Int)?
    @State private var hoverCellInfo: (itemIdx: Int, coord: GridCoord)?
    @State private var hoverHeaderInfo: (itemIdx: Int, isRow: Bool, index: Int)?
    @State private var lastCellTap: (time: TimeInterval, itemIdx: Int, coord: GridCoord)?
    @State private var isInspectorSheetPresented = false

    private let inkScope = "matrix_canvas"
    private let cellSize: CGFloat = 48
    private let swatchColors = ["#38BDF8", "#10B981", "#F59E0B", "#F43F5E", "#A855F7", "#14B8A6"]

    public init(store: MatrixStore, ink: InkController, workspace: AppWorkspaceState) {
        self.store = store
        self.ink = ink
        self.workspace = workspace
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

                matrixCanvasStage
            }
            .onAppear { containerWidth = rootGeo.size.width }
            .onChange(of: rootGeo.size.width) { _, newW in containerWidth = newW }
        }
        .sheet(isPresented: $isInspectorSheetPresented) {
            NavigationStack {
                sidebarContent
                    .navigationTitle("Matrix & Grid")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { isInspectorSheetPresented = false }
                        }
                    }
            }
            .frame(minWidth: 300, idealWidth: 420, minHeight: 460)
        }
        .onAppear {
            rowInput = store.activeItem.rows
            colInput = store.activeItem.cols
            syncQuickSelectInputs()
        }
        .onChange(of: store.activeItemIndex) { _, _ in
            rowInput = store.activeItem.rows
            colInput = store.activeItem.cols
            didPushInputUndo = false
            syncQuickSelectInputs()
        }
        .onChange(of: store.selectedCoords) { _, _ in
            syncQuickSelectInputs()
        }
        .onChange(of: workspace.indexingMode) { _, _ in
            syncQuickSelectInputs()
            store.syncInputFromGrid(isOneIdx: workspace.indexingMode == .one, isRev: workspace.isReversedIndexing)
        }
        .onChange(of: workspace.isReversedIndexing) { _, _ in
            syncQuickSelectInputs()
            store.syncInputFromGrid(isOneIdx: workspace.indexingMode == .one, isRev: workspace.isReversedIndexing)
        }
    }

    // MARK: - Sidebar (Clean trace-matrix.github.io Parity)

    private var sidebarContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                boardsAndNoteSection
                Divider().overlay(palette.border)
                dimensionsSection
                Divider().overlay(palette.border)
                inputSection
                Divider().overlay(palette.border)
                selectionAndColorSection
                Divider().overlay(palette.border)
                prefixCalculatorSection
            }
            .padding(12)
        }
        .background(palette.sidebarBackground)
    }

    private var boardsAndNoteSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(store.items.enumerated()), id: \.element.id) { idx, item in
                        let isSel = store.activeItemIndex == idx
                        Button {
                            store.activeItemIndex = idx
                            rowInput = item.rows
                            colInput = item.cols
                            syncQuickSelectInputs()
                        } label: {
                            Text(item.name)
                                .font(CPHFont.mono(11, weight: isSel ? .bold : .medium))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(isSel ? palette.accent : palette.surfaceElevated)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(isSel ? palette.accent : palette.border, lineWidth: 1)
                                )
                                .foregroundStyle(isSel ? palette.accentInk : palette.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        store.addItem(kind: .grid, defaultRows: rowInput, defaultCols: colInput)
                        fitAllItems(animated: true)
                    } label: {
                        Text("+ Grid")
                            .font(CPHFont.mono(11, weight: .semibold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.accent.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [3, 2])))
                            .foregroundStyle(palette.accent)
                    }
                    .buttonStyle(.plain)

                    Button {
                        store.addItem(kind: .chess)
                        fitAllItems(animated: true)
                    } label: {
                        Text("+ Chess")
                            .font(CPHFont.mono(11, weight: .semibold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 1))
                            .foregroundStyle(palette.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 6) {
                sidebarActionButton("Clone", systemImage: "square.on.square") {
                    store.addItem(kind: store.activeItem.kind, cloneActive: true)
                    fitAllItems(animated: true)
                    workspace.showToast("Cloned \(store.activeItem.name)", kind: .success)
                }
                sidebarActionButton("Remove", systemImage: "trash", isDestructive: true, disabled: store.items.count <= 1) {
                    store.removeActiveItem()
                    fitAllItems(animated: true)
                }
            }

            Button {
                store.addNote(canvasSize: stageSize)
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

    private var dimensionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("GRID DIMENSIONS")
                    .font(CPHFont.mono(11, weight: .bold))
                    .foregroundStyle(palette.textMuted)
                Spacer()
                Text("\(store.activeItem.rows) × \(store.activeItem.cols)")
                    .font(CPHFont.mono(10.5, weight: .bold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(palette.border, lineWidth: 0.85))
                    .foregroundStyle(palette.accent)
            }

            HStack(alignment: .bottom, spacing: 6) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Rows (R)")
                        .font(.system(size: 10))
                        .foregroundStyle(palette.textMuted)
                    TextField("10", value: $rowInput, format: .number)
                        .textFieldStyle(.plain)
                        .font(CPHFont.mono(12, weight: .semibold))
                        .padding(.horizontal, 8)
                        .frame(height: 28)
                        .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 1))
                        .onSubmit { applyDimensions() }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Cols (C)")
                        .font(.system(size: 10))
                        .foregroundStyle(palette.textMuted)
                    TextField("10", value: $colInput, format: .number)
                        .textFieldStyle(.plain)
                        .font(CPHFont.mono(12, weight: .semibold))
                        .padding(.horizontal, 8)
                        .frame(height: 28)
                        .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 1))
                        .onSubmit { applyDimensions() }
                }

                Button("Apply") { applyDimensions() }
                    .buttonStyle(.plain)
                    .font(.system(size: 11.5, weight: .semibold))
                    .lineLimit(1)
                    .padding(.horizontal, 12)
                    .frame(height: 28)
                    .background(palette.accent, in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(palette.accentInk)
            }

            HStack(spacing: 6) {
                sidebarActionButton("Undo", systemImage: "arrow.uturn.backward", disabled: !store.canUndo) {
                    store.undo()
                    rowInput = store.activeItem.rows
                    colInput = store.activeItem.cols
                }
                sidebarActionButton("Redo", systemImage: "arrow.uturn.forward", disabled: !store.canRedo) {
                    store.redo()
                    rowInput = store.activeItem.rows
                    colInput = store.activeItem.cols
                }
                sidebarActionButton("Clear", systemImage: "eraser") {
                    store.clearActiveGridValues()
                    workspace.showToast("Cleared cell values", kind: .info)
                }
            }
        }
    }

    private func applyDimensions() {
        let r = max(1, min(100, rowInput))
        let c = max(1, min(100, colInput))
        rowInput = r
        colInput = c
        store.resizeActive(rows: r, cols: c, isOneIdx: workspace.indexingMode == .one, isRev: workspace.isReversedIndexing)
        fitAllItems(animated: true)
        workspace.showToast("Grid resized to \(r) × \(c)", kind: .info)
    }

    private var inputSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text("INPUT")
                    .font(CPHFont.mono(11, weight: .bold))
                    .foregroundStyle(palette.textMuted)
                Spacer()
                HStack(spacing: 2) {
                    miniPillButton("Auto", active: store.inputMode == .auto) {
                        store.inputMode = .auto
                        if !store.activeItem.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            store.parseInput(store.activeItem.inputText, isOneIdx: workspace.indexingMode == .one, isRev: workspace.isReversedIndexing, recordUndo: false)
                        }
                    }
                    miniPillButton("Matrix", active: store.inputMode == .matrix) {
                        store.inputMode = .matrix
                        if !store.activeItem.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            store.parseInput(store.activeItem.inputText, isOneIdx: workspace.indexingMode == .one, isRev: workspace.isReversedIndexing, recordUndo: false)
                        }
                    }
                }
                .padding(2)
                .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 0.8))

                Button("Copy") {
                    PlatformClipboard.copy(MatrixAlgorithms.serializeMatrixIO(store.activeItem))
                    workspace.showToast("Copied R C & Grid input", kind: .success)
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(palette.accent)

                Menu {
                    Button("Copy R C & Matrix") {
                        PlatformClipboard.copy(MatrixAlgorithms.serializeMatrixIO(store.activeItem))
                        workspace.showToast("Copied R C & Matrix input", kind: .success)
                    }
                    Button("Copy C++ Matrix") {
                        PlatformClipboard.copy(MatrixAlgorithms.exportCpp(store.activeItem))
                        workspace.showToast("Copied C++ matrix", kind: .success)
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
                .help("Export C++ / Snapshot")
            }

            ZStack(alignment: .topLeading) {
                if store.activeItem.inputText.isEmpty {
                    Text("x y val (or matrix / .#):\n0 0 5\n1 2 10\n2 3 25")
                        .font(CPHFont.mono(11.5))
                        .foregroundStyle(palette.textMuted.opacity(0.55))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 10)
                        .allowsHitTesting(false)
                }
                TextEditor(text: Binding(
                    get: { store.activeItem.inputText },
                    set: { newVal in
                        let shouldUndo = !didPushInputUndo
                        didPushInputUndo = true
                        store.parseInput(
                            newVal,
                            isOneIdx: workspace.indexingMode == .one,
                            isRev: workspace.isReversedIndexing,
                            recordUndo: shouldUndo
                        )
                    }
                ))
                .font(CPHFont.mono(12))
                .frame(height: 102)
                .padding(6)
                .scrollContentBackground(.hidden)
            }
            .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.border, lineWidth: 1))
        }
    }

    private var selectionAndColorSection: some View {
        let customColorBinding = Binding<Color>(
            get: { Color(hex: store.activeColorHex ?? "#38BDF8") },
            set: { newCol in
                let hex = newCol.hexString
                store.activeColorHex = hex
                if !store.selectedCoords.isEmpty {
                    store.applyColorToSelection(hex, recordUndo: false)
                }
            }
        )

        return VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("SELECTION & COLOR")
                    .font(CPHFont.mono(11, weight: .bold))
                    .foregroundStyle(palette.textMuted)
                Spacer()
                Button("Clear Colors") {
                    store.clearAllColors()
                    workspace.showToast("Revoked all cell colors to default", kind: .info)
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(store.hasColoredCellsInActiveItem ? palette.accent : palette.textMuted.opacity(0.6))
                .disabled(!store.hasColoredCellsInActiveItem)
            }

            // 6-Mode Segmented Selector (Rect | Cell | Row | Col | Diag | Anti)
            HStack(spacing: 2) {
                ForEach(MatrixSelectionMode.allCases) { m in
                    let isSel = store.selectionMode == m
                    Button {
                        store.selectionMode = m
                        syncQuickSelectInputs()
                    } label: {
                        Text(m.title)
                            .font(.system(size: 10.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 5).fill(isSel ? palette.accent : Color.clear))
                            .foregroundStyle(isSel ? palette.accentInk : palette.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(2)
            .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 7))
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(palette.border, lineWidth: 0.9))

            // Dynamic Quick-Select Inputs
            quickSelectRow

            // Swatches + Custom Color Picker + Default/Revoke Brush (×)
            HStack(spacing: 6) {
                ForEach(swatchColors, id: \.self) { hex in
                    let isSel = store.activeColorHex?.uppercased() == hex.uppercased()
                    Button {
                        if isSel, !store.selectedCoords.isEmpty {
                            let item = store.activeItem
                            let allHaveHex = store.selectedCoords.allSatisfy { coord in
                                coord.r < item.rows && coord.c < item.cols &&
                                item.cells[coord.r][coord.c].colorHex?.uppercased() == hex.uppercased()
                            }
                            if allHaveHex {
                                store.applyColorToSelection(nil)
                                return
                            }
                        }
                        store.activeColorHex = hex
                        if !store.selectedCoords.isEmpty {
                            store.applyColorToSelection(hex)
                        }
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

                CPHCompactColorPicker(selection: customColorBinding, helpText: "Pick custom cell color")

                Spacer(minLength: 2)

                let isDefaultBrush = (store.activeColorHex == nil)
                Button {
                    store.activeColorHex = nil
                    if !store.selectedCoords.isEmpty {
                        store.applyColorToSelection(nil)
                        workspace.showToast("Revoked selected cells to default color", kind: .info)
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .frame(width: 22, height: 22)
                        .background(
                            isDefaultBrush ? palette.accent.opacity(0.18) : palette.surfaceElevated,
                            in: RoundedRectangle(cornerRadius: 6)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(
                                    isDefaultBrush ? palette.accent : palette.border,
                                    style: isDefaultBrush ? StrokeStyle(lineWidth: 1.5) : StrokeStyle(lineWidth: 1, dash: [2.5, 2])
                                )
                        )
                        .foregroundStyle(isDefaultBrush ? palette.accent : palette.textMuted)
                }
                .buttonStyle(.plain)
                .help("Default / Revoke color brush (click to revoke selection to default color)")
            }

            HStack(spacing: 6) {
                Toggle("Auto-color on select", isOn: $store.autoPaintOnSelect)
                    .toggleStyle(CPHCheckboxToggleStyle(palette: palette))
                    .font(.system(size: 11))
                    .foregroundStyle(palette.textSecondary)
                Spacer(minLength: 2)
                Button("Revoke") {
                    if store.selectedCoords.isEmpty {
                        workspace.showToast("Select colored cells first", kind: .info)
                    } else if store.hasColoredCellsInSelection {
                        store.applyColorToSelection(nil)
                        workspace.showToast("Revoked selected cells to default color", kind: .info)
                    }
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 0.9))
                .foregroundStyle(store.hasColoredCellsInSelection ? palette.textPrimary : palette.textMuted.opacity(0.72))
                .disabled(!store.selectedCoords.isEmpty && !store.hasColoredCellsInSelection)
                .help("Revoke selected cells back to default color (Del)")

                Button("Apply") {
                    if store.selectedCoords.isEmpty {
                        workspace.showToast("Select cells first", kind: .info)
                    } else {
                        store.applyColorToSelection(store.activeColorHex)
                    }
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 0.9))
                .foregroundStyle(palette.textPrimary)
                .help(store.activeColorHex == nil ? "Revoke color of selected cells" : "Apply active color to selected cells")
            }
        }
    }

    private var quickSelectRow: some View {
        let mode = store.selectionMode
        let showR1 = (mode == .rect || mode == .cell || mode == .row || mode == .diag || mode == .antidiag)
        let showC1 = (mode == .rect || mode == .cell || mode == .col || mode == .diag || mode == .antidiag)
        let showR2 = (mode == .rect || mode == .row)
        let showC2 = (mode == .rect || mode == .col)
        let r1Label = (mode == .cell || mode == .diag || mode == .antidiag) ? "row" : "r1"
        let c1Label = (mode == .cell || mode == .diag || mode == .antidiag) ? "col" : "c1"

        return HStack(alignment: .bottom, spacing: 5) {
            if showR1 { qsField(label: r1Label, value: $qsR1) }
            if showC1 { qsField(label: c1Label, value: $qsC1) }
            if showR2 { qsField(label: "r2", value: $qsR2) }
            if showC2 { qsField(label: "c2", value: $qsC2) }

            Button("Go") { applyQuickSelect() }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(palette.accent, in: RoundedRectangle(cornerRadius: 6))
                .foregroundStyle(palette.accentInk)
        }
    }

    private func qsField(label: String, value: Binding<Int>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(CPHFont.mono(9.5, weight: .medium))
                .foregroundStyle(palette.textMuted)
                .lineLimit(1)
            TextField(label, value: value, format: .number)
                .textFieldStyle(.plain)
                .font(CPHFont.mono(11.5, weight: .semibold))
                .padding(.horizontal, 6)
                .frame(height: 26)
                .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 5))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(palette.border, lineWidth: 0.9))
                .onSubmit { applyQuickSelect() }
        }
    }

    private func applyQuickSelect() {
        let item = store.activeItem
        let r1 = max(0, min(item.rows - 1, workspace.fromDisplayIndex(qsR1, count: item.rows)))
        let c1 = max(0, min(item.cols - 1, workspace.fromDisplayIndex(qsC1, count: item.cols)))
        let r2 = max(0, min(item.rows - 1, workspace.fromDisplayIndex(qsR2, count: item.rows)))
        let c2 = max(0, min(item.cols - 1, workspace.fromDisplayIndex(qsC2, count: item.cols)))

        switch store.selectionMode {
        case .cell, .diag, .antidiag:
            store.buildSelection(from: GridCoord(r1, c1), to: GridCoord(r1, c1), applyAutoPaint: true)
        case .row:
            store.buildSelection(from: GridCoord(r1, 0), to: GridCoord(r2, max(0, item.cols - 1)), applyAutoPaint: true)
        case .col:
            store.buildSelection(from: GridCoord(0, c1), to: GridCoord(max(0, item.rows - 1), c2), applyAutoPaint: true)
        case .rect:
            store.buildSelection(from: GridCoord(r1, c1), to: GridCoord(r2, c2), applyAutoPaint: true)
        }
        syncQuickSelectInputs()
    }

    private func syncQuickSelectInputs() {
        let item = store.activeItem
        if let rect = store.selectionAnchorRect {
            qsR1 = workspace.displayIndex(rect.r1, count: item.rows)
            qsC1 = workspace.displayIndex(rect.c1, count: item.cols)
            qsR2 = workspace.displayIndex(rect.r2, count: item.rows)
            qsC2 = workspace.displayIndex(rect.c2, count: item.cols)
        } else if let first = store.selectedCoords.sorted(by: { ($0.r, $0.c) < ($1.r, $1.c) }).first {
            qsR1 = workspace.displayIndex(first.r, count: item.rows)
            qsC1 = workspace.displayIndex(first.c, count: item.cols)
            qsR2 = qsR1
            qsC2 = qsC1
        }
    }

    private var prefixCalculatorSection: some View {
        let st = store.submatrixStats(using: workspace)
        return VStack(alignment: .leading, spacing: 8) {
            Text("2D PREFIX CALCULATOR")
                .font(CPHFont.mono(11, weight: .bold))
                .foregroundStyle(palette.textMuted)

            VStack(alignment: .leading, spacing: 4) {
                statLine("Range:", st.rangeText)
                statLine("Area / Sum:", "\(st.area) / \(st.sumText)", highlight: st.area > 0)
                statLine("Min / Max:", "\(st.minText) / \(st.maxText)")
                statLine("Avg / XOR:", "\(st.avgText) / \(st.xorText)")
                statLine("GCD:", st.gcdText)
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
                Toggle("Show Prefix Table", isOn: $store.showPrefixTable)
                Toggle("Heatmap", isOn: $store.showHeatmap)
                Toggle("(r,c) Subscripts", isOn: $store.showSubscripts)
            }
            .toggleStyle(CPHCheckboxToggleStyle(palette: palette))
            .font(.system(size: 11))
            .foregroundStyle(palette.textSecondary)
        }
    }

    private func statLine(_ label: String, _ value: String, highlight: Bool = false) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(palette.textMuted)
            Spacer()
            Text(value)
                .font(CPHFont.mono(11, weight: .bold))
                .foregroundStyle(highlight ? palette.accent : palette.textPrimary)
                .lineLimit(1)
        }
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

    private func miniPillButton(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 4).fill(active ? palette.accent : Color.clear))
                .foregroundStyle(active ? palette.accentInk : palette.textMuted)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Canvas, View Controls, Status Pill, Inline Editor & Notes

    private var matrixCanvasStage: some View {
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

                matrixDrawingLayer
                    .contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let pt):
                            if let hit = hitTestCell(at: pt) {
                                hoverCellInfo = hit
                                hoverHeaderInfo = nil
                            } else {
                                hoverCellInfo = nil
                                hoverHeaderInfo = hitTestHeaderIndex(at: pt)
                            }
                        case .ended:
                            hoverCellInfo = nil
                            hoverHeaderInfo = nil
                        }
                    }
                    .gesture(matrixCanvasGesture)
                    .contextMenu {
                        if let hit = hoverCellInfo, store.items.indices.contains(hit.itemIdx) {
                            let isHitColored = store.items[hit.itemIdx].cells[hit.coord.r][hit.coord.c].colorHex != nil
                            if isHitColored || (hit.itemIdx == store.activeItemIndex && store.hasColoredCellsInSelection) {
                                Button("Revoke Color to Default") {
                                    store.revokeCellColor(at: hit.coord, itemIdx: hit.itemIdx)
                                }
                            }
                            if let hex = store.activeColorHex {
                                Button("Apply Active Color") {
                                    if hit.itemIdx != store.activeItemIndex || !store.selectedCoords.contains(hit.coord) {
                                        store.activeItemIndex = hit.itemIdx
                                        store.buildSelection(from: hit.coord, to: hit.coord, applyAutoPaint: false)
                                    }
                                    store.applyColorToSelection(hex)
                                }
                            }
                            Divider()
                        } else if store.hasColoredCellsInSelection {
                            Button("Revoke Selected Colors to Default") {
                                store.applyColorToSelection(nil)
                            }
                            Divider()
                        }
                        if store.hasColoredCellsInActiveItem {
                            Button("Clear All Colors") {
                                store.clearAllColors()
                            }
                        }
                        Button("Fit Grid (F)") { fitAllItems(animated: true) }
                    }
                    #if os(iOS)
                    .simultaneousGesture(
                        MagnifyGesture()
                            .onChanged { val in
                                if basePinchZoom == nil { basePinchZoom = viewportTransform.zoom }
                                viewportTransform.zoom = min(3.0, max(0.25, (basePinchZoom ?? 1.0) * val.magnification))
                            }
                            .onEnded { _ in basePinchZoom = nil }
                    )
                    #endif

                // Persistent Draggable / Resizable Canvas Notes
                ForEach($store.notes) { $note in
                    MatrixCanvasNoteCard(
                        note: $note,
                        canvasSize: geo.size,
                        palette: palette,
                        onSave: { store.saveNotes() },
                        onDelete: { store.deleteNote(id: note.id) }
                    )
                }

                // Inline Cell Editor Overlay (Double-Click Cell -> Edit directly on canvas!)
                if let eCoord = editingCoord, let eIdx = editingItemIdx, store.items.indices.contains(eIdx) {
                    inlineCellEditorOverlay(coord: eCoord, itemIdx: eIdx)
                }

                // Ink Layer (when Pen / Highlighter / Pencil / Eraser / Lasso / Laser active in global topbar)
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

                // Top-Center Whiteboard Toolbar (only when drawing tool active) + Top-Right View Controls
                VStack {
                    VStack(spacing: 8) {
                        let splitToolbar = stageSize.width < 680 && ink.activeTool != .none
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
                                            Text("Matrix")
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

                            if !splitToolbar && ink.activeTool != .none {
                                WhiteboardToolbarView(ink: ink, scope: inkScope, theme: workspace.themeMode)
                                Spacer(minLength: 4)
                            }

                            floatingViewCluster
                        }

                        if splitToolbar {
                            WhiteboardToolbarView(ink: ink, scope: inkScope, theme: workspace.themeMode)
                        }
                    }
                    .padding(.top, workspace.isFullDisplayMode ? 50 : 12)
                    .padding(.horizontal, 12)

                    Spacer()

                    // Bottom-Left Floating Status Pill
                    HStack {
                        floatingStatusPill
                        Spacer()
                    }
                    .padding(.bottom, 12)
                    .padding(.horizontal, 12)
                }
            }
            .onAppear {
                stageSize = geo.size
                if !hasFittedInitial {
                    hasFittedInitial = true
                    fitAllItems(in: geo.size, animated: false)
                }
            }
            .onChange(of: geo.size) { _, newSize in
                stageSize = newSize
            }
        }
        .onKeyPress(.escape) {
            if editingCoord != nil {
                editingCoord = nil
                editingItemIdx = nil
                return .handled
            }
            cancelAllActivities()
            return .handled
        }
        .onKeyPress(.delete) {
            guard editingCoord == nil, store.hasColoredCellsInSelection else { return .ignored }
            store.applyColorToSelection(nil)
            return .handled
        }
        .onKeyPress(.tab) {
            if let coord = editingCoord, let idx = editingItemIdx, store.items.indices.contains(idx) {
                let shiftHeld: Bool = {
                    #if os(macOS)
                    return NSEvent.modifierFlags.contains(.shift)
                    #else
                    return false
                    #endif
                }()
                commitInlineEditAndStep(from: coord, itemIdx: idx, reverse: shiftHeld)
                return .handled
            }
            return .ignored
        }
        .onKeyPress(characters: CharacterSet(charactersIn: "fF0+-=")) { press in
            guard editingCoord == nil else { return .ignored }
            switch press.characters.lowercased() {
            case "f":
                fitAllItems(animated: true)
                return .handled
            case "0":
                withAnimation(.snappy(duration: 0.2)) {
                    viewportTransform.zoom = 1.0
                    viewportTransform.pan = CGSize(width: 64, height: 64)
                }
                return .handled
            case "+", "=":
                zoomAtCenter(factor: 1.2)
                return .handled
            case "-":
                zoomAtCenter(factor: 0.82)
                return .handled
            default:
                return .ignored
            }
        }
    }

    private var floatingViewCluster: some View {
        HStack(spacing: 2) {
            clusterButton("+", help: "Zoom in (+)") { zoomAtCenter(factor: 1.2) }
            clusterButton("−", help: "Zoom out (−)") { zoomAtCenter(factor: 0.82) }
            clusterButton("Fit", help: "Fit Grid to Screen (F)") { fitAllItems(animated: true) }
            clusterButton("1:1", help: "Reset View (0)") {
                withAnimation(.snappy(duration: 0.2)) {
                    viewportTransform.zoom = 1.0
                    viewportTransform.pan = CGSize(width: 64, height: 64)
                }
            }
            Rectangle()
                .fill(palette.border)
                .frame(width: 1, height: 14)
                .padding(.horizontal, 2)
            Button {
                cancelAllActivities()
            } label: {
                Text("Esc")
                    .font(CPHFont.mono(10.5, weight: .bold))
                    .foregroundStyle(Color(hex: "#FB7185"))
                    .padding(.horizontal, 8)
                    .frame(height: 26)
            }
            .buttonStyle(.plain)
            .help("Cancel selection, editor & tools (Esc)")
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 3)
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
        let zoomPct = Int((viewportTransform.zoom * 100).rounded())
        let cellText: String
        let valText: String

        if let hit = hoverCellInfo, store.items.indices.contains(hit.itemIdx) {
            let item = store.items[hit.itemIdx]
            let r = hit.coord.r, c = hit.coord.c
            let rLabel = displayRowLabel(r, item: item)
            let cLabel = displayColLabel(c, item: item)
            let prefix = store.items.count > 1 ? "\(item.name) · " : ""
            cellText = "\(prefix)(\(rLabel), \(cLabel)) [1D: \(r * item.cols + c)]"
            let cell = item.cells[r][c]
            valText = "Val: \(cell.isWall ? "# (Wall)" : cell.val)"
        } else {
            let prefix = store.items.count > 1 ? "\(store.activeItem.name) | " : ""
            cellText = "\(prefix)Cell: -"
            valText = "Val: -"
        }

        let row = HStack(spacing: 10) {
            Text(cellText)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            Divider().frame(height: 11)
            Text(valText)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            Divider().frame(height: 11)
            Text("Zoom: \(zoomPct)%")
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
            .frame(maxWidth: max(200, stageSize.width - 24))
            .background(palette.surface.opacity(0.94), in: Capsule())
            .overlay(Capsule().stroke(palette.border, lineWidth: 1))
        }
    }

    private func inlineCellEditorOverlay(coord: GridCoord, itemIdx: Int) -> some View {
        let item = store.items[itemIdx]
        let sz = cellSize * viewportTransform.zoom
        let origin = viewportTransform.worldToScreen(CGPoint(x: item.offsetX, y: item.offsetY))
        let x = origin.x + (CGFloat(coord.c) + 0.5) * sz
        let y = origin.y + (CGFloat(coord.r) + 0.5) * sz
        let fontSize = max(10, sz * 0.36)

        return TextField("", text: $editingText)
            .textFieldStyle(.plain)
            .multilineTextAlignment(.center)
            .font(CPHFont.mono(fontSize, weight: .bold))
            .foregroundStyle(palette.textPrimary)
            .frame(width: max(32, sz), height: max(28, sz))
            .background(palette.surfaceElevated, in: Rectangle())
            .overlay(Rectangle().stroke(palette.accent, lineWidth: 2))
            .position(x: x, y: y)
            .focused($isInlineEditorFocused)
            .onAppear { isInlineEditorFocused = true }
            .onSubmit {
                store.setCellValue(
                    editingText,
                    at: coord,
                    isOneIdx: workspace.indexingMode == .one,
                    isRev: workspace.isReversedIndexing
                )
                editingCoord = nil
                editingItemIdx = nil
            }
            .onChange(of: isInlineEditorFocused) { _, focused in
                if !focused, let c = editingCoord, let i = editingItemIdx, store.items.indices.contains(i) {
                    store.activeItemIndex = i
                    store.setCellValue(
                        editingText,
                        at: c,
                        isOneIdx: workspace.indexingMode == .one,
                        isRev: workspace.isReversedIndexing
                    )
                    editingCoord = nil
                    editingItemIdx = nil
                }
            }
    }

    private func commitInlineEditAndStep(from coord: GridCoord, itemIdx: Int, reverse: Bool) {
        let item = store.items[itemIdx]
        store.activeItemIndex = itemIdx
        store.setCellValue(
            editingText,
            at: coord,
            isOneIdx: workspace.indexingMode == .one,
            isRev: workspace.isReversedIndexing
        )
        let total = max(1, item.rows * item.cols)
        let curLin = coord.r * item.cols + coord.c
        let nextLin = (curLin + (reverse ? -1 : 1) + total) % total
        let nr = nextLin / item.cols
        let nc = nextLin % item.cols
        let nxt = GridCoord(nr, nc)
        editingCoord = nxt
        editingItemIdx = itemIdx
        editingText = store.items[itemIdx].cells[nr][nc].val
        store.buildSelection(from: nxt, to: nxt)
        isInlineEditorFocused = true
    }

    private var matrixCanvasGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { val in
                guard ink.activeTool == .none else { return }
                let shiftHeld: Bool = {
                    #if os(macOS)
                    return NSEvent.modifierFlags.contains(.shift)
                    #else
                    return false
                    #endif
                }()

                if dragStartCell == nil && draggingBoardIdx == nil && draggingHeaderAxis == nil && lastPanDrag == .zero {
                    if shiftHeld {
                        lastPanDrag = val.translation
                    } else if let bIdx = hitTestHeaderPill(at: val.startLocation) {
                        store.activeItemIndex = bIdx
                        draggingBoardIdx = bIdx
                        lastPanDrag = val.translation
                        if editingCoord != nil {
                            commitInlineIfActive()
                        }
                    } else if let hdr = hitTestHeaderIndex(at: val.startLocation) {
                        store.activeItemIndex = hdr.itemIdx
                        draggingHeaderAxis = (isRow: hdr.isRow, startIdx: hdr.index, itemIdx: hdr.itemIdx)
                        if hdr.isRow {
                            let maxC = max(0, store.activeItem.cols - 1)
                            store.buildSelection(from: GridCoord(hdr.index, 0), to: GridCoord(hdr.index, maxC), modeOverride: .row)
                        } else {
                            let maxR = max(0, store.activeItem.rows - 1)
                            store.buildSelection(from: GridCoord(0, hdr.index), to: GridCoord(maxR, hdr.index), modeOverride: .col)
                        }
                    } else if let hit = hitTestCell(at: val.startLocation) {
                        if let eCoord = editingCoord, eCoord != hit.coord || editingItemIdx != hit.itemIdx {
                            commitInlineIfActive()
                        }
                        let multiModifier: Bool = {
                            #if os(macOS)
                            let f = NSEvent.modifierFlags
                            return f.contains(.command) || f.contains(.control)
                            #else
                            return false
                            #endif
                        }()
                        store.activeItemIndex = hit.itemIdx
                        if multiModifier {
                            store.toggleCellInSelection(hit.coord)
                            dragStartCell = nil
                        } else {
                            dragStartCell = hit.coord
                            store.buildSelection(from: hit.coord, to: hit.coord)
                        }
                    } else {
                        if editingCoord != nil { commitInlineIfActive() }
                        lastPanDrag = val.translation
                    }
                } else if let bIdx = draggingBoardIdx {
                    if !didPushBoardDragUndo {
                        store.pushUndo()
                        didPushBoardDragUndo = true
                    }
                    let dx = Double((val.translation.width - lastPanDrag.width) / max(0.2, viewportTransform.zoom))
                    let dy = Double((val.translation.height - lastPanDrag.height) / max(0.2, viewportTransform.zoom))
                    lastPanDrag = val.translation
                    if store.items.indices.contains(bIdx) {
                        store.items[bIdx].offsetX += dx
                        store.items[bIdx].offsetY += dy
                    }
                } else if let hdrDrag = draggingHeaderAxis, store.items.indices.contains(hdrDrag.itemIdx) {
                    let item = store.items[hdrDrag.itemIdx]
                    let origin = viewportTransform.worldToScreen(CGPoint(x: item.offsetX, y: item.offsetY))
                    let sz = cellSize * viewportTransform.zoom
                    if hdrDrag.isRow {
                        let curR = max(0, min(item.rows - 1, Int(floor((val.location.y - origin.y) / sz))))
                        store.buildSelection(
                            from: GridCoord(hdrDrag.startIdx, 0),
                            to: GridCoord(curR, max(0, item.cols - 1)),
                            modeOverride: .row
                        )
                    } else {
                        let curC = max(0, min(item.cols - 1, Int(floor((val.location.x - origin.x) / sz))))
                        store.buildSelection(
                            from: GridCoord(0, hdrDrag.startIdx),
                            to: GridCoord(max(0, item.rows - 1), curC),
                            modeOverride: .col
                        )
                    }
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
                let moved = hypot(val.translation.width, val.translation.height)
                if moved < 6, let hit = hitTestCell(at: val.location) {
                    let now = Date().timeIntervalSinceReferenceDate
                    if let prev = lastCellTap,
                       prev.itemIdx == hit.itemIdx,
                       prev.coord == hit.coord,
                       (now - prev.time) < 0.36 {
                        // Double-Click Cell -> Open Inline Editor directly inside cell!
                        lastCellTap = nil
                        store.activeItemIndex = hit.itemIdx
                        editingItemIdx = hit.itemIdx
                        editingCoord = hit.coord
                        editingText = store.items[hit.itemIdx].cells[hit.coord.r][hit.coord.c].val
                        isInlineEditorFocused = true
                    } else {
                        lastCellTap = (now, hit.itemIdx, hit.coord)
                    }
                }
                if (dragStartCell != nil || draggingHeaderAxis != nil) && store.autoPaintOnSelect && !store.selectedCoords.isEmpty {
                    store.applyColorToSelection(store.activeColorHex)
                }
                if didPushBoardDragUndo {
                    store.save()
                }
                lastPanDrag = .zero
                dragStartCell = nil
                draggingBoardIdx = nil
                didPushBoardDragUndo = false
                draggingHeaderAxis = nil
            }
    }

    private func commitInlineIfActive() {
        if let c = editingCoord, let i = editingItemIdx, store.items.indices.contains(i) {
            store.activeItemIndex = i
            store.setCellValue(
                editingText,
                at: c,
                isOneIdx: workspace.indexingMode == .one,
                isRev: workspace.isReversedIndexing
            )
        }
        editingCoord = nil
        editingItemIdx = nil
    }

    private var matrixDrawingLayer: some View {
        let prefixOverlay = store.showPrefixTable ? MatrixAlgorithms.computePrefixOverlay(store.activeItem) : nil
        let isOneIdx = workspace.indexingMode == .one

        return Canvas { context, _ in
            let sz = cellSize * viewportTransform.zoom
            let headerGap = max(6, sz * 0.16)
            let headerFontSize = max(9, min(20, sz * 0.27))

            for (itemIdx, item) in store.items.enumerated() {
                let isActive = itemIdx == store.activeItemIndex
                let isChess = item.kind == .chess
                let origin = viewportTransform.worldToScreen(CGPoint(x: item.offsetX, y: item.offsetY))

                // 0. Dynamic Draggable Header Pill
                let pillRect = headerPillRect(for: item)
                context.fill(Path(roundedRect: pillRect, cornerRadius: 6), with: .color(isActive ? palette.accent : palette.surfaceElevated))
                context.stroke(
                    Path(roundedRect: pillRect, cornerRadius: 6),
                    with: .color(isActive ? palette.accent : palette.border),
                    lineWidth: 1
                )
                context.draw(
                    Text("\(item.name) (\(item.rows)×\(item.cols))")
                        .font(CPHFont.mono(10.5, weight: .bold))
                        .foregroundStyle(isActive ? palette.accentInk : palette.textSecondary),
                    at: CGPoint(x: pillRect.midX, y: pillRect.midY)
                )

                // Heatmap min/max range
                var minNum = Double.infinity, maxNum = -Double.infinity
                if isActive && store.showHeatmap {
                    for row in item.cells {
                        for cell in row where !cell.isWall && cell.val != "#" {
                            let v = MatrixAlgorithms.numericValue(cell.val)
                            minNum = min(minNum, v); maxNum = max(maxNum, v)
                        }
                    }
                }

                // Row & Column Headers (with Chess a-h / 8-1 & Hover Blue Highlight)
                for c in 0..<item.cols {
                    let isHov = (hoverCellInfo?.itemIdx == itemIdx && hoverCellInfo?.coord.c == c)
                        || (hoverHeaderInfo?.itemIdx == itemIdx && hoverHeaderInfo?.isRow == false && hoverHeaderInfo?.index == c)
                    context.draw(
                        Text(displayColLabel(c, item: item))
                            .font(CPHFont.mono(headerFontSize, weight: .semibold))
                            .foregroundStyle(isHov ? palette.accent : (isActive ? palette.textSecondary : palette.textMuted)),
                        at: CGPoint(x: origin.x + (CGFloat(c) + 0.5) * sz, y: origin.y - headerGap)
                    )
                }
                for r in 0..<item.rows {
                    let isHov = (hoverCellInfo?.itemIdx == itemIdx && hoverCellInfo?.coord.r == r)
                        || (hoverHeaderInfo?.itemIdx == itemIdx && hoverHeaderInfo?.isRow == true && hoverHeaderInfo?.index == r)
                    context.draw(
                        Text(displayRowLabel(r, item: item))
                            .font(CPHFont.mono(headerFontSize, weight: .semibold))
                            .foregroundStyle(isHov ? palette.accent : (isActive ? palette.textSecondary : palette.textMuted)),
                        at: CGPoint(x: origin.x - headerGap * 1.45, y: origin.y + (CGFloat(r) + 0.5) * sz)
                    )
                }

                // 1. Cells
                for r in 0..<item.rows {
                    for c in 0..<item.cols {
                        let cell = item.cells[r][c]
                        let isWall = cell.isWall || cell.val == "#"
                        let rect = CGRect(x: origin.x + CGFloat(c) * sz, y: origin.y + CGFloat(r) * sz, width: sz, height: sz)
                        let coord = GridCoord(r, c)
                        let isStart = item.startCells.contains(coord)
                        let isEnd = item.endCell == coord

                        var fill: Color = isWall
                            ? Color(hex: "#0A0A0A")
                            : (isChess ? (((r + c) % 2 == 0) ? palette.chessLight : palette.chessDark) : palette.surface)

                        if !isWall && isActive && store.showHeatmap && maxNum > minNum {
                            let t = (MatrixAlgorithms.numericValue(cell.val) - minNum) / (maxNum - minNum)
                            fill = Color(hex: "#155DFC").opacity(0.18 + t * 0.70)
                        }

                        context.fill(Path(rect), with: .color(fill))

                        if isWall && sz >= 18 {
                            var hatch = Path()
                            hatch.move(to: CGPoint(x: rect.minX + 3, y: rect.maxY - 3))
                            hatch.addLine(to: CGPoint(x: rect.maxX - 3, y: rect.minY + 3))
                            context.stroke(hatch, with: .color(Color.white.opacity(0.14)), lineWidth: 1)
                        }

                        if let hex = cell.colorHex {
                            let cColor = Color(hex: hex)
                            context.fill(Path(rect), with: .color(cColor.opacity(0.38)))
                            context.stroke(Path(rect.insetBy(dx: 0.5, dy: 0.5)), with: .color(cColor.opacity(0.85)), lineWidth: 1.2)
                        } else {
                            context.stroke(
                                Path(rect),
                                with: .color(isChess ? Color.black.opacity(0.10) : palette.border),
                                lineWidth: 0.9
                            )
                        }

                        if isStart {
                            context.fill(Path(rect), with: .color(Color(hex: "#10B981").opacity(0.24)))
                            context.stroke(Path(rect.insetBy(dx: 1, dy: 1)), with: .color(Color(hex: "#10B981")), lineWidth: 1.5)
                        } else if isEnd {
                            context.fill(Path(rect), with: .color(Color(hex: "#F43F5E").opacity(0.24)))
                            context.stroke(Path(rect.insetBy(dx: 1, dy: 1)), with: .color(Color(hex: "#F43F5E")), lineWidth: 1.5)
                        }

                        let displayVal: String = {
                            if isActive, let p = prefixOverlay, r < p.values.count, c < p.values[r].count, let v = p.values[r][c] {
                                return v
                            }
                            if isWall { return "#" }
                            if isChess {
                                switch cell.val.uppercased() {
                                case "N": return "♞"
                                case "Q": return "♛"
                                case "R": return "♜"
                                case "B": return "♝"
                                case "K": return "♚"
                                case "P": return "♟"
                                case "0", ".": return ""
                                default: return cell.val
                                }
                            }
                            return cell.val
                        }()

                        if !displayVal.isEmpty && !(editingItemIdx == itemIdx && editingCoord == coord) {
                            let isGlyph = isChess && ["♞", "♛", "♜", "♝", "♚", "♟"].contains(displayVal)
                            let lenFactor: CGFloat = displayVal.count > 3 ? max(0.55, 3.4 / CGFloat(displayVal.count)) : 1.0
                            let fSize = isGlyph ? max(13, sz * 0.58) : max(8, sz * 0.36 * lenFactor)
                            let txtColor: Color = isWall ? Color(hex: "#94A3B8") : palette.textPrimary
                            context.draw(
                                Text(displayVal)
                                    .font(CPHFont.mono(fSize, weight: .semibold))
                                    .foregroundStyle(txtColor),
                                at: CGPoint(x: rect.midX, y: rect.midY)
                            )
                        }

                        if (isStart || isEnd) && sz >= 24 {
                            context.draw(
                                Text(isStart ? "S" : "T")
                                    .font(CPHFont.mono(max(7.5, sz * 0.19), weight: .bold))
                                    .foregroundStyle(isStart ? Color(hex: "#34D399") : Color(hex: "#FB7185")),
                                at: CGPoint(x: rect.minX + max(6, sz * 0.14), y: rect.minY + max(6, sz * 0.14))
                            )
                        }

                        if isActive && store.showSubscripts && sz >= 34 {
                            let dr = isOneIdx ? (workspace.isReversedIndexing ? (item.rows - r) : (r + 1)) : (workspace.isReversedIndexing ? (item.rows - 1 - r) : r)
                            let dc = isOneIdx ? (workspace.isReversedIndexing ? (item.cols - c) : (c + 1)) : (workspace.isReversedIndexing ? (item.cols - 1 - c) : c)
                            context.draw(
                                Text("\(dr),\(dc)")
                                    .font(CPHFont.mono(max(6, sz * 0.155)))
                                    .foregroundStyle(isChess ? Color(hex: "#18181B").opacity(0.65) : palette.textMuted.opacity(0.8)),
                                at: CGPoint(x: rect.maxX - max(9, sz * 0.22), y: rect.maxY - max(6, sz * 0.14))
                            )
                        }
                    }
                }

                // 2. Crisp Selection Highlight (Unified Rect vs Individual Diagonal Cells)
                if isActive {
                    if let rect = store.selectionAnchorRect, store.selectionMode != .diag && store.selectionMode != .antidiag {
                        let selRect = CGRect(
                            x: origin.x + CGFloat(rect.c1) * sz,
                            y: origin.y + CGFloat(rect.r1) * sz,
                            width: CGFloat(rect.c2 - rect.c1 + 1) * sz,
                            height: CGFloat(rect.r2 - rect.r1 + 1) * sz
                        )
                        context.fill(Path(selRect), with: .color(Color(hex: "#155DFC").opacity(0.18)))
                        context.stroke(Path(selRect), with: .color(palette.accent), lineWidth: max(2, sz * 0.045))
                    } else if !store.selectedCoords.isEmpty {
                        for coord in store.selectedCoords {
                            let cRect = CGRect(
                                x: origin.x + CGFloat(coord.c) * sz,
                                y: origin.y + CGFloat(coord.r) * sz,
                                width: sz,
                                height: sz
                            )
                            context.fill(Path(cRect), with: .color(Color(hex: "#155DFC").opacity(0.20)))
                            context.stroke(Path(cRect), with: .color(palette.accent), lineWidth: max(2, sz * 0.045))
                        }
                    }
                }

                // 3. Hovered Cell Border
                if let hov = hoverCellInfo, hov.itemIdx == itemIdx {
                    let hRect = CGRect(
                        x: origin.x + CGFloat(hov.coord.c) * sz,
                        y: origin.y + CGFloat(hov.coord.r) * sz,
                        width: sz,
                        height: sz
                    )
                    context.stroke(Path(hRect), with: .color(palette.accent), lineWidth: 2)
                }

                // 4. Outer Grid Border
                let outerRect = CGRect(x: origin.x, y: origin.y, width: CGFloat(item.cols) * sz, height: CGFloat(item.rows) * sz)
                context.stroke(
                    Path(outerRect),
                    with: .color(isActive && store.items.count > 1 ? palette.accent : palette.border),
                    lineWidth: isActive && store.items.count > 1 ? 2.4 : 1.6
                )
            }
        }
    }

    // MARK: - Helpers, Hit-Testing, Zoom & Snapshot

    private func displayRowLabel(_ r: Int, item: MatrixGridEntry) -> String {
        if item.kind == .chess && item.rows <= 26 && item.cols <= 26 && workspace.indexingMode == .zero {
            return String(workspace.isReversedIndexing ? (r + 1) : (item.rows - r))
        }
        return String(workspace.displayIndex(r, count: item.rows))
    }

    private func displayColLabel(_ c: Int, item: MatrixGridEntry) -> String {
        if item.kind == .chess && item.rows <= 26 && item.cols <= 26 && workspace.indexingMode == .zero {
            let idx = workspace.isReversedIndexing ? (item.cols - 1 - c) : c
            let scalar = UnicodeScalar(97 + idx)!
            return String(scalar)
        }
        return String(workspace.displayIndex(c, count: item.cols))
    }

    private func headerPillRect(for item: MatrixGridEntry) -> CGRect {
        let sz = cellSize * viewportTransform.zoom
        let origin = viewportTransform.worldToScreen(CGPoint(x: item.offsetX, y: item.offsetY))
        let label = "\(item.name) (\(item.rows)×\(item.cols))"
        let pillW = max(112, CGFloat(label.count) * 7.2 + 22)
        let headerGap = max(24, sz * 0.44 + 10)
        return CGRect(x: origin.x, y: origin.y - headerGap - 24, width: pillW, height: 24)
    }

    private func hitTestHeaderPill(at screenPt: CGPoint) -> Int? {
        for (idx, item) in store.items.enumerated().reversed() {
            if headerPillRect(for: item).insetBy(dx: -4, dy: -4).contains(screenPt) {
                return idx
            }
        }
        return nil
    }

    private func hitTestHeaderIndex(at screenPt: CGPoint) -> (itemIdx: Int, isRow: Bool, index: Int)? {
        let sz = cellSize * viewportTransform.zoom
        for (idx, item) in store.items.enumerated().reversed() {
            let origin = viewportTransform.worldToScreen(CGPoint(x: item.offsetX, y: item.offsetY))
            let gridW = CGFloat(item.cols) * sz
            let gridH = CGFloat(item.rows) * sz
            let headerSpan = max(24, sz * 0.55)

            if screenPt.x >= origin.x && screenPt.x <= origin.x + gridW
                && screenPt.y >= origin.y - headerSpan && screenPt.y < origin.y {
                let c = max(0, min(item.cols - 1, Int(floor((screenPt.x - origin.x) / sz))))
                return (idx, false, c)
            }
            if screenPt.y >= origin.y && screenPt.y <= origin.y + gridH
                && screenPt.x >= origin.x - headerSpan * 1.4 && screenPt.x < origin.x {
                let r = max(0, min(item.rows - 1, Int(floor((screenPt.y - origin.y) / sz))))
                return (idx, true, r)
            }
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

    private func applyAnchoredZoom(delta: CGFloat, anchor: CGPoint) {
        let oldZoom = viewportTransform.zoom
        let factor = 1.0 + delta
        let newZoom = min(3.0, max(0.25, oldZoom * factor))
        let worldPt = viewportTransform.screenToWorld(anchor)
        viewportTransform.zoom = newZoom
        viewportTransform.pan = CGSize(
            width: anchor.x - worldPt.x * newZoom,
            height: anchor.y - worldPt.y * newZoom
        )
    }

    private func zoomAtCenter(factor: CGFloat) {
        let center = CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5)
        let oldZoom = viewportTransform.zoom
        let newZoom = min(3.0, max(0.25, oldZoom * factor))
        let worldPt = viewportTransform.screenToWorld(center)
        withAnimation(.snappy(duration: 0.16)) {
            viewportTransform.zoom = newZoom
            viewportTransform.pan = CGSize(
                width: center.x - worldPt.x * newZoom,
                height: center.y - worldPt.y * newZoom
            )
        }
    }

    private func fitAllItems(in explicitSize: CGSize? = nil, animated: Bool) {
        let sz = explicitSize ?? stageSize
        guard sz.width > 80, sz.height > 80, !store.items.isEmpty else { return }
        var minX = Double.infinity, minY = Double.infinity
        var maxX = -Double.infinity, maxY = -Double.infinity
        for item in store.items {
            minX = min(minX, item.offsetX - 36)
            minY = min(minY, item.offsetY - 56)
            maxX = max(maxX, item.offsetX + Double(item.cols) * Double(cellSize) + 24)
            maxY = max(maxY, item.offsetY + Double(item.rows) * Double(cellSize) + 32)
        }
        let spanW = max(120, maxX - minX)
        let spanH = max(120, maxY - minY)
        let padW = max(120, Double(sz.width) - 96)
        let padH = max(120, Double(sz.height) - 96)
        let targetZoom = min(1.35, max(0.25, CGFloat(min(padW / spanW, padH / spanH))))
        let midX = (minX + maxX) * 0.5
        let midY = (minY + maxY) * 0.5

        let apply = {
            viewportTransform.zoom = targetZoom
            viewportTransform.pan = CGSize(
                width: sz.width * 0.5 - CGFloat(midX) * targetZoom,
                height: sz.height * 0.5 - CGFloat(midY) * targetZoom
            )
        }
        if animated {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) { apply() }
        } else {
            apply()
        }
    }

    private func cancelAllActivities() {
        editingCoord = nil
        editingItemIdx = nil
        store.clearSelection()
        if ink.activeTool != .none {
            ink.activeTool = .none
        }
        workspace.showToast("Cancelled active selection & tools", kind: .info)
    }

    @MainActor
    private func exportSnapshotToNotebook() {
        let saved = viewportTransform
        fitAllItems(in: CGSize(width: 640, height: 420), animated: false)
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

// MARK: - Draggable / Resizable / Collapsible Canvas Note Card

private struct MatrixCanvasNoteCard: View {
    @Binding var note: MatrixCanvasNote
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
            // Draggable Header Bar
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

                // Font Size Stepper Pill (− 16 +)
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

                    // Corner Resize Grip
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
