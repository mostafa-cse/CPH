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
        XCTAssertEqual(pref.values[2][2], "7")
        let diff = MatrixAlgorithms.computeDiffOverlay(entry)
        XCTAssertEqual(diff.values[0][0], "1")
        let kadane = MatrixAlgorithms.runKadane2D(entry)
        XCTAssertTrue(kadane.overlay.summaryText.contains("10"))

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
    }
}
