import XCTest
@testable import CPH

final class MatrixEngineTests: XCTestCase {
    func testBigIntArithmeticXorAndGCD() {
        let a = CPBigInt(parsing: "100000000000000000000")!
        let b = CPBigInt(parsing: "25000000000000000000")!
        XCTAssertEqual((a + b).description, "125000000000000000000")
        XCTAssertEqual((a - b).description, "75000000000000000000")
        XCTAssertEqual((CPBigInt(123456789) * CPBigInt(987654321)).description, "121932631112635269")
        XCTAssertEqual(CPBigInt.gcd(CPBigInt(48), CPBigInt(18)), CPBigInt(6))
        XCTAssertEqual(CPBigInt(5) ^ CPBigInt(3), CPBigInt(6))
    }

    func testStringPreservingAndSubmatrixStats() {
        var entry = MatrixGridEntry(name: "Strings", rows: 2, cols: 2)
        entry = MatrixAlgorithms.parseBatchInput("007 12\n24 36", into: entry, mode: .matrix, isOneIndexed: false, isReversed: false)
        XCTAssertEqual(entry.cells[0][0].val, "007")

        let allCoords = [GridCoord(0, 0), GridCoord(0, 1), GridCoord(1, 0), GridCoord(1, 1)]
        let stats = MatrixAlgorithms.computeSubmatrixStats(entry, selected: allCoords, rangeText: "(0,0)..(1,1)")
        XCTAssertEqual(stats.area, 4)
        XCTAssertEqual(stats.sumText, "79")
        XCTAssertEqual(stats.xorText, String(7 ^ 12 ^ 24 ^ 36))
        XCTAssertEqual(stats.gcdText, "1")
    }

    func testPrefixDiffKadaneAndTransforms() {
        var entry = MatrixGridEntry(name: "Test", rows: 3, cols: 3)
        entry = MatrixAlgorithms.parseBatchInput("1 2 -1\n-3 4 2\n2 -1 3", into: entry, mode: .matrix, isOneIndexed: false, isReversed: false)
        let pref = MatrixAlgorithms.computePrefixOverlay(entry)
        XCTAssertEqual(pref.values[2][2], "9")
        let diff = MatrixAlgorithms.computeDiffOverlay(entry)
        XCTAssertEqual(diff.values[0][0], "1")
        let kadane = MatrixAlgorithms.runKadane2D(entry)
        XCTAssertTrue(kadane.overlay.summaryText.contains("9"))

        let rot = MatrixAlgorithms.rotateCW(entry)
        XCTAssertEqual(rot.cells[0][2].val, "1")
        let trans = MatrixAlgorithms.transpose(entry)
        XCTAssertEqual(trans.cells[1][0].val, "2")
        let cpp = MatrixAlgorithms.exportCpp(entry)
        XCTAssertTrue(cpp.contains("vector<vector<long long>>"))
    }

    func testGridBFSDijkstraDPComponentsSpiralAndRings() {
        var entry = MatrixGridEntry(name: "Maze", rows: 3, cols: 3)
        entry = MatrixAlgorithms.parseBatchInput("S.#\n..#\n..E", into: entry, mode: .auto, isOneIndexed: false, isReversed: false)
        let bfs = MatrixAlgorithms.runBFS(entry, dirMode: .four)
        XCTAssertEqual(bfs.values[2][2], "4")
        let ways = MatrixAlgorithms.runDPWays(entry)
        XCTAssertEqual(ways.values[2][2], "3")
        let comps = MatrixAlgorithms.runComponents(entry, dirMode: .four)
        XCTAssertTrue(comps.summaryText.contains("1"))
        let spiral = MatrixAlgorithms.runSpiralOverlay(entry)
        XCTAssertEqual(spiral.values[1][1], "9")
        let rings = MatrixAlgorithms.runRingLayersOverlay(entry)
        XCTAssertEqual(rings.values[0][0], "L0")
        XCTAssertEqual(rings.values[1][1], "L1")

        // Non-numeric submatrix stats should report "-" instead of fake zeros
        let nonNumStats = MatrixAlgorithms.computeSubmatrixStats(entry, selected: [GridCoord(0, 0), GridCoord(0, 2)], rangeText: "(0,0)..(0,2)")
        XCTAssertEqual(nonNumStats.sumText, "-")
        XCTAssertEqual(nonNumStats.xorText, "-")
        XCTAssertEqual(nonNumStats.gcdText, "-")

        // Compact single-char C++ export + wall skipping in stats + two-way batch formatting
        let cppStr = MatrixAlgorithms.exportCpp(entry)
        XCTAssertTrue(cppStr.contains("vector<string> grid ="))
        let wallExcludedStats = MatrixAlgorithms.computeSubmatrixStats(entry, selected: [GridCoord(0, 2)], rangeText: "[0,2]x[0,2] (1×1)")
        XCTAssertEqual(wallExcludedStats.area, 1)
        XCTAssertEqual(wallExcludedStats.sumText, "-")

        var coordGrid = MatrixGridEntry(name: "Coord", rows: 4, cols: 4)
        coordGrid = MatrixAlgorithms.parseBatchInput("0 1 42\n2 3 99", into: coordGrid, mode: .auto, isOneIndexed: false, isReversed: false)
        let formattedCoords = MatrixAlgorithms.formatBatchInput(coordGrid, mode: .auto, isOneIndexed: true, isReversed: false, existingInput: "0 1 42\n2 3 99")
        XCTAssertEqual(formattedCoords, "1 2 42\n3 4 99")

        let note = MatrixCanvasNote(title: "DP Idea", text: "dp[r][c]", fontSize: 18)
        XCTAssertEqual(note.title, "DP Idea")
        XCTAssertEqual(note.fontSize, 18)

        // Store color assignment & revocation back to default (nil)
        let store = MatrixStore()
        store.items = [MatrixGridEntry(name: "ColorTest", rows: 3, cols: 3)]
        store.activeItemIndex = 0
        store.selectedCoords = [GridCoord(0, 0), GridCoord(0, 1)]
        store.applyColorToSelection("#10B981")
        XCTAssertTrue(store.hasColoredCellsInSelection)
        XCTAssertEqual(store.activeItem.cells[0][0].colorHex, "#10B981")
        store.applyColorToSelection(nil)
        XCTAssertFalse(store.hasColoredCellsInSelection)
        XCTAssertNil(store.activeItem.cells[0][0].colorHex)
        store.selectedCoords = [GridCoord(1, 1)]
        store.applyColorToSelection("#38BDF8")
        store.selectedCoords = []
        store.revokeCellColor(at: GridCoord(1, 1))
        XCTAssertNil(store.activeItem.cells[1][1].colorHex)
        XCTAssertFalse(store.hasColoredCellsInActiveItem)
    }

    func testMatrixStoreWorkflowsTransformsAndSelectionModes() {
        let store = MatrixStore()
        store.items = [MatrixGridEntry(name: "Base", kind: .grid, rows: 4, cols: 4)]
        store.activeItemIndex = 0
        store.autoPaintOnSelect = true
        store.activeColorHex = "#F59E0B"

        // All 6 selection modes with auto-paint + Default/nil brush revocation
        store.buildSelection(from: GridCoord(0, 0), to: GridCoord(0, 0), modeOverride: .cell, applyAutoPaint: true)
        XCTAssertEqual(store.selectedCoords.count, 1)
        XCTAssertEqual(store.activeItem.cells[0][0].colorHex, "#F59E0B")

        store.activeColorHex = nil
        store.buildSelection(from: GridCoord(0, 0), to: GridCoord(0, 0), modeOverride: .cell, applyAutoPaint: true)
        XCTAssertNil(store.activeItem.cells[0][0].colorHex)

        store.activeColorHex = "#38BDF8"
        store.buildSelection(from: GridCoord(1, 0), to: GridCoord(1, 3), modeOverride: .row, applyAutoPaint: true)
        XCTAssertEqual(store.selectedCoords.count, 4)
        store.buildSelection(from: GridCoord(0, 2), to: GridCoord(3, 2), modeOverride: .col, applyAutoPaint: true)
        XCTAssertEqual(store.selectedCoords.count, 4)
        store.buildSelection(from: GridCoord(0, 0), to: GridCoord(0, 0), modeOverride: .diag, applyAutoPaint: false)
        XCTAssertEqual(store.selectedCoords.count, 4)
        store.buildSelection(from: GridCoord(0, 3), to: GridCoord(0, 3), modeOverride: .antidiag, applyAutoPaint: false)
        XCTAssertEqual(store.selectedCoords.count, 4)
        store.buildSelection(from: GridCoord(0, 0), to: GridCoord(1, 1), modeOverride: .rect, applyAutoPaint: true)
        XCTAssertEqual(store.selectedCoords.count, 4)
        store.toggleCellInSelection(GridCoord(2, 2))
        XCTAssertEqual(store.selectedCoords.count, 5)
        store.toggleCellInSelection(GridCoord(2, 2))
        XCTAssertEqual(store.selectedCoords.count, 4)

        // clearAllColors & undo/redo restores colored state cleanly
        XCTAssertTrue(store.hasColoredCellsInActiveItem)
        store.clearAllColors()
        XCTAssertFalse(store.hasColoredCellsInActiveItem)
        XCTAssertTrue(store.canUndo)
        store.undo()
        XCTAssertTrue(store.hasColoredCellsInActiveItem)
        XCTAssertTrue(store.canRedo)
        store.redo()
        XCTAssertFalse(store.hasColoredCellsInActiveItem)

        // Resize, clone, remove guard, transforms preserving colors
        var tagged = store.activeItem
        tagged.cells[0][1].val = "9"
        tagged.cells[0][1].colorHex = "#EF4444"
        let rot = MatrixAlgorithms.rotateCW(tagged)
        XCTAssertEqual(rot.cells[1][3].val, "9")
        XCTAssertEqual(rot.cells[1][3].colorHex, "#EF4444")
        let trans = MatrixAlgorithms.transpose(tagged)
        XCTAssertEqual(trans.cells[1][0].val, "9")
        XCTAssertEqual(trans.cells[1][0].colorHex, "#EF4444")
        let flipH = MatrixAlgorithms.flipH(tagged)
        XCTAssertEqual(flipH.cells[0][2].val, "9")
        let flipV = MatrixAlgorithms.flipV(tagged)
        XCTAssertEqual(flipV.cells[3][1].val, "9")

        store.addItem(kind: .grid, cloneActive: true)
        XCTAssertEqual(store.items.count, 2)
        store.resizeActive(rows: 6, cols: 5)
        XCTAssertEqual(store.activeItem.rows, 6)
        XCTAssertEqual(store.activeItem.cols, 5)
        store.removeActiveItem()
        XCTAssertEqual(store.items.count, 1)
        store.removeActiveItem()
        XCTAssertEqual(store.items.count, 1)

        // Negative-only 2D Kadane & DP Ways + Maze
        var neg = MatrixGridEntry(name: "Neg", rows: 2, cols: 2)
        neg = MatrixAlgorithms.parseBatchInput("-5 -2\n-9 -4", into: neg, mode: .matrix, isOneIndexed: false, isReversed: false)
        let kadane = MatrixAlgorithms.runKadane2D(neg)
        XCTAssertEqual(kadane.selection, [GridCoord(0, 1)])
        let ways = MatrixAlgorithms.runDPWays(MatrixGridEntry(name: "Ways", rows: 3, cols: 3))
        XCTAssertEqual(ways.values[2][2], "6")
        let maze = MatrixAlgorithms.generateMaze(MatrixGridEntry(name: "Maze", rows: 7, cols: 7))
        XCTAssertEqual(maze.rows, 7)
    }
}
