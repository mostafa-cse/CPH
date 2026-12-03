import Foundation

/// Lightweight geometric shape snapper inspired by Noteful's hold-to-snap gesture:
/// converts freehand strokes into clean lines, circles, ellipses, or rectangles.
public enum ShapeRecognizer {
    private struct DRect {
        let minX: Double, minY: Double, maxX: Double, maxY: Double
        var width: Double { max(1, maxX - minX) }
        var height: Double { max(1, maxY - minY) }
        var midX: Double { (minX + maxX) * 0.5 }
        var midY: Double { (minY + maxY) * 0.5 }
    }

    public static func recognizeAndSnap(points: [InkSamplePoint], stroke: InkStroke) -> InkStroke? {
        guard points.count >= 6 else { return nil }
        guard let first = points.first, let last = points.last else { return nil }

        let totalLen = pathLength(points)
        guard totalLen > 18.0 else { return nil }

        let endToEnd = hypot(last.x - first.x, last.y - first.y)
        let box = boundingBox(points)
        let diag = hypot(box.width, box.height)

        // 1. Check Closed Shape (Circle / Ellipse / Rectangle) when start and end are close.
        if endToEnd <= max(24.0, diag * 0.24), box.width > 16.0, box.height > 16.0 {
            let circularity = fitCircleScore(points, box: box)
            if circularity < 0.16 {
                var out = stroke
                out.points = makeEllipsePoints(in: box, count: 64)
                out.isClosedShape = true
                return out
            }
            let rectScore = fitRectangleScore(points, box: box)
            if rectScore < 0.18 {
                var out = stroke
                out.points = makeRectanglePoints(in: box)
                out.isClosedShape = true
                return out
            }
        }

        // 2. Check Straight Line (with optional 45° axis snap).
        let maxDev = maxPerpendicularDeviation(points, from: first, to: last)
        if endToEnd > 20.0, maxDev <= max(10.0, endToEnd * 0.08) {
            var snapped = [
                InkSamplePoint(x: first.x, y: first.y, force: 0.55),
                InkSamplePoint(x: last.x, y: last.y, force: 0.55)
            ]
            let angle = atan2(last.y - first.y, last.x - first.x)
            let snapStep = Double.pi / 4.0
            let nearest = (angle / snapStep).rounded() * snapStep
            if abs(angle - nearest) < 0.085 {
                snapped[1] = InkSamplePoint(
                    x: first.x + endToEnd * cos(nearest),
                    y: first.y + endToEnd * sin(nearest),
                    force: 0.55
                )
            }
            var out = stroke
            out.points = snapped
            out.isClosedShape = false
            return out
        }

        return nil
    }

    private static func pathLength(_ pts: [InkSamplePoint]) -> Double {
        guard pts.count >= 2 else { return 0 }
        var sum = 0.0
        for i in 0..<(pts.count - 1) {
            sum += hypot(pts[i + 1].x - pts[i].x, pts[i + 1].y - pts[i].y)
        }
        return sum
    }

    private static func boundingBox(_ pts: [InkSamplePoint]) -> DRect {
        var minX = Double.infinity, maxX = -Double.infinity
        var minY = Double.infinity, maxY = -Double.infinity
        for p in pts {
            minX = min(minX, p.x)
            maxX = max(maxX, p.x)
            minY = min(minY, p.y)
            maxY = max(maxY, p.y)
        }
        return DRect(minX: minX, minY: minY, maxX: maxX, maxY: maxY)
    }

    private static func maxPerpendicularDeviation(_ pts: [InkSamplePoint], from a: InkSamplePoint, to b: InkSamplePoint) -> Double {
        let dx = b.x - a.x
        let dy = b.y - a.y
        let len = hypot(dx, dy)
        guard len > 1e-6 else { return 0 }
        var best = 0.0
        for p in pts {
            let d = abs((p.x - a.x) * dy - (p.y - a.y) * dx) / len
            if d > best { best = d }
        }
        return best
    }

    private static func fitCircleScore(_ pts: [InkSamplePoint], box: DRect) -> Double {
        let cx = box.midX
        let cy = box.midY
        let rx = max(1.0, box.width * 0.5)
        let ry = max(1.0, box.height * 0.5)
        var err = 0.0
        for p in pts {
            let nx = (p.x - cx) / rx
            let ny = (p.y - cy) / ry
            err += abs(hypot(nx, ny) - 1.0)
        }
        return err / Double(pts.count)
    }

    private static func fitRectangleScore(_ pts: [InkSamplePoint], box: DRect) -> Double {
        let diag = hypot(box.width, box.height)
        guard diag > 1.0 else { return 1.0 }
        var err = 0.0
        for p in pts {
            let dx = min(abs(p.x - box.minX), abs(p.x - box.maxX))
            let dy = min(abs(p.y - box.minY), abs(p.y - box.maxY))
            err += min(dx, dy) / diag
        }
        return err / Double(pts.count)
    }

    private static func makeEllipsePoints(in box: DRect, count: Int) -> [InkSamplePoint] {
        let aspect = box.width / max(1.0, box.height)
        let isCircle = abs(aspect - 1.0) < 0.16
        let rx = isCircle ? (box.width + box.height) * 0.25 : box.width * 0.5
        let ry = isCircle ? rx : box.height * 0.5
        let cx = box.midX
        let cy = box.midY
        return (0...count).map { i in
            let theta = (Double(i) / Double(count)) * 2.0 * Double.pi
            return InkSamplePoint(x: cx + rx * cos(theta), y: cy + ry * sin(theta), force: 0.55)
        }
    }

    private static func makeRectanglePoints(in box: DRect) -> [InkSamplePoint] {
        [
            InkSamplePoint(x: box.minX, y: box.minY, force: 0.55),
            InkSamplePoint(x: box.maxX, y: box.minY, force: 0.55),
            InkSamplePoint(x: box.maxX, y: box.maxY, force: 0.55),
            InkSamplePoint(x: box.minX, y: box.maxY, force: 0.55),
            InkSamplePoint(x: box.minX, y: box.minY, force: 0.55),
        ]
    }
}
