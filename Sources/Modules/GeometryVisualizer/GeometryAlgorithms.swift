import Foundation

public enum GeometryAlgorithms {
    public static func alphabetLabel(for index: Int) -> String {
        var n = index
        var out = ""
        repeat {
            let scalar = UnicodeScalar(65 + (n % 26))!
            out = String(Character(scalar)) + out
            n = n / 26 - 1
        } while n >= 0
        return out
    }

    public static func parseRawInput(_ raw: String) -> (points: [GeoPoint], segments: [GeoSegment], circles: [GeoCircle]) {
        let lines = raw
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !$0.hasPrefix("//") }

        var pts: [GeoPoint] = []
        var segs: [GeoSegment] = []
        var circles: [GeoCircle] = []

        func addOrGetPoint(x: Double, y: Double, preferredLabel: String? = nil) -> GeoPoint {
            if let existing = pts.first(where: { abs($0.x - x) < 1e-6 && abs($0.y - y) < 1e-6 }) {
                return existing
            }
            let pt = GeoPoint(x: x, y: y, label: preferredLabel ?? alphabetLabel(for: pts.count))
            pts.append(pt)
            return pt
        }

        for (lineIdx, line) in lines.enumerated() {
            let toks = line.split { $0.isWhitespace || $0 == "," }.map(String.init)
            if lineIdx == 0 && toks.count == 1 && Int(toks[0]) != nil && lines.count > 1 {
                continue // Optional N count header
            }
            if toks.count >= 4 && (toks[0].lowercased() == "c" || toks[0].lowercased() == "circle"),
               let cx = Double(toks[1]), let cy = Double(toks[2]), let r = Double(toks[3]), r > 0 {
                circles.append(GeoCircle(cx: cx, cy: cy, r: r))
            } else if toks.count == 4,
                      let x1 = Double(toks[0]), let y1 = Double(toks[1]),
                      let x2 = Double(toks[2]), let y2 = Double(toks[3]) {
                let p1 = addOrGetPoint(x: x1, y: y1)
                let p2 = addOrGetPoint(x: x2, y: y2)
                segs.append(GeoSegment(p1: p1, p2: p2))
            } else if toks.count == 3,
                      let cx = Double(toks[0]), let cy = Double(toks[1]), let r = Double(toks[2]), r > 0 {
                circles.append(GeoCircle(cx: cx, cy: cy, r: r))
            } else if toks.count >= 2, let x = Double(toks[0]), let y = Double(toks[1]) {
                let lbl = (toks.count >= 3 && Double(toks[2]) == nil) ? toks[2] : nil
                _ = addOrGetPoint(x: x, y: y, preferredLabel: lbl)
            }
        }
        return (pts, segs, circles)
    }

    public static func generateShape(
        _ kind: GeoShapeKind,
        cx: Double,
        cy: Double,
        size: Double,
        snapInteger: Bool,
        startLabelIndex: Int,
        colorHex: String
    ) -> (points: [GeoPoint], segments: [GeoSegment]) {
        let s = max(1.0, abs(size))
        func snap(_ v: Double) -> Double {
            snapInteger ? v.rounded() : (v * 100).rounded() / 100
        }

        let coords: [(Double, Double)]
        switch kind {
        case .triangle:
            let r = s
            coords = (0..<3).map { i in
                let ang = Double.pi * 0.5 + Double(i) * (2.0 * Double.pi / 3.0)
                return (snap(cx + r * cos(ang)), snap(cy + r * sin(ang)))
            }
        case .rightTriangle:
            let half = (s * 0.5).rounded()
            let sx = snap(cx - half), sy = snap(cy - half)
            coords = [(sx, sy), (snap(sx + s), sy), (sx, snap(sy + s))]
        case .square:
            let half = s * 0.5
            coords = [
                (snap(cx - half), snap(cy - half)),
                (snap(cx + half), snap(cy - half)),
                (snap(cx + half), snap(cy + half)),
                (snap(cx - half), snap(cy + half))
            ]
        case .rectangle:
            let hw = max(1.0, s), hh = max(1.0, s * 0.6)
            coords = [
                (snap(cx - hw), snap(cy - hh)),
                (snap(cx + hw), snap(cy - hh)),
                (snap(cx + hw), snap(cy + hh)),
                (snap(cx - hw), snap(cy + hh))
            ]
        case .pentagon:
            coords = (0..<5).map { i in
                let ang = Double.pi * 0.5 + Double(i) * (2.0 * Double.pi / 5.0)
                return (snap(cx + s * cos(ang)), snap(cy + s * sin(ang)))
            }
        case .hexagon:
            coords = (0..<6).map { i in
                let ang = Double(i) * (2.0 * Double.pi / 6.0)
                return (snap(cx + s * cos(ang)), snap(cy + s * sin(ang)))
            }
        case .octagon:
            coords = (0..<8).map { i in
                let ang = Double.pi / 8.0 + Double(i) * (2.0 * Double.pi / 8.0)
                return (snap(cx + s * cos(ang)), snap(cy + s * sin(ang)))
            }
        }

        let pts = coords.enumerated().map { idx, xy in
            GeoPoint(x: xy.0, y: xy.1, label: alphabetLabel(for: startLabelIndex + idx), colorHex: colorHex)
        }
        var segs: [GeoSegment] = []
        for i in pts.indices {
            let j = (i + 1) % pts.count
            segs.append(GeoSegment(p1: pts[i], p2: pts[j], colorHex: colorHex))
        }
        return (pts, segs)
    }

    public static func serializeInput(points: [GeoPoint], segments: [GeoSegment], circles: [GeoCircle]) -> String {
        var lines: [String] = []
        for p in points { lines.append("\(formatNum(p.x)) \(formatNum(p.y))") }
        for s in segments { lines.append("\(formatNum(s.p1.x)) \(formatNum(s.p1.y)) \(formatNum(s.p2.x)) \(formatNum(s.p2.y))") }
        for c in circles { lines.append("c \(formatNum(c.cx)) \(formatNum(c.cy)) \(formatNum(c.r))") }
        return lines.joined(separator: "\n")
    }

    public static func exportCppPoints(_ points: [GeoPoint]) -> String {
        var lines = ["struct Point { double x, y; };", "vector<Point> pts = {"]
        for p in points {
            lines.append("    {\(formatNum(p.x)), \(formatNum(p.y))}, // \(p.label)")
        }
        lines.append("};")
        return lines.joined(separator: "\n")
    }

    public static func formatNum(_ v: Double) -> String {
        CPNumberFormat.format(v, precision: "%.3g")
    }

    // MARK: - Polygon Metrics & Pick's Theorem

    private static func gcdInt(_ a: Int, _ b: Int) -> Int {
        var x = abs(a), y = abs(b)
        while y != 0 {
            let t = x % y
            x = y
            y = t
        }
        return x
    }

    public static func calcPolygonMetrics(_ pts: [GeoPoint], isMatrixYDown: Bool = false) -> PolygonMetrics {
        let n = pts.count
        guard n >= 3 else {
            return PolygonMetrics(area: 0, perimeter: 0, boundaryLattice: 0, interiorLattice: 0, orientation: "Collinear")
        }
        var signedArea2 = 0.0
        var perimeter = 0.0
        var boundary = 0
        for i in 0..<n {
            let j = (i + 1) % n
            signedArea2 += pts[i].x * pts[j].y - pts[j].x * pts[i].y
            perimeter += hypot(pts[j].x - pts[i].x, pts[j].y - pts[i].y)
            let dx = abs(pts[j].x - pts[i].x).rounded()
            let dy = abs(pts[j].y - pts[i].y).rounded()
            if dx < 1e15 && dy < 1e15 {
                boundary += gcdInt(Int(dx), Int(dy))
            }
        }
        let area = abs(signedArea2) * 0.5
        let orientation: String
        if abs(signedArea2) < 1e-9 {
            orientation = "Collinear"
        } else if signedArea2 > 0 {
            orientation = isMatrixYDown ? "CW" : "CCW"
        } else {
            orientation = isMatrixYDown ? "CCW" : "CW"
        }
        let interior = area - Double(boundary) * 0.5 + 1.0
        return PolygonMetrics(area: area, perimeter: perimeter, boundaryLattice: boundary, interiorLattice: interior, orientation: orientation)
    }

    public struct DistanceMetricStats: Sendable {
        public var minManhattan: Double
        public var maxManhattan: Double
        public var sumManhattan: Double
        public var minChebyshev: Double
        public var maxChebyshev: Double
        public var sumChebyshev: Double
    }

    /// Computes exact pairwise min, max, and sum of Manhattan (L1) and Chebyshev (L∞) distances across all pairs i < j.
    public static func computeDistanceStats(_ pts: [GeoPoint]) -> DistanceMetricStats? {
        let n = pts.count
        guard n >= 2 else { return nil }

        func sum1D(_ values: [Double]) -> Double {
            let sorted = values.sorted()
            var total = 0.0
            for i in 0..<sorted.count {
                total += sorted[i] * Double(2 * i - sorted.count + 1)
            }
            return total
        }

        let xs = pts.map(\.x)
        let ys = pts.map(\.y)
        let us = pts.map { $0.x + $0.y }
        let vs = pts.map { $0.x - $0.y }

        let sumMan = sum1D(xs) + sum1D(ys)
        let sumCheb = (sum1D(us) + sum1D(vs)) * 0.5

        let maxMan = max((us.max() ?? 0) - (us.min() ?? 0), (vs.max() ?? 0) - (vs.min() ?? 0))
        let maxCheb = max((xs.max() ?? 0) - (xs.min() ?? 0), (ys.max() ?? 0) - (ys.min() ?? 0))

        let sortedX = pts.sorted { $0.x != $1.x ? $0.x < $1.x : $0.y < $1.y }
        var minMan = Double.infinity
        var minCheb = Double.infinity
        for i in 0..<n {
            for j in (i + 1)..<n {
                let dx = sortedX[j].x - sortedX[i].x
                if dx >= minMan && dx >= minCheb { break }
                let dy = abs(sortedX[j].y - sortedX[i].y)
                minMan = min(minMan, dx + dy)
                minCheb = min(minCheb, max(dx, dy))
            }
        }

        return DistanceMetricStats(
            minManhattan: minMan.isFinite ? minMan : 0,
            maxManhattan: maxMan,
            sumManhattan: sumMan,
            minChebyshev: minCheb.isFinite ? minCheb : 0,
            maxChebyshev: maxCheb,
            sumChebyshev: sumCheb
        )
    }

    /// Computes exact pairwise sums of Manhattan (L1) and Chebyshev (L∞) distances across all pairs i < j in O(n log n).
    public static func computePairwiseDistanceSums(_ pts: [GeoPoint]) -> (manhattan: Double, chebyshev: Double) {
        guard let stats = computeDistanceStats(pts) else { return (0, 0) }
        return (stats.sumManhattan, stats.sumChebyshev)
    }

    // MARK: - Andrew's Monotone Chain Convex Hull

    private static func cross(_ o: GeoPoint, _ a: GeoPoint, _ b: GeoPoint) -> Double {
        (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)
    }

    public static func computeConvexHull(_ points: [GeoPoint], includeCollinear: Bool = false) -> (hull: [GeoPoint], summary: GeoResultSummary)? {
        let rawSorted = points.sorted { $0.x != $1.x ? $0.x < $1.x : $0.y < $1.y }
        var sorted: [GeoPoint] = []
        for p in rawSorted {
            if let last = sorted.last, abs(last.x - p.x) < 1e-9 && abs(last.y - p.y) < 1e-9 {
                continue
            }
            sorted.append(p)
        }
        guard sorted.count >= 3 else { return nil }
        var lower: [GeoPoint] = []
        for p in sorted {
            while lower.count >= 2 {
                let cr = cross(lower[lower.count - 2], lower[lower.count - 1], p)
                if includeCollinear ? cr < -1e-9 : cr <= 1e-9 { lower.removeLast() } else { break }
            }
            lower.append(p)
        }

        let hull: [GeoPoint]
        if includeCollinear && lower.count == sorted.count && abs(cross(sorted[0], sorted[1], sorted[sorted.count - 1])) < 1e-9 {
            hull = lower
        } else {
            var upper: [GeoPoint] = []
            for p in sorted.reversed() {
                while upper.count >= 2 {
                    let cr = cross(upper[upper.count - 2], upper[upper.count - 1], p)
                    if includeCollinear ? cr < -1e-9 : cr <= 1e-9 { upper.removeLast() } else { break }
                }
                upper.append(p)
            }
            lower.removeLast()
            upper.removeLast()
            hull = lower + upper
        }

        var perim = 0.0, area2 = 0.0, maxDiam = 0.0
        for i in hull.indices {
            let j = (i + 1) % hull.count
            perim += hypot(hull[j].x - hull[i].x, hull[j].y - hull[i].y)
            area2 += hull[i].x * hull[j].y - hull[j].x * hull[i].y
            for k in (i + 1)..<hull.count {
                maxDiam = max(maxDiam, hypot(hull[k].x - hull[i].x, hull[k].y - hull[i].y))
            }
        }
        let summary = GeoResultSummary(
            title: includeCollinear ? "Convex Hull (Collinear)" : "Convex Hull (Strict)",
            lines: [
                "Vertices (\(hull.count)): \(hull.map(\.label).joined(separator: " → "))",
                String(format: "Area: %.3f | Perim: %.3f | Diam: %.3f", abs(area2) * 0.5, perim, maxDiam)
            ]
        )
        return (hull, summary)
    }

    // MARK: - Closest Pair (L1 / L2 / Linf)

    public static func computeClosestPair(_ points: [GeoPoint]) -> (pair: (GeoPoint, GeoPoint), summary: GeoResultSummary)? {
        guard points.count >= 2 else { return nil }
        var bestD = Double.infinity
        var bestPair = (points[0], points[1])
        for i in points.indices {
            for j in (i + 1)..<points.count {
                let d = hypot(points[i].x - points[j].x, points[i].y - points[j].y)
                if d < bestD {
                    bestD = d
                    bestPair = (points[i], points[j])
                }
            }
        }
        let l1 = abs(bestPair.0.x - bestPair.1.x) + abs(bestPair.0.y - bestPair.1.y)
        let linf = max(abs(bestPair.0.x - bestPair.1.x), abs(bestPair.0.y - bestPair.1.y))
        let summary = GeoResultSummary(
            title: "Closest Pair",
            lines: [
                "\(bestPair.0.label)(\(formatNum(bestPair.0.x)),\(formatNum(bestPair.0.y))) — \(bestPair.1.label)(\(formatNum(bestPair.1.x)),\(formatNum(bestPair.1.y)))",
                String(format: "L₂: %.4f | L₁: %@ | L∞: %@", bestD, formatNum(l1), formatNum(linf))
            ]
        )
        return (bestPair, summary)
    }

    // MARK: - Welzl's Minimum Enclosing Circle

    public static func computeMinEnclosingCircle(_ points: [GeoPoint]) -> (circle: GeoCircle, summary: GeoResultSummary)? {
        guard !points.isEmpty else { return nil }
        let pts = points.shuffled()
        func dist(_ a: GeoPoint, _ b: GeoPoint) -> Double { hypot(a.x - b.x, a.y - b.y) }
        func inCircle(_ c: GeoCircle, _ p: GeoPoint) -> Bool { hypot(c.cx - p.x, c.cy - p.y) <= c.r + 1e-7 }
        func circle2(_ a: GeoPoint, _ b: GeoPoint) -> GeoCircle {
            GeoCircle(cx: (a.x + b.x) * 0.5, cy: (a.y + b.y) * 0.5, r: dist(a, b) * 0.5)
        }
        func circle3(_ a: GeoPoint, _ b: GeoPoint, _ c: GeoPoint) -> GeoCircle {
            let d = 2.0 * (a.x * (b.y - c.y) + b.x * (c.y - a.y) + c.x * (a.y - b.y))
            if abs(d) < 1e-9 {
                let cands = [circle2(a, b), circle2(b, c), circle2(a, c)].sorted { $0.r > $1.r }
                return cands.first(where: { inCircle($0, a) && inCircle($0, b) && inCircle($0, c) }) ?? cands[0]
            }
            let a2 = a.x * a.x + a.y * a.y
            let b2 = b.x * b.x + b.y * b.y
            let c2 = c.x * c.x + c.y * c.y
            let ux = (a2 * (b.y - c.y) + b2 * (c.y - a.y) + c2 * (a.y - b.y)) / d
            let uy = (a2 * (c.x - b.x) + b2 * (a.x - c.x) + c2 * (b.x - a.x)) / d
            return GeoCircle(cx: ux, cy: uy, r: hypot(ux - a.x, uy - a.y))
        }

        var c = GeoCircle(cx: pts[0].x, cy: pts[0].y, r: 0)
        for i in 1..<pts.count {
            if !inCircle(c, pts[i]) {
                c = GeoCircle(cx: pts[i].x, cy: pts[i].y, r: 0)
                for j in 0..<i {
                    if !inCircle(c, pts[j]) {
                        c = circle2(pts[i], pts[j])
                        for k in 0..<j {
                            if !inCircle(c, pts[k]) {
                                c = circle3(pts[i], pts[j], pts[k])
                            }
                        }
                    }
                }
            }
        }
        let summary = GeoResultSummary(
            title: "Minimum Enclosing Circle (Welzl)",
            lines: [
                String(format: "Center: (%.3f, %.3f)", c.cx, c.cy),
                String(format: "Radius R = %.4f | Area = %.3f", c.r, Double.pi * c.r * c.r)
            ]
        )
        return (c, summary)
    }

    // MARK: - Segment Intersections

    public static func computeSegmentIntersections(
        segments: [GeoSegment],
        polygonPoints: [GeoPoint],
        closePolygon: Bool
    ) -> (hits: [GeoIntersectionHit], summary: GeoResultSummary) {
        var allSegs = segments
        if closePolygon && polygonPoints.count >= 3 {
            for i in polygonPoints.indices {
                let p1 = polygonPoints[i]
                let p2 = polygonPoints[(i + 1) % polygonPoints.count]
                allSegs.append(GeoSegment(p1: p1, p2: p2))
            }
        }

        func cross2(_ ax: Double, _ ay: Double, _ bx: Double, _ by: Double) -> Double { ax * by - ay * bx }
        func onSeg(_ px: Double, _ py: Double, _ qx: Double, _ qy: Double, _ rx: Double, _ ry: Double) -> Bool {
            rx >= min(px, qx) - 1e-9 && rx <= max(px, qx) + 1e-9 &&
            ry >= min(py, qy) - 1e-9 && ry <= max(py, qy) + 1e-9
        }

        var hits: [GeoIntersectionHit] = []
        for i in allSegs.indices {
            for j in (i + 1)..<allSegs.count {
                let A = allSegs[i].p1, B = allSegs[i].p2
                let C = allSegs[j].p1, D = allSegs[j].p2
                if A.id == C.id || A.id == D.id || B.id == C.id || B.id == D.id { continue }
                let rx = B.x - A.x, ry = B.y - A.y
                let sx = D.x - C.x, sy = D.y - C.y
                let denom = cross2(rx, ry, sx, sy)
                let qpx = C.x - A.x, qpy = C.y - A.y
                if abs(denom) > 1e-9 {
                    let t = cross2(qpx, qpy, sx, sy) / denom
                    let u = cross2(qpx, qpy, rx, ry) / denom
                    if t >= -1e-9 && t <= 1 + 1e-9 && u >= -1e-9 && u <= 1 + 1e-9 {
                        hits.append(GeoIntersectionHit(x: A.x + t * rx, y: A.y + t * ry, pairLabel: "\(A.label)\(B.label) ∩ \(C.label)\(D.label)"))
                    }
                } else if abs(cross2(qpx, qpy, rx, ry)) < 1e-9 {
                    let candidates = [C, D].filter { onSeg(A.x, A.y, B.x, B.y, $0.x, $0.y) }
                        + [A, B].filter { onSeg(C.x, C.y, D.x, D.y, $0.x, $0.y) }
                    for pt in candidates {
                        let duplicate = hits.contains { abs($0.x - pt.x) < 1e-6 && abs($0.y - pt.y) < 1e-6 }
                        if !duplicate {
                            hits.append(GeoIntersectionHit(x: pt.x, y: pt.y, pairLabel: "\(A.label)\(B.label) ∩ \(C.label)\(D.label)"))
                        }
                    }
                }
            }
        }
        let lines = hits.isEmpty
            ? ["No non-vertex crossings found"]
            : hits.prefix(4).map { String(format: "(%.2f, %.2f) [%@]", $0.x, $0.y, $0.pairLabel) }
        return (hits, GeoResultSummary(title: "Segment Intersections (\(hits.count))", lines: lines))
    }

    // MARK: - Point-in-Polygon

    public static func computePointInPolygon(query: GeoPoint, polygon: [GeoPoint]) -> (result: GeoPointInPolygonResult, summary: GeoResultSummary)? {
        guard polygon.count >= 3 else { return nil }
        var onBoundary = false
        var inside = false
        let n = polygon.count
        var j = n - 1
        for i in 0..<n {
            let a = polygon[j], b = polygon[i]
            let d2 = InkGeometry.distSqToSegment(px: query.x, py: query.y, ax: a.x, ay: a.y, bx: b.x, by: b.y)
            if d2 < 1e-12 {
                onBoundary = true
                break
            }
            if ((a.y > query.y) != (b.y > query.y)) &&
                (query.x < (b.x - a.x) * (query.y - a.y) / (b.y - a.y) + a.x) {
                inside.toggle()
            }
            j = i
        }
        let status = onBoundary ? "ON BOUNDARY" : (inside ? "INSIDE" : "OUTSIDE")
        let summary = GeoResultSummary(
            title: "Point-in-Polygon",
            lines: ["Query Q(\(formatNum(query.x)), \(formatNum(query.y))) vs \(n)-gon → \(status)"]
        )
        return (GeoPointInPolygonResult(query: query, status: status), summary)
    }

    // MARK: - Polar Angle Sort

    public static func polarSort(_ points: [GeoPoint], pivot: GeoPoint) -> (sorted: [GeoPoint], summary: GeoResultSummary) {
        func half(_ p: GeoPoint) -> Int {
            let dx = p.x - pivot.x, dy = p.y - pivot.y
            return (dy > 0 || (dy == 0 && dx >= 0)) ? 0 : 1
        }
        func crossP(_ a: GeoPoint, _ b: GeoPoint) -> Double {
            (a.x - pivot.x) * (b.y - pivot.y) - (a.y - pivot.y) * (b.x - pivot.x)
        }
        func d2(_ p: GeoPoint) -> Double {
            let dx = p.x - pivot.x, dy = p.y - pivot.y
            return dx * dx + dy * dy
        }
        var sorted = points.sorted { a, b in
            let ha = half(a), hb = half(b)
            if ha != hb { return ha < hb }
            let cr = crossP(a, b)
            if abs(cr) > 1e-9 { return cr > 0 }
            return d2(a) < d2(b)
        }
        for i in sorted.indices { sorted[i].polarIdx = i + 1 }
        let summary = GeoResultSummary(
            title: "Polar Angle Sort (CCW)",
            lines: [
                "Pivot: (\(formatNum(pivot.x)), \(formatNum(pivot.y)))",
                "Order: \(sorted.enumerated().map { "\($0.offset + 1):\($0.element.label)" }.joined(separator: " → "))"
            ]
        )
        return (sorted, summary)
    }
}
