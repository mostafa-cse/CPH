import XCTest
@testable import CPH

final class GeometryEngineTests: XCTestCase {
    func testConvexHullAndPicksTheoremAndDuplicates() {
        let square = [
            GeoPoint(x: 0, y: 0, label: "A"),
            GeoPoint(x: 0, y: 0, label: "A2"),
            GeoPoint(x: 4, y: 0, label: "B"),
            GeoPoint(x: 4, y: 4, label: "C"),
            GeoPoint(x: 0, y: 4, label: "D"),
            GeoPoint(x: 2, y: 2, label: "E")
        ]
        let hull = GeometryAlgorithms.computeConvexHull(square, includeCollinear: false)
        XCTAssertEqual(hull?.hull.count, 4)

        let cleanSquare = [square[0], square[2], square[3], square[4]]
        let metrics = GeometryAlgorithms.calcPolygonMetrics(cleanSquare)
        XCTAssertEqual(metrics.area, 16.0, accuracy: 1e-6)
        XCTAssertEqual(metrics.boundaryLattice, 16)
        XCTAssertEqual(metrics.interiorLattice, 9.0, accuracy: 1e-6)
        XCTAssertEqual(metrics.orientation, "CCW")
    }

    func testClosestPairPointInPolygonAndPolarSort() {
        let pts = [
            GeoPoint(x: 1, y: 0, label: "A"),
            GeoPoint(x: 0, y: 1, label: "B"),
            GeoPoint(x: -1, y: 0, label: "C"),
            GeoPoint(x: 0, y: -1, label: "D")
        ]
        let cp = GeometryAlgorithms.computeClosestPair(pts)
        XCTAssertNotNil(cp)
        XCTAssertTrue(cp!.summary.lines[1].contains("1.414"))

        let pipInside = GeometryAlgorithms.computePointInPolygon(query: GeoPoint(x: 0, y: 0, label: "Q"), polygon: pts)
        XCTAssertEqual(pipInside?.result.status, "INSIDE")
        let pipBoundary = GeometryAlgorithms.computePointInPolygon(query: GeoPoint(x: 0.5, y: 0.5, label: "Q"), polygon: pts)
        XCTAssertEqual(pipBoundary?.result.status, "ON BOUNDARY")
        let pipOut = GeometryAlgorithms.computePointInPolygon(query: GeoPoint(x: 5, y: 5, label: "Q"), polygon: pts)
        XCTAssertEqual(pipOut?.result.status, "OUTSIDE")

        let sorted = GeometryAlgorithms.polarSort(pts.reversed(), pivot: GeoPoint(x: 0, y: 0, label: "O"))
        XCTAssertEqual(sorted.sorted.map(\.label), ["A", "B", "C", "D"])
    }

    func testMinEnclosingCircleIntersectionsAndParsing() {
        let parsed = GeometryAlgorithms.parseRawInput("0 0\n2 2\n0 0 2 2\nc 1 1 3")
        XCTAssertEqual(parsed.points.count, 2)
        XCTAssertEqual(parsed.segments.count, 1)
        XCTAssertEqual(parsed.circles.count, 1)

        let pts = [
            GeoPoint(x: -1, y: 0, label: "A"),
            GeoPoint(x: 1, y: 0, label: "B"),
            GeoPoint(x: 0, y: 1, label: "C")
        ]
        let mec = GeometryAlgorithms.computeMinEnclosingCircle(pts)
        XCTAssertNotNil(mec)
        XCTAssertEqual(mec!.circle.r, 1.0, accuracy: 1e-5)

        let s1 = GeoSegment(p1: GeoPoint(x: 0, y: 0, label: "A"), p2: GeoPoint(x: 2, y: 2, label: "B"))
        let s2 = GeoSegment(p1: GeoPoint(x: 0, y: 2, label: "C"), p2: GeoPoint(x: 2, y: 0, label: "D"))
        let res = GeometryAlgorithms.computeSegmentIntersections(segments: [s1, s2], polygonPoints: [], closePolygon: false)
        XCTAssertEqual(res.hits.count, 1)
        XCTAssertEqual(res.hits[0].x, 1.0, accuracy: 1e-5)
        XCTAssertEqual(res.hits[0].y, 1.0, accuracy: 1e-5)

        // Nested collinear overlapping segments: AB inside CD
        let inner = GeoSegment(p1: GeoPoint(x: 1, y: 0, label: "A"), p2: GeoPoint(x: 2, y: 0, label: "B"))
        let outer = GeoSegment(p1: GeoPoint(x: 0, y: 0, label: "C"), p2: GeoPoint(x: 4, y: 0, label: "D"))
        let overlap = GeometryAlgorithms.computeSegmentIntersections(segments: [inner, outer], polygonPoints: [], closePolygon: false)
        XCTAssertEqual(overlap.hits.count, 2)

        // Geometrical shapes generator & canvas notes
        let sq = GeometryAlgorithms.generateShape(.square, cx: 0, cy: 0, size: 4, snapInteger: true, startLabelIndex: 0, colorHex: "#38BDF8")
        XCTAssertEqual(sq.points.count, 4)
        XCTAssertEqual(sq.segments.count, 4)
        let sqMetrics = GeometryAlgorithms.calcPolygonMetrics(sq.points)
        XCTAssertEqual(sqMetrics.area, 16.0, accuracy: 1e-6)

        let hex = GeometryAlgorithms.generateShape(.hexagon, cx: 2, cy: 2, size: 5, snapInteger: false, startLabelIndex: 4, colorHex: "#10B981")
        XCTAssertEqual(hex.points.count, 6)
        XCTAssertEqual(hex.segments.count, 6)

        let segParse = GeometryAlgorithms.parseRawInput("0 0 4 0\n4 0 4 3\n4 3 0 0")
        XCTAssertEqual(segParse.points.count, 3)
        XCTAssertEqual(segParse.segments.count, 3)

        let gNote = GeoCanvasNote(title: "Hull", text: "Andrew monotone", fontSize: 16)
        XCTAssertEqual(gNote.title, "Hull")
    }

    func testGeometryStoreShapesSelectionColorsAndEdgeCases() {
        let store = GeometryStore()
        store.clearAll()
        XCTAssertTrue(store.points.isEmpty)
        XCTAssertTrue(store.segments.isEmpty)
        XCTAssertTrue(store.circles.isEmpty)

        // Every GeoShapeKind generates closed valid vertices and segments
        let expectedSides: [(GeoShapeKind, Int)] = [
            (.triangle, 3),
            (.rightTriangle, 3),
            (.square, 4),
            (.rectangle, 4),
            (.pentagon, 5),
            (.hexagon, 6),
            (.octagon, 8)
        ]
        for (kind, count) in expectedSides {
            store.clearAll()
            store.snapInteger = false
            store.addShape(kind, cx: 0, cy: 0, size: 4)
            XCTAssertEqual(store.points.count, count)
            XCTAssertEqual(store.segments.count, count)
            XCTAssertEqual(store.selectedPointIDsOrdered.count, count)
            let metrics = GeometryAlgorithms.calcPolygonMetrics(store.points)
            XCTAssertTrue(metrics.area > 1.0)
        }

        // Point + Segment + Circle CRUD, movePoint sync, recolor, clearAllColors, undo/redo
        store.clearAll()
        store.snapInteger = true
        let p1 = store.addPoint(x: 0.2, y: 0.4)
        let p2 = store.addPoint(x: 3.9, y: 0.1)
        XCTAssertEqual(p1.x, 0)
        XCTAssertEqual(p2.x, 4)
        let seg = store.addSegment(between: p1, and: p2)
        XCTAssertNotNil(seg)
        store.movePoint(id: p2.id, toX: 5.1, y: 2.2)
        XCTAssertEqual(store.segments.first?.p2.x, 5)
        XCTAssertEqual(store.segments.first?.p2.y, 2)

        let cir = store.addCircle(cx: 2, cy: 2, r: 3, alsoAddCenter: true)
        XCTAssertEqual(store.selectedCircleID, cir.id)
        store.applyColorToSelection("#F43F5E")
        XCTAssertEqual(store.circles.first?.colorHex, "#F43F5E")
        store.clearAllColors()
        XCTAssertEqual(store.circles.first?.colorHex, "#38BDF8")

        store.selectedPointIDsOrdered = [p1.id]
        store.selectedCircleID = nil
        store.deleteSelection()
        XCTAssertTrue(store.segments.isEmpty)
        XCTAssertTrue(store.canUndo)
        store.undo()
        XCTAssertEqual(store.segments.count, 1)
        XCTAssertTrue(store.canRedo)
        store.redo()
        XCTAssertTrue(store.segments.isEmpty)

        // Y-Down orientation flip & edge cases (< 2 points closest pair, concave L-shape PIP)
        let sq = [
            GeoPoint(x: 0, y: 0, label: "A"),
            GeoPoint(x: 4, y: 0, label: "B"),
            GeoPoint(x: 4, y: 4, label: "C"),
            GeoPoint(x: 0, y: 4, label: "D")
        ]
        XCTAssertEqual(GeometryAlgorithms.calcPolygonMetrics(sq, isMatrixYDown: false).orientation, "CCW")
        XCTAssertEqual(GeometryAlgorithms.calcPolygonMetrics(sq, isMatrixYDown: true).orientation, "CW")
        XCTAssertNil(GeometryAlgorithms.computeClosestPair([sq[0]]))

        let lShape = [
            GeoPoint(x: 0, y: 0, label: "A"),
            GeoPoint(x: 4, y: 0, label: "B"),
            GeoPoint(x: 4, y: 2, label: "C"),
            GeoPoint(x: 2, y: 2, label: "D"),
            GeoPoint(x: 2, y: 4, label: "E"),
            GeoPoint(x: 0, y: 4, label: "F")
        ]
        XCTAssertEqual(GeometryAlgorithms.computePointInPolygon(query: GeoPoint(x: 3, y: 3, label: "Q"), polygon: lShape)?.result.status, "OUTSIDE")
        XCTAssertEqual(GeometryAlgorithms.computePointInPolygon(query: GeoPoint(x: 1, y: 3, label: "Q"), polygon: lShape)?.result.status, "INSIDE")

        // Pairwise Manhattan & Chebyshev sums
        let distPts = [
            GeoPoint(x: 0, y: 0, label: "A"),
            GeoPoint(x: 1, y: 0, label: "B"),
            GeoPoint(x: 0, y: 2, label: "C")
        ]
        let distSums = GeometryAlgorithms.computePairwiseDistanceSums(distPts)
        XCTAssertEqual(distSums.manhattan, 6.0, accuracy: 1e-6)
        XCTAssertEqual(distSums.chebyshev, 5.0, accuracy: 1e-6)
        let dStats = GeometryAlgorithms.computeDistanceStats(distPts)!
        XCTAssertEqual(dStats.maxManhattan, 3.0, accuracy: 1e-6)
        XCTAssertEqual(dStats.minManhattan, 1.0, accuracy: 1e-6)
        XCTAssertEqual(dStats.sumManhattan, 6.0, accuracy: 1e-6)
        XCTAssertEqual(dStats.maxChebyshev, 2.0, accuracy: 1e-6)
        XCTAssertEqual(dStats.minChebyshev, 1.0, accuracy: 1e-6)
        XCTAssertEqual(dStats.sumChebyshev, 5.0, accuracy: 1e-6)
        XCTAssertNil(GeometryAlgorithms.computeDistanceStats([distPts[0]]))
    }
}
