import Observation
import SwiftUI

@Observable
public final class ChessStore {
    public var boards: [ChessBoardEntry] = []
    public var activeBoardIndex: Int = 0
    public var activeTool: ChessToolMode = .place(.knight)
    public var overlayMode: ChessOverlayMode = .none
    public var inputMode: ChessInputMode = .auto
    public var selectedSquare: GridCoord?

    public var bfsResult: ChessBFSResult?
    public var tourMoves: [GridCoord] = []
    public var nqueensSolutions: [[Int]] = []
    public var nqueensIndex: Int = 0
    public var isPlayingNQueens: Bool = false
    public var statusSummary: String?

    private var undoStack: [[ChessBoardEntry]] = []
    private var redoStack: [[ChessBoardEntry]] = []
    private let storageKey = "chess_boards_v1"

    public init() {
        if let saved = WorkspaceStore.shared.loadCodable([ChessBoardEntry].self, key: storageKey), !saved.isEmpty {
            boards = saved
        } else {
            var starter = ChessBoardEntry(name: "Board 1", rows: 8, cols: 8)
            starter.squares[4][3].piece = .knight
            starter.squares[2][4].piece = .wall
            starter.squares[3][2].piece = .wall
            starter.inputText = ChessSolvers.serializeBoard(starter)
            boards = [starter]
        }
    }

    public var canUndo: Bool { !undoStack.isEmpty }
    public var canRedo: Bool { !redoStack.isEmpty }

    public var activeBoard: ChessBoardEntry {
        get { boards[min(max(0, activeBoardIndex), max(0, boards.count - 1))] }
        set {
            let idx = min(max(0, activeBoardIndex), max(0, boards.count - 1))
            guard boards.indices.contains(idx) else { return }
            boards[idx] = newValue
            save()
        }
    }

    public var isBoardEmpty: Bool {
        activeBoard.squares.allSatisfy { row in row.allSatisfy { $0.piece == nil } }
    }

    public var attackStats: ChessAttackStats {
        ChessSolvers.computeAttackMap(activeBoard)
    }

    /// Reference square for Manhattan / Chebyshev overlays: active selection if in bounds, otherwise first movable piece.
    public var referenceCoordForDistance: GridCoord? {
        let b = activeBoard
        if let sel = selectedSquare, sel.r >= 0, sel.r < b.rows, sel.c >= 0, sel.c < b.cols {
            return sel
        }
        for r in 0..<b.rows {
            for c in 0..<b.cols {
                if let p = b.squares[r][c].piece, p.isMovablePiece {
                    return GridCoord(r, c)
                }
            }
        }
        return nil
    }

    public func pushUndo() {
        undoStack.append(boards)
        if undoStack.count > 35 { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    public func undo() {
        guard let prev = undoStack.popLast() else { return }
        redoStack.append(boards)
        boards = prev
        activeBoardIndex = min(activeBoardIndex, max(0, boards.count - 1))
        clearSolvers()
        save()
    }

    public func redo() {
        guard let nxt = redoStack.popLast() else { return }
        undoStack.append(boards)
        boards = nxt
        activeBoardIndex = min(activeBoardIndex, max(0, boards.count - 1))
        clearSolvers()
        save()
    }

    public func clearSolvers() {
        bfsResult = nil
        tourMoves = []
        nqueensSolutions = []
        nqueensIndex = 0
        isPlayingNQueens = false
        statusSummary = nil
    }

    public func clearBoard() {
        guard !isBoardEmpty else { return }
        clearSolvers()
        pushUndo()
        var b = activeBoard
        b.squares = Array(repeating: Array(repeating: ChessSquare(), count: b.cols), count: b.rows)
        b.inputText = ChessSolvers.serializeBoard(b)
        activeBoard = b
        selectedSquare = nil
    }

    public func addRandomWalls(probability: Double = 0.2) {
        clearSolvers()
        pushUndo()
        var b = activeBoard
        for r in 0..<b.rows {
            for c in 0..<b.cols where b.squares[r][c].piece == nil && Double.random(in: 0...1) < probability {
                b.squares[r][c].piece = .wall
            }
        }
        b.inputText = ChessSolvers.serializeBoard(b)
        activeBoard = b
    }

    public func addBoard(clone: Bool = false) {
        pushUndo()
        let cur = activeBoard
        let spacingX = Double(cur.cols * 48 + 72)
        if clone {
            var copy = cur
            copy.id = UUID()
            copy.name = "\(cur.name) Copy"
            copy.offsetX += spacingX
            boards.append(copy)
        } else {
            let n = boards.count + 1
            boards.append(ChessBoardEntry(name: "Board \(n)", rows: 8, cols: 8, offsetX: cur.offsetX + spacingX, offsetY: cur.offsetY))
        }
        activeBoardIndex = boards.count - 1
        selectedSquare = nil
        clearSolvers()
        save()
    }

    public func removeActiveBoard() {
        guard boards.count > 1 else { return }
        pushUndo()
        boards.remove(at: activeBoardIndex)
        activeBoardIndex = min(activeBoardIndex, boards.count - 1)
        selectedSquare = nil
        clearSolvers()
        save()
    }

    public func runPieceBFS() {
        clearSolvers()
        let b = activeBoard
        var starts: [GridCoord] = []
        var pieceType: ChessPieceKind = .knight

        if let sel = selectedSquare,
           sel.r >= 0, sel.r < b.rows, sel.c >= 0, sel.c < b.cols,
           let p = b.squares[sel.r][sel.c].piece, p.isMovablePiece {
            starts = [sel]
            pieceType = p
        } else {
            outer: for r in 0..<b.rows {
                for c in 0..<b.cols {
                    if let p = b.squares[r][c].piece, p.isMovablePiece {
                        starts = [GridCoord(r, c)]
                        pieceType = p
                        break outer
                    }
                }
            }
        }

        if starts.isEmpty {
            let fallback: GridCoord = {
                if let sel = selectedSquare, sel.r >= 0, sel.r < b.rows, sel.c >= 0, sel.c < b.cols {
                    return sel
                }
                return GridCoord(0, 0)
            }()
            starts = [fallback]
            if case .place(let p) = activeTool, p.isMovablePiece { pieceType = p }
        }

        let res = ChessSolvers.computePieceBFS(board: b, starts: starts, pieceType: pieceType)
        bfsResult = res
        statusSummary = "\(pieceType.title) BFS: \(res.reachableCount)/\(res.traversableCount) reachable — click target square for path"
    }

    public func runNQueens() {
        clearSolvers()
        if activeBoard.rows != activeBoard.cols || activeBoard.rows > 12 {
            pushUndo()
            activeBoard = ChessSolvers.resizePreserving(activeBoard, rows: 8, cols: 8)
        }
        let sols = ChessSolvers.solveNQueens(activeBoard)
        nqueensSolutions = sols
        nqueensIndex = 0
        if !sols.isEmpty {
            pushUndo()
            applyNQueensSolution(0)
            statusSummary = "N-Queens: \(sols.count) solutions found"
        } else {
            statusSummary = "No valid N-Queens solutions avoiding # walls"
        }
    }

    public func applyNQueensSolution(_ idx: Int) {
        guard !nqueensSolutions.isEmpty else { return }
        nqueensIndex = (idx + nqueensSolutions.count) % nqueensSolutions.count
        let sol = nqueensSolutions[nqueensIndex]
        var b = activeBoard
        for r in 0..<b.rows {
            for c in 0..<b.cols where b.squares[r][c].piece != .wall {
                b.squares[r][c].piece = nil
            }
            if r < sol.count && sol[r] >= 0 && sol[r] < b.cols {
                b.squares[r][sol[r]].piece = .queen
            }
        }
        b.inputText = ChessSolvers.serializeBoard(b)
        activeBoard = b
    }

    public func runMaxRooks() {
        clearSolvers()
        pushUndo()
        var b = activeBoard
        for r in 0..<b.rows {
            for c in 0..<b.cols where b.squares[r][c].piece != .wall {
                b.squares[r][c].piece = nil
            }
        }
        let coords = ChessSolvers.solveMaxRooks(b)
        for coord in coords { b.squares[coord.r][coord.c].piece = .rook }
        b.inputText = ChessSolvers.serializeBoard(b)
        activeBoard = b
        statusSummary = "Max Non-Attacking Rooks placed: \(coords.count)"
    }

    public func runKnightsTour() {
        clearSolvers()
        let res = ChessSolvers.solveKnightsTour(activeBoard, start: referenceCoordForDistance)
        tourMoves = res.moves
        let kind = res.moves.count == res.traversable ? (res.isClosed ? "Closed Tour" : "Open Tour") : "Partial"
        statusSummary = "Knight's Tour (\(kind)): \(res.moves.count)/\(res.traversable) squares"
    }

    public func save() {
        WorkspaceStore.shared.saveCodable(boards, key: storageKey)
    }
}

public struct ChessVisualizerView: View {
    @Bindable public var store: ChessStore
    @Bindable public var ink: InkController
    @Bindable public var workspace: AppWorkspaceState

    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var viewportTransform = CanvasViewportTransform(pan: CGSize(width: 90, height: 80), zoom: 1.0)
    @State private var lastPanDrag: CGSize = .zero
    @State private var basePinchZoom: CGFloat?
    @State private var stageSize: CGSize = CGSize(width: 900, height: 700)
    @State private var hasFittedInitial = false
    @State private var rowsInput: Int = 8
    @State private var colsInput: Int = 8
    @State private var didPushInputUndo = false
    @State private var draggingBoardIdx: Int?
    @State private var hoverSquareInfo: (boardIdx: Int, coord: GridCoord)?
    @State private var hoverBoardHeaderIdx: Int?
    @State private var isInspectorSheetPresented = false

    private let inkScope = "chess_canvas"
    private let squareSize: CGFloat = 48

    public init(store: ChessStore, ink: InkController, workspace: AppWorkspaceState) {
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

                chessStage
            }
            .onAppear { containerWidth = rootGeo.size.width }
            .onChange(of: rootGeo.size.width) { _, newW in containerWidth = newW }
        }
        .sheet(isPresented: $isInspectorSheetPresented) {
            NavigationStack {
                sidebarContent
                    .navigationTitle("Chess & Boards")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { isInspectorSheetPresented = false }
                        }
                    }
            }
            .frame(minWidth: 300, idealWidth: 420, minHeight: 460)
        }
        .task(id: store.isPlayingNQueens) {
            while store.isPlayingNQueens && !Task.isCancelled {
                try? await Task.sleep(for: .seconds(0.7))
                if !store.nqueensSolutions.isEmpty {
                    store.applyNQueensSolution(store.nqueensIndex + 1)
                } else {
                    store.isPlayingNQueens = false
                }
            }
        }
        .onAppear {
            rowsInput = store.activeBoard.rows
            colsInput = store.activeBoard.cols
        }
    }

    // MARK: - Sidebar

    private var sidebarContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                boardsSection
                Divider().overlay(palette.border)
                dimensionsSection
                Divider().overlay(palette.border)
                inputSection
                Divider().overlay(palette.border)
                piecesAndToolsSection
                Divider().overlay(palette.border)
                overlaysAndSolversSection
                Divider().overlay(palette.border)
                inspectorSection
            }
            .padding(12)
        }
        .background(palette.sidebarBackground)
    }

    private var boardsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("BOARDS")
                    .font(CPHFont.mono(11, weight: .bold))
                    .foregroundStyle(palette.textMuted)
                Spacer()
                Text("\(store.boards.count) \(store.boards.count == 1 ? "board" : "boards")")
                    .font(CPHFont.mono(10.5, weight: .bold))
                    .foregroundStyle(palette.textMuted)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(Array(store.boards.enumerated()), id: \.element.id) { idx, b in
                        let isSel = store.activeBoardIndex == idx
                        Button {
                            store.activeBoardIndex = idx
                            rowsInput = b.rows
                            colsInput = b.cols
                            didPushInputUndo = false
                            store.selectedSquare = nil
                            store.clearSolvers()
                        } label: {
                            Text(b.name)
                                .font(.system(size: 11, weight: .semibold))
                                .lineLimit(1)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(isSel ? palette.accent.opacity(0.2) : palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(isSel ? palette.accent : palette.border, lineWidth: 1))
                                .foregroundStyle(isSel ? palette.accent : palette.textPrimary)
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        didPushInputUndo = false
                        store.addBoard()
                        rowsInput = store.activeBoard.rows
                        colsInput = store.activeBoard.cols
                        fitAllBoards(animated: true)
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "plus")
                                .font(.system(size: 9.5, weight: .bold))
                            Text("Board")
                                .font(.system(size: 10.5, weight: .semibold))
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(palette.accent, in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(palette.accentInk)
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 6) {
                sidebarActionButton("Clone", systemImage: "square.on.square") {
                    didPushInputUndo = false
                    store.addBoard(clone: true)
                    rowsInput = store.activeBoard.rows
                    colsInput = store.activeBoard.cols
                    fitAllBoards(animated: true)
                    workspace.showToast("Cloned \(store.activeBoard.name)", kind: .success)
                }
                sidebarActionButton("Remove", systemImage: "trash", isDestructive: true, disabled: store.boards.count <= 1) {
                    didPushInputUndo = false
                    store.removeActiveBoard()
                    rowsInput = store.activeBoard.rows
                    colsInput = store.activeBoard.cols
                    fitAllBoards(animated: true)
                }
            }

            HStack(spacing: 6) {
                sidebarActionButton("Undo", systemImage: "arrow.uturn.backward", disabled: !store.canUndo) {
                    didPushInputUndo = false
                    store.undo()
                    rowsInput = store.activeBoard.rows
                    colsInput = store.activeBoard.cols
                }
                sidebarActionButton("Redo", systemImage: "arrow.uturn.forward", disabled: !store.canRedo) {
                    didPushInputUndo = false
                    store.redo()
                    rowsInput = store.activeBoard.rows
                    colsInput = store.activeBoard.cols
                }
            }
        }
    }

    private var dimensionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("DIMENSIONS")
                    .font(CPHFont.mono(11, weight: .bold))
                    .foregroundStyle(palette.textMuted)
                Spacer()
                Text("\(store.activeBoard.rows) × \(store.activeBoard.cols)")
                    .font(CPHFont.mono(10.5, weight: .bold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(palette.border, lineWidth: 0.85))
                    .foregroundStyle(palette.accent)
            }

            HStack(alignment: .bottom, spacing: 6) {
                dimField(label: "Rows (N)", value: $rowsInput)
                dimField(label: "Cols (M)", value: $colsInput)
                Button("Apply") { applyBoardDimensions(rows: rowsInput, cols: colsInput) }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                    .padding(.horizontal, 12)
                    .frame(height: 28)
                    .background(palette.accent, in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(palette.accentInk)
            }

            HStack(spacing: 5) {
                ForEach([4, 5, 8, 10], id: \.self) { dim in
                    let isCur = store.activeBoard.rows == dim && store.activeBoard.cols == dim
                    Button {
                        applyBoardDimensions(rows: dim, cols: dim)
                    } label: {
                        Text("\(dim)×\(dim)")
                            .font(CPHFont.mono(10.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .frame(height: 24)
                            .background(isCur ? palette.accent.opacity(0.18) : palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 5))
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(isCur ? palette.accent : palette.border, lineWidth: 0.9))
                            .foregroundStyle(isCur ? palette.accent : palette.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func dimField(label: String, value: Binding<Int>) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(CPHFont.mono(9.5, weight: .medium))
                .foregroundStyle(palette.textMuted)
                .lineLimit(1)
            TextField("8", value: value, format: .number)
                .textFieldStyle(.plain)
                .font(CPHFont.mono(12, weight: .semibold))
                .padding(.horizontal, 8)
                .frame(height: 28)
                .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 0.9))
                .onSubmit { applyBoardDimensions(rows: rowsInput, cols: colsInput) }
        }
    }

    private func applyBoardDimensions(rows: Int, cols: Int) {
        let r = max(1, min(30, rows))
        let c = max(1, min(30, cols))
        rowsInput = r
        colsInput = c
        didPushInputUndo = false
        store.pushUndo()
        store.activeBoard = ChessSolvers.resizePreserving(store.activeBoard, rows: r, cols: c)
        store.selectedSquare = nil
        store.clearSolvers()
        fitAllBoards(animated: true)
        workspace.showToast("Board resized to \(r) × \(c)", kind: .info)
    }

    private var inputSection: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Text("INPUT")
                    .font(CPHFont.mono(11, weight: .bold))
                    .foregroundStyle(palette.textMuted)
                Spacer()
                HStack(spacing: 2) {
                    miniPillButton("Auto", active: store.inputMode == .auto) {
                        store.inputMode = .auto
                    }
                    miniPillButton("Board", active: store.inputMode == .board) {
                        store.inputMode = .board
                    }
                }
                .padding(2)
                .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 0.8))

                Button("Copy") {
                    PlatformClipboard.copy(ChessSolvers.serializeBoard(store.activeBoard))
                    workspace.showToast("Copied Board I/O", kind: .success)
                }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(palette.accent)

                Menu {
                    Button("Copy Board Grid") {
                        PlatformClipboard.copy(ChessSolvers.serializeBoard(store.activeBoard))
                        workspace.showToast("Copied Board I/O", kind: .success)
                    }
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
                if store.activeBoard.inputText.isEmpty {
                    Text(". . N .  |  a8 R  |  FEN\n8/8/8/8/8/8/8/8")
                        .font(CPHFont.mono(11.5))
                        .foregroundStyle(palette.textMuted.opacity(0.55))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 10)
                        .allowsHitTesting(false)
                }
                TextEditor(text: Binding(
                    get: { store.activeBoard.inputText },
                    set: { raw in
                        if !didPushInputUndo {
                            store.pushUndo()
                            didPushInputUndo = true
                        }
                        let parsed = ChessSolvers.parseInput(
                            raw,
                            into: store.activeBoard,
                            mode: store.inputMode,
                            isOneIndexed: workspace.indexingMode == .one,
                            isReversed: workspace.isReversedIndexing
                        )
                        store.activeBoard = parsed
                        rowsInput = parsed.rows
                        colsInput = parsed.cols
                        store.clearSolvers()
                    }
                ))
                .font(CPHFont.mono(12))
                .frame(height: 92)
                .padding(6)
                .scrollContentBackground(.hidden)
            }
            .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.border, lineWidth: 1))
        }
    }

    private var piecesAndToolsSection: some View {
        let toolCols = Array(repeating: GridItem(.flexible(), spacing: 5), count: 3)

        return VStack(alignment: .leading, spacing: 8) {
            Text("PIECES & TOOLS")
                .font(CPHFont.mono(11, weight: .bold))
                .foregroundStyle(palette.textMuted)

            LazyVGrid(columns: toolCols, spacing: 5) {
                ForEach(ChessPieceKind.allCases) { piece in
                    let isSel = store.activeTool == .place(piece)
                    toolGridButton(title: "\(piece.glyph) \(piece.title)", isSelected: isSel) {
                        store.activeTool = .place(piece)
                    }
                }
                toolGridButton(title: "◎ Select", isSelected: store.activeTool == .select) {
                    store.activeTool = .select
                }
                toolGridButton(
                    title: "⌫ Erase",
                    isSelected: store.activeTool == .erase,
                    activeTint: Color(hex: "#F43F5E"),
                    activeInk: .white
                ) {
                    store.activeTool = .erase
                }
            }

            HStack(spacing: 5) {
                compactTransformButton("+Walls") {
                    didPushInputUndo = false
                    store.addRandomWalls()
                }
                compactTransformButton("Rot 90°") {
                    didPushInputUndo = false
                    store.pushUndo()
                    var b = ChessSolvers.rotate90CW(store.activeBoard)
                    b.inputText = ChessSolvers.serializeBoard(b)
                    store.activeBoard = b
                    rowsInput = b.rows
                    colsInput = b.cols
                    store.selectedSquare = nil
                    store.clearSolvers()
                }
                compactTransformButton("Flip H") {
                    didPushInputUndo = false
                    store.pushUndo()
                    var b = ChessSolvers.flipH(store.activeBoard)
                    b.inputText = ChessSolvers.serializeBoard(b)
                    store.activeBoard = b
                    store.selectedSquare = nil
                    store.clearSolvers()
                }
                compactTransformButton("Clear", isDestructive: true, disabled: store.isBoardEmpty) {
                    didPushInputUndo = false
                    store.clearBoard()
                    workspace.showToast("Cleared board", kind: .info)
                }
            }
        }
    }

    private func toolGridButton(
        title: String,
        isSelected: Bool,
        activeTint: Color? = nil,
        activeInk: Color? = nil,
        action: @escaping () -> Void
    ) -> some View {
        let fill = isSelected ? (activeTint ?? palette.accent) : palette.surfaceElevated
        let stroke = isSelected ? (activeTint ?? palette.accent) : palette.border
        let inkColor = isSelected ? (activeInk ?? palette.accentInk) : palette.textPrimary

        return Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity)
                .frame(height: 27)
                .background(fill, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(stroke, lineWidth: 0.9))
                .foregroundStyle(inkColor)
        }
        .buttonStyle(.plain)
    }

    private func compactTransformButton(
        _ title: String,
        isDestructive: Bool = false,
        disabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity)
                .frame(height: 26)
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

    private var overlaysAndSolversSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("OVERLAY MODE")
                .font(CPHFont.mono(11, weight: .bold))
                .foregroundStyle(palette.textMuted)

            VStack(spacing: 5) {
                HStack(spacing: 5) {
                    overlayModeButton("None", mode: .none)
                    overlayModeButton("Attack Map", mode: .attack)
                    overlayModeButton("Bipartite", mode: .bipartite)
                }
                HStack(spacing: 5) {
                    overlayModeButton("Manhattan", mode: .manhattan)
                    overlayModeButton("Chebyshev", mode: .chebyshev)
                }
            }

            Text("SOLVERS")
                .font(CPHFont.mono(11, weight: .bold))
                .foregroundStyle(palette.textMuted)
                .padding(.top, 2)

            VStack(spacing: 5) {
                HStack(spacing: 5) {
                    solverButton("Piece BFS", active: store.bfsResult != nil) {
                        store.runPieceBFS()
                    }
                    solverButton("N-Queens", active: !store.nqueensSolutions.isEmpty) {
                        didPushInputUndo = false
                        store.runNQueens()
                        rowsInput = store.activeBoard.rows
                        colsInput = store.activeBoard.cols
                    }
                    solverButton("Max Rooks") {
                        didPushInputUndo = false
                        store.runMaxRooks()
                    }
                }
                HStack(spacing: 5) {
                    solverButton("Knight Tour", active: !store.tourMoves.isEmpty) {
                        store.runKnightsTour()
                    }
                    solverButton(
                        "Clear Solvers",
                        isReset: true,
                        disabled: store.bfsResult == nil && store.tourMoves.isEmpty && store.nqueensSolutions.isEmpty && store.overlayMode == .none
                    ) {
                        store.clearSolvers()
                        store.overlayMode = .none
                    }
                }
            }

            if !store.nqueensSolutions.isEmpty {
                HStack(spacing: 6) {
                    Text("Sol \(store.nqueensIndex + 1)/\(store.nqueensSolutions.count)")
                        .font(CPHFont.mono(11, weight: .bold))
                        .foregroundStyle(palette.accent)
                    Spacer()
                    nqueensNavButton("Prev") {
                        store.isPlayingNQueens = false
                        store.applyNQueensSolution(store.nqueensIndex - 1)
                    }
                    nqueensNavButton(store.isPlayingNQueens ? "Pause" : "Auto", isPrimary: true) {
                        store.isPlayingNQueens.toggle()
                    }
                    nqueensNavButton("Next") {
                        store.isPlayingNQueens = false
                        store.applyNQueensSolution(store.nqueensIndex + 1)
                    }
                }
                .padding(8)
                .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(palette.border, lineWidth: 0.9))
            }
        }
    }

    private func overlayModeButton(_ label: String, mode: ChessOverlayMode) -> some View {
        let isSel = store.overlayMode == mode
        return Button {
            store.overlayMode = mode
        } label: {
            Text(label)
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity)
                .frame(height: 26)
                .background(isSel ? palette.accent : palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(isSel ? palette.accent : palette.border, lineWidth: 0.9))
                .foregroundStyle(isSel ? palette.accentInk : palette.textSecondary)
        }
        .buttonStyle(.plain)
    }

    private func solverButton(
        _ title: String,
        active: Bool = false,
        isReset: Bool = false,
        disabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity)
                .frame(height: 27)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(active ? palette.accent.opacity(0.2) : palette.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(active ? palette.accent : palette.border, lineWidth: 0.9)
                )
                .foregroundStyle(
                    disabled
                        ? palette.textMuted.opacity(0.72)
                        : (active ? palette.accent : (isReset ? palette.textSecondary : palette.textPrimary))
                )
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    private func nqueensNavButton(_ title: String, isPrimary: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
                .padding(.horizontal, 8)
                .frame(height: 23)
                .background(isPrimary ? palette.accent : palette.surface, in: RoundedRectangle(cornerRadius: 5))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(isPrimary ? palette.accent : palette.border, lineWidth: 0.85))
                .foregroundStyle(isPrimary ? palette.accentInk : palette.textPrimary)
        }
        .buttonStyle(.plain)
    }

    private var inspectorSection: some View {
        let atk = store.attackStats
        let b = store.activeBoard
        let selText: String = {
            guard let sel = store.selectedSquare,
                  sel.r >= 0, sel.r < b.rows, sel.c >= 0, sel.c < b.cols else {
                return "None"
            }
            let alg = ChessSolvers.algebraicNotation(r: sel.r, c: sel.c, rows: b.rows)
            if let p = b.squares[sel.r][sel.c].piece {
                return "\(alg) · \(p.glyph) \(p.title)"
            }
            return "\(alg) · Empty"
        }()

        let distSummary: (manhattan: String, chebyshev: String) = {
            var piecePts: [GeoPoint] = []
            for r in 0..<b.rows {
                for c in 0..<b.cols {
                    if let p = b.squares[r][c].piece, p.isMovablePiece {
                        piecePts.append(GeoPoint(x: Double(c), y: Double(r), label: ""))
                    }
                }
            }
            if piecePts.count >= 2, let s = GeometryAlgorithms.computeDistanceStats(piecePts) {
                return (
                    "\(Int(s.maxManhattan.rounded())) / \(Int(s.minManhattan.rounded())) / \(Int(s.sumManhattan.rounded()))",
                    "\(Int(s.maxChebyshev.rounded())) / \(Int(s.minChebyshev.rounded())) / \(Int(s.sumChebyshev.rounded()))"
                )
            }
            if let ref = store.referenceCoordForDistance {
                var minM = Int.max, maxM = 0, sumM = 0
                var minC = Int.max, maxC = 0, sumC = 0
                var count = 0
                for r in 0..<b.rows {
                    for c in 0..<b.cols where b.squares[r][c].piece != .wall && !(r == ref.r && c == ref.c) {
                        let dr = abs(r - ref.r)
                        let dc = abs(c - ref.c)
                        let m = dr + dc
                        let ch = max(dr, dc)
                        minM = min(minM, m); maxM = max(maxM, m); sumM += m
                        minC = min(minC, ch); maxC = max(maxC, ch); sumC += ch
                        count += 1
                    }
                }
                if count > 0 {
                    return ("\(maxM) / \(minM) / \(sumM)", "\(maxC) / \(minC) / \(sumC)")
                }
            }
            return ("- / - / -", "- / - / -")
        }()

        return VStack(alignment: .leading, spacing: 8) {
            Text("INSPECTOR")
                .font(CPHFont.mono(11, weight: .bold))
                .foregroundStyle(palette.textMuted)

            VStack(alignment: .leading, spacing: 4) {
                inspectorLine("Selected:", selText, highlight: store.selectedSquare != nil)
                inspectorLine("Pieces / Walls:", "\(atk.pieceCount) / \(atk.wallCount)")
                inspectorLine("Attacked / Safe:", "\(atk.attackedCount) / \(atk.safeCount)")
                inspectorLine("Manhattan (Max/Min/Sum):", distSummary.manhattan)
                inspectorLine("Chebyshev (Max/Min/Sum):", distSummary.chebyshev)
            }
            .padding(9)
            .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.border, lineWidth: 0.9))
        }
    }

    private func inspectorLine(_ label: String, _ value: String, highlight: Bool = false) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(palette.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 6)
            Text(value)
                .font(CPHFont.mono(11, weight: .bold))
                .foregroundStyle(highlight ? palette.accent : palette.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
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
            .frame(height: 27)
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
                .background(active ? palette.accent : Color.clear, in: RoundedRectangle(cornerRadius: 4.5))
                .foregroundStyle(active ? palette.accentInk : palette.textMuted)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Canvas Stage & Interactions

    private var chessStage: some View {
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

                chessDrawingLayer
                    .contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let pt):
                            if hitTestHeaderPill(at: pt) != nil {
                                hoverBoardHeaderIdx = hitTestHeaderPill(at: pt)
                                hoverSquareInfo = nil
                            } else {
                                hoverBoardHeaderIdx = nil
                                hoverSquareInfo = hitTestSquare(at: pt)
                            }
                        case .ended:
                            hoverSquareInfo = nil
                            hoverBoardHeaderIdx = nil
                        }
                    }
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { val in
                                if draggingBoardIdx == nil && lastPanDrag == .zero {
                                    if let bIdx = hitTestHeaderPill(at: val.startLocation) {
                                        draggingBoardIdx = bIdx
                                        store.activeBoardIndex = bIdx
                                        rowsInput = store.activeBoard.rows
                                        colsInput = store.activeBoard.cols
                                    }
                                    lastPanDrag = val.translation
                                } else if let bIdx = draggingBoardIdx {
                                    let dx = Double((val.translation.width - lastPanDrag.width) / max(0.2, viewportTransform.zoom))
                                    let dy = Double((val.translation.height - lastPanDrag.height) / max(0.2, viewportTransform.zoom))
                                    lastPanDrag = val.translation
                                    store.boards[bIdx].offsetX += dx
                                    store.boards[bIdx].offsetY += dy
                                } else {
                                    let dx = val.translation.width - lastPanDrag.width
                                    let dy = val.translation.height - lastPanDrag.height
                                    lastPanDrag = val.translation
                                    viewportTransform.pan.width += dx
                                    viewportTransform.pan.height += dy
                                }
                            }
                            .onEnded { val in
                                if hypot(val.translation.width, val.translation.height) < 6,
                                   let hit = hitTestSquare(at: val.location) {
                                    store.activeBoardIndex = hit.boardIdx
                                    rowsInput = store.activeBoard.rows
                                    colsInput = store.activeBoard.cols
                                    handleSquareTap(hit.coord)
                                }
                                lastPanDrag = .zero
                                draggingBoardIdx = nil
                                store.save()
                            }
                    )
                    #if os(iOS)
                    .simultaneousGesture(
                        MagnifyGesture()
                            .onChanged { val in
                                if basePinchZoom == nil { basePinchZoom = viewportTransform.zoom }
                                viewportTransform.zoom = min(3.0, max(0.3, (basePinchZoom ?? 1.0) * val.magnification))
                            }
                            .onEnded { _ in basePinchZoom = nil }
                    )
                    #endif
                    .contextMenu {
                        Button("Fit Boards (F)") { fitAllBoards(animated: true) }
                        Button("Reset 1:1 (0)") {
                            withAnimation(.snappy(duration: 0.2)) {
                                viewportTransform.zoom = 1.0
                                viewportTransform.pan = CGSize(width: 80, height: 80)
                            }
                        }
                        Divider()
                        Button("Run Piece BFS") { store.runPieceBFS() }
                        Button("Clear Solvers") { store.clearSolvers(); store.overlayMode = .none }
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

                // Unified Floating HUD (mirrors Matrix & Points & Geometry)
                VStack {
                    let splitToolbar = stageSize.width < 680 && ink.activeTool != .none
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
                                            Text("Chess")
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
                    fitAllBoards(in: geo.size, animated: false)
                }
            }
            .onChange(of: geo.size) { _, newSize in
                stageSize = newSize
            }
        }
        .onKeyPress(.escape) {
            cancelAllActivities()
            return .handled
        }
        .onKeyPress(.delete) {
            guard ink.activeTool == .none, let sel = store.selectedSquare else { return .ignored }
            let b = store.activeBoard
            guard sel.r >= 0, sel.r < b.rows, sel.c >= 0, sel.c < b.cols,
                  b.squares[sel.r][sel.c].piece != nil else { return .ignored }
            didPushInputUndo = false
            store.pushUndo()
            var updated = b
            updated.squares[sel.r][sel.c].piece = nil
            updated.inputText = ChessSolvers.serializeBoard(updated)
            store.activeBoard = updated
            store.clearSolvers()
            return .handled
        }
        .onKeyPress(characters: CharacterSet(charactersIn: "fF0+-=")) { press in
            switch press.characters.lowercased() {
            case "f":
                fitAllBoards(animated: true)
                return .handled
            case "0":
                fitAllBoards(animated: true)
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
            clusterButton("Fit", help: "Fit Board to Screen (F)") { fitAllBoards(animated: true) }
            clusterButton("1:1", help: "Reset 100% Zoom") {
                withAnimation(.snappy(duration: 0.2)) {
                    viewportTransform.zoom = 1.0
                    viewportTransform.pan = CGSize(width: 84, height: 84)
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
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .foregroundStyle(Color(hex: "#FB7185"))
                    .padding(.horizontal, 8)
                    .frame(height: 26)
            }
            .buttonStyle(.plain)
            .help("Clear solvers, selection & ink tool (Esc)")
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
        let zoomPct = Int((viewportTransform.zoom * 100).rounded())
        let activeB = store.activeBoard

        let sqText: String = {
            if let hit = hoverSquareInfo, store.boards.indices.contains(hit.boardIdx) {
                let hb = store.boards[hit.boardIdx]
                let alg = ChessSolvers.algebraicNotation(r: hit.coord.r, c: hit.coord.c, rows: hb.rows)
                if let p = hb.squares[hit.coord.r][hit.coord.c].piece {
                    return "\(alg) (\(hit.coord.r),\(hit.coord.c)) · \(p.glyph) \(p.title)"
                }
                return "\(alg) (\(hit.coord.r),\(hit.coord.c))"
            }
            if let sel = store.selectedSquare, sel.r >= 0, sel.r < activeB.rows, sel.c >= 0, sel.c < activeB.cols {
                let alg = ChessSolvers.algebraicNotation(r: sel.r, c: sel.c, rows: activeB.rows)
                return "Selected \(alg)"
            }
            return "\(activeB.rows)×\(activeB.cols)"
        }()

        let extraText: String? = {
            if let msg = store.statusSummary { return msg }
            if (store.overlayMode == .manhattan || store.overlayMode == .chebyshev),
               store.referenceCoordForDistance == nil {
                return "Click any square to set \(store.overlayMode == .manhattan ? "Manhattan" : "Chebyshev") origin"
            }
            return nil
        }()

        let row = HStack(spacing: 8) {
            Text("\(zoomPct)%")
                .font(CPHFont.mono(10.5, weight: .bold))
                .foregroundStyle(palette.accent)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            Divider().frame(height: 11)
            Text(sqText)
                .font(CPHFont.mono(10.5, weight: .semibold))
                .foregroundStyle(palette.textPrimary)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            if let extraText {
                Divider().frame(height: 11)
                Text(extraText)
                    .font(CPHFont.mono(10.5, weight: .medium))
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(.horizontal, 11)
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

    private func handleSquareTap(_ coord: GridCoord) {
        if var bfs = store.bfsResult {
            let path = ChessSolvers.tracePath(to: coord, bfs: bfs)
            if !path.isEmpty {
                bfs.path = path
                store.bfsResult = bfs
                let alg = ChessSolvers.algebraicNotation(r: coord.r, c: coord.c, rows: store.activeBoard.rows)
                store.statusSummary = "\(bfs.piece.title) → \(alg): \(max(0, path.count - 1)) moves"
            } else {
                store.statusSummary = "Square unreachable by \(bfs.piece.title) (Esc to edit board)"
            }
            store.selectedSquare = coord
            return
        }

        store.selectedSquare = coord
        didPushInputUndo = false
        switch store.activeTool {
        case .place(let piece):
            store.pushUndo()
            var b = store.activeBoard
            b.squares[coord.r][coord.c].piece = (b.squares[coord.r][coord.c].piece == piece) ? nil : piece
            b.inputText = ChessSolvers.serializeBoard(b)
            store.activeBoard = b
        case .erase:
            guard store.activeBoard.squares[coord.r][coord.c].piece != nil else { return }
            store.pushUndo()
            var b = store.activeBoard
            b.squares[coord.r][coord.c].piece = nil
            b.inputText = ChessSolvers.serializeBoard(b)
            store.activeBoard = b
        case .select:
            break
        }
    }

    // MARK: - Canvas Rendering

    private var chessDrawingLayer: some View {
        let atk = store.attackStats
        let distRef = store.referenceCoordForDistance

        return Canvas { context, _ in
            let sz = squareSize * viewportTransform.zoom
            let headerFont = CPHFont.mono(max(8.5, min(12, sz * 0.24)), weight: .semibold)
            let rankOffset = max(16, sz * 0.36)
            let fileOffset = max(11, sz * 0.25)

            for (bIdx, board) in store.boards.enumerated() {
                let isActive = bIdx == store.activeBoardIndex
                let origin = viewportTransform.worldToScreen(CGPoint(x: board.offsetX, y: board.offsetY))

                // 1. Adaptive Header Pill (never clips long names or collides with files)
                let pillRect = headerPillRect(for: board)
                let isHeaderHot = isActive || hoverBoardHeaderIdx == bIdx
                context.fill(
                    Path(roundedRect: pillRect, cornerRadius: 6),
                    with: .color(isActive ? palette.accent : palette.surfaceElevated)
                )
                if !isActive {
                    context.stroke(
                        Path(roundedRect: pillRect, cornerRadius: 6),
                        with: .color(isHeaderHot ? palette.accent : palette.border),
                        lineWidth: 1
                    )
                }
                context.draw(
                    Text("\(board.name) (\(board.rows)×\(board.cols))")
                        .font(CPHFont.mono(10.5, weight: .bold))
                        .foregroundStyle(isActive ? palette.accentInk : palette.textSecondary),
                    at: CGPoint(x: pillRect.midX, y: pillRect.midY)
                )

                // 2. File (top) & Rank (left) Labels
                for c in 0..<board.cols {
                    let revC = workspace.isReversedIndexing ? (board.cols - 1 - c) : c
                    let lbl: String = {
                        if workspace.indexingMode == .zero || board.cols > 26 {
                            return "\(workspace.displayIndex(c, count: board.cols))"
                        }
                        return String(UnicodeScalar(97 + (revC % 26))!)
                    }()
                    context.draw(
                        Text(lbl).font(headerFont).foregroundStyle(palette.textMuted),
                        at: CGPoint(x: origin.x + (CGFloat(c) + 0.5) * sz, y: origin.y - fileOffset)
                    )
                }
                for r in 0..<board.rows {
                    let lbl: String = {
                        if workspace.indexingMode == .zero {
                            return "\(workspace.displayIndex(r, count: board.rows))"
                        }
                        return "\(workspace.isReversedIndexing ? (r + 1) : (board.rows - r))"
                    }()
                    context.draw(
                        Text(lbl).font(headerFont).foregroundStyle(palette.textMuted),
                        at: CGPoint(x: origin.x - rankOffset, y: origin.y + (CGFloat(r) + 0.5) * sz)
                    )
                }

                // 3. Squares, Overlays & Pieces
                for r in 0..<board.rows {
                    for c in 0..<board.cols {
                        let rect = CGRect(x: origin.x + CGFloat(c) * sz, y: origin.y + CGFloat(r) * sz, width: sz, height: sz)
                        let isLight = (r + c) % 2 == 0
                        let piece = board.squares[r][c].piece
                        let wallBg = workspace.themeMode.isDark ? Color(hex: "#090D16") : Color(hex: "#4B5563")
                        var bg = piece == .wall ? wallBg : (isLight ? palette.chessLight : palette.chessDark)

                        if isActive && piece != .wall {
                            switch store.overlayMode {
                            case .attack:
                                let isAttacked = r < atk.attackedMap.count && c < atk.attackedMap[r].count && atk.attackedMap[r][c]
                                bg = isAttacked ? Color(hex: "#F43F5E").opacity(0.45) : Color(hex: "#10B981").opacity(0.28)
                            case .bipartite:
                                bg = isLight ? Color(hex: "#38BDF8").opacity(0.28) : Color(hex: "#A855F7").opacity(0.28)
                            default:
                                break
                            }
                        }

                        context.fill(Path(rect), with: .color(bg))

                        let coord = GridCoord(r, c)
                        let isSelected = isActive && store.selectedSquare == coord
                        let isHovered = hoverSquareInfo?.boardIdx == bIdx && hoverSquareInfo?.coord == coord
                        let isBfsSource = isActive && (store.bfsResult.map { r < $0.distances.count && c < $0.distances[r].count && $0.distances[r][c] == 0 } ?? false)
                        let isPathTarget = isActive && store.bfsResult?.path.last == coord

                        if isPathTarget {
                            context.fill(Path(rect), with: .color(Color(hex: "#FBBF24").opacity(0.22)))
                        } else if isBfsSource {
                            context.fill(Path(rect), with: .color(palette.accent.opacity(0.22)))
                        }

                        if isSelected {
                            context.stroke(Path(rect.insetBy(dx: 1, dy: 1)), with: .color(Color(hex: "#FBBF24")), lineWidth: 2.3)
                        } else if isHovered {
                            context.stroke(Path(rect.insetBy(dx: 1, dy: 1)), with: .color(palette.accent.opacity(0.75)), lineWidth: 1.6)
                        } else {
                            context.stroke(Path(rect), with: .color(palette.border.opacity(0.75)), lineWidth: 0.65)
                        }

                        if let piece {
                            context.draw(
                                Text(piece.glyph)
                                    .font(.system(size: max(12, sz * 0.62)))
                                    .foregroundStyle(piece == .wall ? (workspace.themeMode.isDark ? Color(hex: "#94A3B8") : Color(hex: "#F8FAFC")) : palette.textPrimary),
                                at: CGPoint(x: rect.midX, y: rect.midY)
                            )
                        } else if isActive {
                            if let bfs = store.bfsResult, r < bfs.distances.count, c < bfs.distances[r].count, let d = bfs.distances[r][c] {
                                context.draw(
                                    Text("\(d)")
                                        .font(CPHFont.mono(max(9, sz * 0.34), weight: .bold))
                                        .foregroundStyle(workspace.themeMode.isDark ? Color(hex: "#38BDF8") : Color(hex: "#1D4ED8")),
                                    at: CGPoint(x: rect.midX, y: rect.midY)
                                )
                            } else if let ref = distRef, (store.overlayMode == .manhattan || store.overlayMode == .chebyshev) {
                                let d = store.overlayMode == .manhattan
                                    ? (abs(r - ref.r) + abs(c - ref.c))
                                    : max(abs(r - ref.r), abs(c - ref.c))
                                context.draw(
                                    Text("\(d)")
                                        .font(CPHFont.mono(max(9, sz * 0.32), weight: .semibold))
                                        .foregroundStyle(workspace.themeMode.isDark ? Color(hex: "#FBBF24") : Color(hex: "#B45309")),
                                    at: CGPoint(x: rect.midX, y: rect.midY)
                                )
                            }
                        }
                    }
                }

                // 4. Outer Board Frame
                let outerRect = CGRect(x: origin.x, y: origin.y, width: CGFloat(board.cols) * sz, height: CGFloat(board.rows) * sz)
                context.stroke(
                    Path(outerRect),
                    with: .color(isActive && store.boards.count > 1 ? palette.accent : palette.border),
                    lineWidth: isActive && store.boards.count > 1 ? 2.4 : 1.5
                )

                // 5. BFS Shortest Path or Knight's Tour Polyline & Move Badges
                let pathToDraw = isActive ? (!store.tourMoves.isEmpty ? store.tourMoves : (store.bfsResult?.path ?? [])) : []
                if pathToDraw.count >= 2 {
                    var p = Path()
                    for (i, sq) in pathToDraw.enumerated() {
                        let center = CGPoint(x: origin.x + (CGFloat(sq.c) + 0.5) * sz, y: origin.y + (CGFloat(sq.r) + 0.5) * sz)
                        if i == 0 { p.move(to: center) } else { p.addLine(to: center) }
                    }
                    let lineColor = store.tourMoves.isEmpty ? Color(hex: "#FBBF24") : Color(hex: "#FBBF24").opacity(0.65)
                    context.stroke(p, with: .color(lineColor), style: StrokeStyle(lineWidth: max(1.8, 2.6 * viewportTransform.zoom), lineCap: .round, lineJoin: .round))

                    // Directional arrowhead for BFS shortest path
                    if store.tourMoves.isEmpty, pathToDraw.count >= 2 {
                        let prev = pathToDraw[pathToDraw.count - 2]
                        let last = pathToDraw[pathToDraw.count - 1]
                        let p1 = CGPoint(x: origin.x + (CGFloat(prev.c) + 0.5) * sz, y: origin.y + (CGFloat(prev.r) + 0.5) * sz)
                        let p2 = CGPoint(x: origin.x + (CGFloat(last.c) + 0.5) * sz, y: origin.y + (CGFloat(last.r) + 0.5) * sz)
                        let ang = atan2(p2.y - p1.y, p2.x - p1.x)
                        let arrowLen = max(7, sz * 0.22)
                        var tip = Path()
                        tip.move(to: p2)
                        tip.addLine(to: CGPoint(x: p2.x - arrowLen * cos(ang - 0.45), y: p2.y - arrowLen * sin(ang - 0.45)))
                        tip.move(to: p2)
                        tip.addLine(to: CGPoint(x: p2.x - arrowLen * cos(ang + 0.45), y: p2.y - arrowLen * sin(ang + 0.45)))
                        context.stroke(tip, with: .color(Color(hex: "#FBBF24")), style: StrokeStyle(lineWidth: max(2, 2.6 * viewportTransform.zoom), lineCap: .round))
                    }

                    // Crisp pill badges on Knight's Tour moves so lines never slice across digits
                    if !store.tourMoves.isEmpty {
                        let badgeSize = max(14, sz * 0.42)
                        for (idx, sq) in store.tourMoves.enumerated() {
                            let center = CGPoint(x: origin.x + (CGFloat(sq.c) + 0.5) * sz, y: origin.y + (CGFloat(sq.r) + 0.5) * sz)
                            let badgeRect = CGRect(x: center.x - badgeSize * 0.5, y: center.y - badgeSize * 0.5, width: badgeSize, height: badgeSize)
                            let isFirst = idx == 0
                            let isLast = idx == store.tourMoves.count - 1
                            let badgeFill: Color = isFirst ? Color(hex: "#10B981") : (isLast ? Color(hex: "#F59E0B") : palette.surface.opacity(0.92))
                            let textCol: Color = (isFirst || isLast) ? .white : Color(hex: "#34D399")
                            context.fill(Path(roundedRect: badgeRect, cornerRadius: badgeSize * 0.35), with: .color(badgeFill))
                            context.stroke(Path(roundedRect: badgeRect, cornerRadius: badgeSize * 0.35), with: .color(palette.border), lineWidth: 0.7)
                            context.draw(
                                Text("\(idx + 1)")
                                    .font(CPHFont.mono(max(8, sz * 0.24), weight: .bold))
                                    .foregroundStyle(textCol),
                                at: center
                            )
                        }
                    }
                }
            }
        }
    }

    // MARK: - Helpers, Hit-Testing, Zoom & Snapshot

    private func headerPillRect(for board: ChessBoardEntry) -> CGRect {
        let sz = squareSize * viewportTransform.zoom
        let origin = viewportTransform.worldToScreen(CGPoint(x: board.offsetX, y: board.offsetY))
        let label = "\(board.name) (\(board.rows)×\(board.cols))"
        let pillW = max(116, CGFloat(label.count) * 7.2 + 22)
        let headerGap = max(22, sz * 0.42 + 8)
        return CGRect(x: origin.x, y: origin.y - headerGap - 24, width: pillW, height: 24)
    }

    private func hitTestHeaderPill(at pt: CGPoint) -> Int? {
        for (idx, b) in store.boards.enumerated().reversed() {
            if headerPillRect(for: b).insetBy(dx: -4, dy: -4).contains(pt) {
                return idx
            }
        }
        return nil
    }

    private func hitTestSquare(at pt: CGPoint) -> (boardIdx: Int, coord: GridCoord)? {
        let sz = squareSize * viewportTransform.zoom
        for (idx, b) in store.boards.enumerated().reversed() {
            let origin = viewportTransform.worldToScreen(CGPoint(x: b.offsetX, y: b.offsetY))
            let c = Int(floor((pt.x - origin.x) / sz))
            let r = Int(floor((pt.y - origin.y) / sz))
            if r >= 0 && r < b.rows && c >= 0 && c < b.cols {
                return (idx, GridCoord(r, c))
            }
        }
        return nil
    }

    private func applyAnchoredZoom(delta: CGFloat, anchor: CGPoint) {
        let oldZoom = viewportTransform.zoom
        let factor = max(0.5, min(1.8, 1.0 + delta))
        let newZoom = min(3.0, max(0.3, oldZoom * factor))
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
        let newZoom = min(3.0, max(0.3, oldZoom * factor))
        let worldPt = viewportTransform.screenToWorld(center)
        withAnimation(.snappy(duration: 0.16)) {
            viewportTransform.zoom = newZoom
            viewportTransform.pan = CGSize(
                width: center.x - worldPt.x * newZoom,
                height: center.y - worldPt.y * newZoom
            )
        }
    }

    private func fitAllBoards(in explicitSize: CGSize? = nil, animated: Bool) {
        let sz = explicitSize ?? stageSize
        guard sz.width > 80, sz.height > 80, !store.boards.isEmpty else { return }
        var minX = Double.infinity, minY = Double.infinity
        var maxX = -Double.infinity, maxY = -Double.infinity
        for b in store.boards {
            minX = min(minX, b.offsetX - 36)
            minY = min(minY, b.offsetY - 56)
            maxX = max(maxX, b.offsetX + Double(b.cols) * Double(squareSize) + 24)
            maxY = max(maxY, b.offsetY + Double(b.rows) * Double(squareSize) + 32)
        }
        let spanW = max(120, maxX - minX)
        let spanH = max(120, maxY - minY)
        let padW = max(120, Double(sz.width) - 96)
        let padH = max(120, Double(sz.height) - 96)
        let targetZoom = min(1.35, max(0.3, CGFloat(min(padW / spanW, padH / spanH))))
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
        store.clearSolvers()
        store.selectedSquare = nil
        if ink.activeTool != .none {
            ink.activeTool = .none
        }
    }

    @MainActor
    private func exportSnapshotToNotebook() {
        let saved = viewportTransform
        fitAllBoards(in: CGSize(width: 640, height: 420), animated: false)
        let png = SnapshotExporter.renderPNG(
            view: chessDrawingLayer.frame(width: 640, height: 420).background(palette.canvasBackground)
        )
        viewportTransform = saved
        workspace.pendingSnapshot = VisualizerSnapshotPayload(
            sourceModule: .chess,
            title: store.activeBoard.name,
            summary: "\(store.activeBoard.rows)×\(store.activeBoard.cols) board",
            pngData: png
        )
        workspace.activeModule = .notebooks
    }
}
