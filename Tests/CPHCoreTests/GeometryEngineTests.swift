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
        XCTAssertEqual(sorted.sorted.map(\.label), ["B", "C", "D", "A"])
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
    }
}
