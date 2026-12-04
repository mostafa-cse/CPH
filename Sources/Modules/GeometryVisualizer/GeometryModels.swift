import Foundation

public struct GeoPoint: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var x: Double
    public var y: Double
    public var label: String
    public var colorHex: String?
    public var polarIdx: Int?

    public init(
        id: UUID = UUID(),
        x: Double,
        y: Double,
        label: String,
        colorHex: String? = nil,
        polarIdx: Int? = nil
    ) {
        self.id = id
        self.x = x
        self.y = y
        self.label = label
        self.colorHex = colorHex
        self.polarIdx = polarIdx
    }
}

public struct GeoSegment: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var p1: GeoPoint
    public var p2: GeoPoint
    public var colorHex: String?

    public init(id: UUID = UUID(), p1: GeoPoint, p2: GeoPoint, colorHex: String? = nil) {
        self.id = id
        self.p1 = p1
        self.p2 = p2
        self.colorHex = colorHex
    }
}

public struct GeoCircle: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var cx: Double
    public var cy: Double
    public var r: Double
    public var colorHex: String?

    public init(id: UUID = UUID(), cx: Double, cy: Double, r: Double, colorHex: String? = nil) {
        self.id = id
        self.cx = cx
        self.cy = cy
        self.r = abs(r)
        self.colorHex = colorHex
    }
}

public enum GeoToolMode: String, CaseIterable, Sendable, Identifiable {
    case select
    case addPoint
    case addSegment
    case drawCircle
    case queryPoint
    case erase

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .select: return "Select"
        case .addPoint: return "+ Point"
        case .addSegment: return "+ Segment"
        case .drawCircle: return "+ Circle"
        case .queryPoint: return "Query Q"
        case .erase: return "Erase"
        }
    }
}

public enum GeoPlaneVariant: String, Sendable {
    case points
    case geometry
}

public struct GeoResultSummary: Sendable, Equatable {
    public var title: String
    public var lines: [String]
}

public struct GeoIntersectionHit: Identifiable, Sendable {
    public let id = UUID()
    public var x: Double
    public var y: Double
    public var pairLabel: String
}

public struct GeoPointInPolygonResult: Sendable {
    public var query: GeoPoint
    public var status: String
}

public struct PolygonMetrics: Sendable {
    public var area: Double
    public var perimeter: Double
    public var boundaryLattice: Int
    public var interiorLattice: Double
    public var orientation: String
}

public enum GeoShapeKind: String, CaseIterable, Sendable, Identifiable {
    case triangle
    case rightTriangle
    case square
    case rectangle
    case pentagon
    case hexagon
    case octagon

    public var id: String { rawValue }
    public var shortTitle: String {
        switch self {
        case .triangle: return "Tri"
        case .rightTriangle: return "Right △"
        case .square: return "Square"
        case .rectangle: return "Rect"
        case .pentagon: return "Penta"
        case .hexagon: return "Hex"
        case .octagon: return "Oct"
        }
    }
}

public struct GeoCanvasNote: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var text: String
    public var fontSize: Double
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
    public var isCollapsed: Bool

    public init(
        id: UUID = UUID(),
        title: String = "Note",
        text: String = "",
        fontSize: Double = 16,
        x: Double = 36,
        y: Double = 28,
        width: Double = 280,
        height: Double = 210,
        isCollapsed: Bool = false
    ) {
        self.id = id
        self.title = title
        self.text = text
        self.fontSize = fontSize
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.isCollapsed = isCollapsed
    }
}
