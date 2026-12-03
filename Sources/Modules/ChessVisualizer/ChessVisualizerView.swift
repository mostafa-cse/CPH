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

    public var activeBoard: ChessBoardEntry {
        get { boards[min(max(0, activeBoardIndex), max(0, boards.count - 1))] }
        set {
            let idx = min(max(0, activeBoardIndex), max(0, boards.count - 1))
            guard boards.indices.contains(idx) else { return }
            boards[idx] = newValue
            save()
        }
    }

    public var attackStats: ChessAttackStats {
        ChessSolvers.computeAttackMap(activeBoard)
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
        clearSolvers()
        save()
    }

    public func redo() {
        guard let nxt = redoStack.popLast() else { return }
        undoStack.append(boards)
        boards = nxt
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

    public func addBoard(clone: Bool = false) {
        pushUndo()
        let cur = activeBoard
        if clone {
            var copy = cur
            copy.id = UUID()
            copy.name = "\(cur.name) Copy"
            copy.offsetX += Double(cur.cols * 46 + 80)
            boards.append(copy)
        } else {
            let n = boards.count + 1
            boards.append(ChessBoardEntry(name: "Board \(n)", rows: 8, cols: 8, offsetX: cur.offsetX + Double(cur.cols * 46 + 80), offsetY: cur.offsetY))
        }
        activeBoardIndex = boards.count - 1
        clearSolvers()
        save()
    }

    public func removeActiveBoard() {
        guard boards.count > 1 else { return }
        pushUndo()
        boards.remove(at: activeBoardIndex)
        activeBoardIndex = min(activeBoardIndex, boards.count - 1)
        clearSolvers()
        save()
    }

    public func runPieceBFS() {
        clearSolvers()
        let b = activeBoard
        var starts: [GridCoord] = []
        var pieceType: ChessPieceKind = .knight

        if let sel = selectedSquare, let p = b.squares[sel.r][sel.c].piece, p.isMovablePiece {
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
            starts = [selectedSquare ?? GridCoord(0, 0)]
            if case .place(let p) = activeTool, p.isMovablePiece { pieceType = p }
        }

        let res = ChessSolvers.computePieceBFS(board: b, starts: starts, pieceType: pieceType)
        bfsResult = res
        statusSummary = "\(pieceType.title) BFS: \(res.reachableCount)/\(res.traversableCount) reachable (tap target square for shortest path)"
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
        let res = ChessSolvers.solveKnightsTour(activeBoard, start: selectedSquare)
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
    @State private var rowsInput: Int = 8
    @State private var colsInput: Int = 8
    @State private var draggingBoardIdx: Int?
    @State private var isInspectorSheetPresented = false

    private let inkScope = "chess_canvas"
    private let squareSize: CGFloat = 48

    public init(store: ChessStore, ink: InkController, workspace: AppWorkspaceState) {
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
                chessCanvasStage

                VStack {
                    if ink.activeTool != .none {
                        WhiteboardToolbarView(ink: ink, scope: inkScope, theme: workspace.themeMode)
                    } else {
                        topBar
                    }
                    Spacer()
                }
                .padding(.top, workspace.isFullDisplayMode ? 52 : 10)
                .padding(.horizontal, 12)

                VStack {
                    Spacer()
                    if let msg = store.statusSummary {
                        Text(msg)
                            .font(CPHFont.mono(11, weight: .semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay(Capsule().stroke(palette.accent, lineWidth: 1))
                    }
                    HStack {
                        let st = store.attackStats
                        Text("Pieces: \(st.pieceCount) · Walls: \(st.wallCount) · Safe: \(st.safeCount)")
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
                    .navigationTitle("Chess & Boards")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { isInspectorSheetPresented = false }
                        }
                    }
            }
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
                // Multi-board Switcher
                VStack(alignment: .leading, spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(Array(store.boards.enumerated()), id: \.element.id) { idx, b in
                                Button(b.name) {
                                    store.activeBoardIndex = idx
                                    rowsInput = b.rows
                                    colsInput = b.cols
                                    store.clearSolvers()
                                }
                                .buttonStyle(.bordered)
                                .tint(store.activeBoardIndex == idx ? palette.accent : palette.textMuted)
                                .controlSize(.small)
                            }
                            Button("+ Chess") { store.addBoard() }.buttonStyle(.borderedProminent).controlSize(.small)
                        }
                    }
                    HStack(spacing: 6) {
                        Button("Clone") { store.addBoard(clone: true) }.buttonStyle(.bordered).controlSize(.small)
                        Button("Remove", role: .destructive) { store.removeActiveBoard() }
                            .buttonStyle(.bordered).controlSize(.small).disabled(store.boards.count <= 1)
                        Button("Undo") { store.undo() }.buttonStyle(.bordered).controlSize(.small)
                        Button("Redo") { store.redo() }.buttonStyle(.bordered).controlSize(.small)
                    }
                }

                Divider().overlay(palette.border)

                // Dimensions & Presets
                VStack(alignment: .leading, spacing: 8) {
                    Text("DIMENSIONS (\(store.activeBoard.rows)×\(store.activeBoard.cols))")
                        .font(CPHFont.mono(11, weight: .bold))
                        .foregroundStyle(palette.textMuted)
                    HStack {
                        Stepper("N: \(rowsInput)", value: $rowsInput, in: 1...30).font(CPHFont.mono(11))
                        Stepper("M: \(colsInput)", value: $colsInput, in: 1...30).font(CPHFont.mono(11))
                    }
                    HStack(spacing: 6) {
                        Button("Apply") {
                            store.pushUndo()
                            store.activeBoard = ChessSolvers.resizePreserving(store.activeBoard, rows: rowsInput, cols: colsInput)
                        }.buttonStyle(.borderedProminent).controlSize(.small)
                        ForEach([4, 5, 8, 10], id: \.self) { dim in
                            Button("\(dim)×\(dim)") {
                                rowsInput = dim; colsInput = dim
                                store.pushUndo()
                                store.activeBoard = ChessSolvers.resizePreserving(store.activeBoard, rows: dim, cols: dim)
                            }.buttonStyle(.bordered).controlSize(.small)
                        }
                    }
                }

                Divider().overlay(palette.border)

                // Two-Way FEN / Board / Algebraic Input
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("BOARD / FEN / COORDS")
                            .font(CPHFont.mono(11, weight: .bold))
                            .foregroundStyle(palette.textMuted)
                        Spacer()
                        Picker("Mode", selection: $store.inputMode) {
                            Text("Auto").tag(ChessInputMode.auto)
                            Text("Board").tag(ChessInputMode.board)
                        }.pickerStyle(.segmented).frame(width: 115)
                        Menu("Export") {
                            Button("Copy Board Grid") {
                                PlatformClipboard.copy(ChessSolvers.serializeBoard(store.activeBoard))
                                workspace.showToast("Copied Board I/O", kind: .success)
                            }
                            Button("Send Snapshot to Notebook") { exportSnapshotToNotebook() }
                        }.font(.caption.weight(.semibold))
                    }

                    TextEditor(text: Binding(
                        get: { store.activeBoard.inputText },
                        set: { raw in
                            store.pushUndo()
                            store.activeBoard = ChessSolvers.parseInput(
                                raw,
                                into: store.activeBoard,
                                mode: store.inputMode,
                                isOneIndexed: workspace.indexingMode == .one,
                                isReversed: workspace.isReversedIndexing
                            )
                            store.clearSolvers()
                        }
                    ))
                    .font(CPHFont.mono(12))
                    .frame(height: 92)
                    .padding(6)
                    .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.border, lineWidth: 1))
                    .scrollContentBackground(.hidden)
                }

                Divider().overlay(palette.border)

                // Pieces & Board Transforms
                VStack(alignment: .leading, spacing: 8) {
                    Text("PIECES & TOOLS")
                        .font(CPHFont.mono(11, weight: .bold))
                        .foregroundStyle(palette.textMuted)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 84))], spacing: 6) {
                        ForEach(ChessPieceKind.allCases) { piece in
                            let selected = store.activeTool == .place(piece)
                            Button("\(piece.glyph) \(piece.title)") {
                                store.activeTool = .place(piece)
                            }
                            .buttonStyle(.bordered)
                            .tint(selected ? palette.accent : palette.textSecondary)
                            .controlSize(.small)
                        }
                        Button("◎ Select") { store.activeTool = .select }
                            .buttonStyle(.bordered)
                            .tint(store.activeTool == .select ? palette.accent : palette.textSecondary)
                            .controlSize(.small)
                        Button("⌫ Erase") { store.activeTool = .erase }
                            .buttonStyle(.bordered)
                            .tint(store.activeTool == .erase ? Color(hex: "#F43F5E") : palette.textSecondary)
                            .controlSize(.small)
                    }

                    HStack(spacing: 6) {
                        Button("Walls #") {
                            store.pushUndo()
                            var b = store.activeBoard
                            for r in 0..<b.rows {
                                for c in 0..<b.cols where b.squares[r][c].piece == nil && Double.random(in: 0...1) < 0.2 {
                                    b.squares[r][c].piece = .wall
                                }
                            }
                            b.inputText = ChessSolvers.serializeBoard(b)
                            store.activeBoard = b
                        }
                        Button("Rot 90°") {
                            store.pushUndo()
                            var b = ChessSolvers.rotate90CW(store.activeBoard)
                            b.inputText = ChessSolvers.serializeBoard(b)
                            store.activeBoard = b
                        }
                        Button("Flip H") {
                            store.pushUndo()
                            var b = ChessSolvers.flipH(store.activeBoard)
                            b.inputText = ChessSolvers.serializeBoard(b)
                            store.activeBoard = b
                        }
                        Button("Clear", role: .destructive) {
                            store.pushUndo()
                            var b = store.activeBoard
                            b.squares = Array(repeating: Array(repeating: ChessSquare(), count: b.cols), count: b.rows)
                            b.inputText = ChessSolvers.serializeBoard(b)
                            store.activeBoard = b
                            store.clearSolvers()
                        }
                    }
                    .buttonStyle(.bordered).controlSize(.small)
                }

                Divider().overlay(palette.border)

                // Overlays & Solvers
                VStack(alignment: .leading, spacing: 8) {
                    Text("OVERLAYS & SOLVERS")
                        .font(CPHFont.mono(11, weight: .bold))
                        .foregroundStyle(palette.textMuted)

                    Picker("Overlay", selection: $store.overlayMode) {
                        ForEach(ChessOverlayMode.allCases) { m in
                            Text(m.title).tag(m)
                        }
                    }
                    .pickerStyle(.menu)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 120))], spacing: 6) {
                        Button("Piece BFS") { store.runPieceBFS() }
                        Button("Attack Map") {
                            store.overlayMode = (store.overlayMode == .attack) ? .none : .attack
                        }
                        Button("N-Queens") { store.runNQueens() }
                        Button("Max N-Rooks") { store.runMaxRooks() }
                        Button("Knight Tour") { store.runKnightsTour() }
                        Button("Clear Solvers") { store.clearSolvers(); store.overlayMode = .none }
                    }
                    .buttonStyle(.bordered).controlSize(.small)

                    if !store.nqueensSolutions.isEmpty {
                        HStack(spacing: 8) {
                            Text("N-Queens \(store.nqueensIndex + 1)/\(store.nqueensSolutions.count)")
                                .font(CPHFont.mono(11, weight: .bold))
                            Spacer()
                            Button("Prev") {
                                store.isPlayingNQueens = false
                                store.applyNQueensSolution(store.nqueensIndex - 1)
                            }
                            Button("Next") {
                                store.isPlayingNQueens = false
                                store.applyNQueensSolution(store.nqueensIndex + 1)
                            }
                            Button(store.isPlayingNQueens ? "Pause" : "Auto") {
                                store.isPlayingNQueens.toggle()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .controlSize(.small)
                    }
                }
            }
            .padding(12)
        }
        .background(palette.sidebarBackground)
    }

    // MARK: - Top Bar & Canvas Stage

    private var topBar: some View {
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
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
    }

    private var chessCanvasStage: some View {
        ZStack {
            chessDrawingLayer
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { val in
                            if draggingBoardIdx == nil && lastPanDrag == .zero {
                                if let bIdx = hitTestHeaderPill(at: val.startLocation) {
                                    draggingBoardIdx = bIdx
                                    store.activeBoardIndex = bIdx
                                    lastPanDrag = val.translation
                                } else {
                                    lastPanDrag = val.translation
                                }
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
                                handleSquareTap(hit.coord)
                            }
                            lastPanDrag = .zero
                            draggingBoardIdx = nil
                            store.save()
                        }
                )
                .gesture(
                    MagnifyGesture()
                        .onChanged { val in
                            if basePinchZoom == nil { basePinchZoom = viewportTransform.zoom }
                            viewportTransform.zoom = min(3.0, max(0.3, (basePinchZoom ?? 1.0) * val.magnification))
                        }
                        .onEnded { _ in basePinchZoom = nil }
                )

            WorldInkOverlayView(ink: ink, scope: inkScope, theme: workspace.themeMode, transform: viewportTransform)
        }
    }

    private func handleSquareTap(_ coord: GridCoord) {
        if var bfs = store.bfsResult {
            // Tap target square to trace shortest path arrows!
            let path = ChessSolvers.tracePath(to: coord, bfs: bfs)
            if !path.isEmpty {
                bfs.path = path
                store.bfsResult = bfs
                store.statusSummary = "\(bfs.piece.title) Shortest Path: \(max(0, path.count - 1)) moves"
                return
            }
        }

        store.selectedSquare = coord
        switch store.activeTool {
        case .place(let piece):
            store.pushUndo()
            var b = store.activeBoard
            b.squares[coord.r][coord.c].piece = (b.squares[coord.r][coord.c].piece == piece) ? nil : piece
            b.inputText = ChessSolvers.serializeBoard(b)
            store.activeBoard = b
        case .erase:
            store.pushUndo()
            var b = store.activeBoard
            b.squares[coord.r][coord.c].piece = nil
            b.inputText = ChessSolvers.serializeBoard(b)
            store.activeBoard = b
        case .select:
            break
        }
    }

    private var chessDrawingLayer: some View {
        let atk = store.attackStats

        return Canvas { context, _ in
            let sz = squareSize * viewportTransform.zoom
            for (bIdx, board) in store.boards.enumerated() {
                let isActive = bIdx == store.activeBoardIndex
                let origin = viewportTransform.worldToScreen(CGPoint(x: board.offsetX, y: board.offsetY))

                let pillRect = CGRect(x: origin.x, y: origin.y - 38, width: 134, height: 24)
                context.fill(Path(roundedRect: pillRect, cornerRadius: 6), with: .color(isActive ? palette.accent : palette.surfaceElevated))
                context.draw(
                    Text("\(board.name) (\(board.rows)×\(board.cols))")
                        .font(CPHFont.mono(10, weight: .bold))
                        .foregroundStyle(isActive ? Color.white : palette.textSecondary),
                    at: CGPoint(x: pillRect.midX, y: pillRect.midY)
                )

                // Rank / File headers
                for c in 0..<board.cols {
                    let lbl = workspace.indexingMode == .zero ? "\(workspace.displayIndex(c, count: board.cols))" : String(UnicodeScalar(97 + (c % 26))!)
                    context.draw(Text(lbl).font(CPHFont.mono(max(8, 10 * viewportTransform.zoom))).foregroundStyle(palette.textMuted),
                                 at: CGPoint(x: origin.x + (CGFloat(c) + 0.5) * sz, y: origin.y - 9))
                }
                for r in 0..<board.rows {
                    let lbl = "\(workspace.displayIndex(r, count: board.rows))"
                    context.draw(Text(lbl).font(CPHFont.mono(max(8, 10 * viewportTransform.zoom))).foregroundStyle(palette.textMuted),
                                 at: CGPoint(x: origin.x - 14, y: origin.y + (CGFloat(r) + 0.5) * sz))
                }

                // Squares
                for r in 0..<board.rows {
                    for c in 0..<board.cols {
                        let rect = CGRect(x: origin.x + CGFloat(c) * sz, y: origin.y + CGFloat(r) * sz, width: sz, height: sz)
                        let isLight = (r + c) % 2 == 0
                        let piece = board.squares[r][c].piece
                        var bg = piece == .wall ? Color(hex: "#090D16") : (isLight ? palette.chessLight : palette.chessDark)

                        if isActive && piece != .wall {
                            switch store.overlayMode {
                            case .attack:
                                bg = atk.attackedMap[r][c] ? Color(hex: "#F43F5E").opacity(0.45) : Color(hex: "#10B981").opacity(0.28)
                            case .bipartite:
                                bg = isLight ? Color(hex: "#38BDF8").opacity(0.28) : Color(hex: "#A855F7").opacity(0.28)
                            default: break
                            }
                        }

                        context.fill(Path(rect), with: .color(bg))
                        let isSelected = isActive && store.selectedSquare == GridCoord(r, c)
                        context.stroke(Path(rect), with: .color(isSelected ? Color(hex: "#FBBF24") : palette.border), lineWidth: isSelected ? 2.4 : 0.7)

                        if let piece {
                            context.draw(
                                Text(piece.glyph)
                                    .font(.system(size: max(12, sz * 0.62)))
                                    .foregroundStyle(piece == .wall ? Color(hex: "#64748B") : palette.textPrimary),
                                at: CGPoint(x: rect.midX, y: rect.midY)
                            )
                        } else if isActive {
                            if let bfs = store.bfsResult, let d = bfs.distances[r][c] {
                                context.draw(
                                    Text("\(d)").font(CPHFont.mono(max(9, sz * 0.34), weight: .bold)).foregroundStyle(Color(hex: "#38BDF8")),
                                    at: CGPoint(x: rect.midX, y: rect.midY)
                                )
                            } else if let ref = store.selectedSquare, (store.overlayMode == .manhattan || store.overlayMode == .chebyshev) {
                                let d = store.overlayMode == .manhattan
                                    ? (abs(r - ref.r) + abs(c - ref.c))
                                    : max(abs(r - ref.r), abs(c - ref.c))
                                context.draw(
                                    Text("\(d)").font(CPHFont.mono(max(9, sz * 0.32))).foregroundStyle(Color(hex: "#FBBF24")),
                                    at: CGPoint(x: rect.midX, y: rect.midY)
                                )
                            }
                        }
                    }
                }

                // BFS Shortest Path Arrows or Knight's Tour Polyline
                let pathToDraw = isActive ? (!store.tourMoves.isEmpty ? store.tourMoves : (store.bfsResult?.path ?? [])) : []
                if pathToDraw.count >= 2 {
                    var p = Path()
                    for (i, sq) in pathToDraw.enumerated() {
                        let center = CGPoint(x: origin.x + (CGFloat(sq.c) + 0.5) * sz, y: origin.y + (CGFloat(sq.r) + 0.5) * sz)
                        if i == 0 { p.move(to: center) } else { p.addLine(to: center) }
                    }
                    context.stroke(p, with: .color(Color(hex: "#FBBF24")), style: StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round))

                    if !store.tourMoves.isEmpty {
                        for (idx, sq) in store.tourMoves.enumerated() {
                            let center = CGPoint(x: origin.x + (CGFloat(sq.c) + 0.5) * sz, y: origin.y + (CGFloat(sq.r) + 0.5) * sz)
                            context.draw(
                                Text("\(idx + 1)").font(CPHFont.mono(max(8, sz * 0.28), weight: .bold)).foregroundStyle(Color(hex: "#10B981")),
                                at: center
                            )
                        }
                    }
                }
            }
        }
    }

    private func hitTestHeaderPill(at pt: CGPoint) -> Int? {
        for (idx, b) in store.boards.enumerated().reversed() {
            let origin = viewportTransform.worldToScreen(CGPoint(x: b.offsetX, y: b.offsetY))
            if CGRect(x: origin.x, y: origin.y - 38, width: 134, height: 26).contains(pt) { return idx }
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

    private var zoomPill: some View {
        HStack(spacing: 6) {
            Button { viewportTransform.zoom = max(0.3, viewportTransform.zoom - 0.15) } label: { Image(systemName: "minus") }
            Button { viewportTransform.zoom = min(3.0, viewportTransform.zoom + 0.15) } label: { Image(systemName: "plus") }
            Button("1:1") { viewportTransform.zoom = 1.0; viewportTransform.pan = CGSize(width: 90, height: 80) }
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
