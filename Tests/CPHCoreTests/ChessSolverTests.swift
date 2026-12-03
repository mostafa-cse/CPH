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
}
