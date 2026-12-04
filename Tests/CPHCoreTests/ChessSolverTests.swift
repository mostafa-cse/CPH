import XCTest
@testable import CPH

final class ChessSolverTests: XCTestCase {
    func testFENAndAlgebraicAndAttackMap() {
        let template = ChessBoardEntry(rows: 8, cols: 8)
        let board = ChessSolvers.parseFEN("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR", template: template)
        XCTAssertNotNil(board)
        XCTAssertEqual(board?.squares[0][0].piece, .rook)
        XCTAssertEqual(board?.squares[0][4].piece, .king)
        XCTAssertEqual(board?.squares[4][4].piece, nil)

        let alg = ChessSolvers.parseInput("a8 R\nb8 #\nd8 .", into: template, mode: .auto, isOneIndexed: false, isReversed: false)
        XCTAssertEqual(alg.squares[0][0].piece, .rook)
        XCTAssertEqual(alg.squares[0][1].piece, .wall)
        let atk = ChessSolvers.computeAttackMap(alg)
        // Wall at b8 blocks rook ray from reaching c8!
        XCTAssertFalse(atk.attackedMap[0][2])
        XCTAssertTrue(atk.attackedMap[1][0])
    }

    func testNQueensEightByEightFinds92Solutions() {
        let board = ChessBoardEntry(rows: 8, cols: 8)
        let solutions = ChessSolvers.solveNQueens(board)
        XCTAssertEqual(solutions.count, 92)
    }

    func testMaxNRooksWithWallsAndKnightsTour() {
        let board = ChessBoardEntry(rows: 8, cols: 8)
        let rooks = ChessSolvers.solveMaxRooks(board)
        XCTAssertEqual(rooks.count, 8)

        let tour = ChessSolvers.solveKnightsTour(board, start: GridCoord(0, 0))
        XCTAssertEqual(tour.moves.count, 64)
        let tourFromMiddle = ChessSolvers.solveKnightsTour(board, start: GridCoord(2, 2))
        XCTAssertEqual(tourFromMiddle.moves.count, 64)

        // With walls splitting segments on a 3x3 board, max rooks can exceed 3.
        var walled = ChessBoardEntry(rows: 3, cols: 3)
        walled.squares[1][1].piece = .wall
        let splitRooks = ChessSolvers.solveMaxRooks(walled)
        XCTAssertGreaterThanOrEqual(splitRooks.count, 4)
    }

    func testPieceBFSAndPathTraceAndTransforms() {
        var board = ChessBoardEntry(rows: 8, cols: 8)
        let bfs = ChessSolvers.computePieceBFS(board: board, starts: [GridCoord(0, 0)], pieceType: .knight)
        XCTAssertEqual(bfs.distances[2][1], 1)
        XCTAssertEqual(bfs.reachableCount, 64)
        let path = ChessSolvers.tracePath(to: GridCoord(2, 1), bfs: bfs)
        XCTAssertEqual(path.count, 2)

        board.squares[0][0].piece = .queen
        let rot = ChessSolvers.rotate90CW(board)
        XCTAssertEqual(rot.squares[0][7].piece, .queen)
        let flipped = ChessSolvers.flipH(board)
        XCTAssertEqual(flipped.squares[0][7].piece, .queen)
    }

    func testChessStoreBoardsSolversAndAllPieceAttacks() {
        let store = ChessStore()
        store.boards = [ChessBoardEntry(name: "Audit", rows: 8, cols: 8)]
        store.activeBoardIndex = 0
        XCTAssertTrue(store.isBoardEmpty)

        // Multi-board add, clone, remove guard
        store.addBoard()
        XCTAssertEqual(store.boards.count, 2)
        store.addBoard(clone: true)
        XCTAssertEqual(store.boards.count, 3)
        store.removeActiveBoard()
        store.removeActiveBoard()
        XCTAssertEqual(store.boards.count, 1)
        store.removeActiveBoard()
        XCTAssertEqual(store.boards.count, 1)

        // N-Queens solver & solution wraparound navigation
        store.runNQueens()
        XCTAssertEqual(store.nqueensSolutions.count, 92)
        store.applyNQueensSolution(-1)
        XCTAssertEqual(store.nqueensIndex, 91)
        store.applyNQueensSolution(92)
        XCTAssertEqual(store.nqueensIndex, 0)

        // Max N-Rooks preserves walls + clearBoard & undo/redo
        store.clearBoard()
        XCTAssertTrue(store.isBoardEmpty)
        var walled = store.activeBoard
        walled.squares[0][0].piece = .wall
        store.activeBoard = walled
        store.runMaxRooks()
        XCTAssertEqual(store.activeBoard.squares[0][0].piece, .wall)
        XCTAssertEqual(store.attackStats.pieceCount, 8)

        // Piece BFS & Knight's Tour
        store.clearBoard()
        var kb = store.activeBoard
        kb.squares[3][3].piece = .knight
        store.activeBoard = kb
        store.selectedSquare = GridCoord(3, 3)
        store.runPieceBFS()
        XCTAssertEqual(store.bfsResult?.reachableCount, 64)
        store.runKnightsTour()
        XCTAssertEqual(store.tourMoves.count, 64)

        // Wall addition + undo/redo restoration
        store.addRandomWalls(probability: 1.0)
        XCTAssertEqual(store.attackStats.wallCount, 63)
        XCTAssertTrue(store.canUndo)
        store.undo()
        XCTAssertEqual(store.attackStats.wallCount, 0)
        XCTAssertTrue(store.canRedo)
        store.redo()
        XCTAssertEqual(store.attackStats.wallCount, 63)

        // Attack maps for Bishop, King, Pawn
        var b = ChessBoardEntry(rows: 5, cols: 5)
        b.squares[2][2].piece = .bishop
        XCTAssertEqual(ChessSolvers.computeAttackMap(b).attackedCount, 8)
        b.squares[2][2].piece = .king
        XCTAssertEqual(ChessSolvers.computeAttackMap(b).attackedCount, 8)
        b.squares[2][2].piece = .pawn
        XCTAssertEqual(ChessSolvers.computeAttackMap(b).attackedCount, 2)
    }
}
