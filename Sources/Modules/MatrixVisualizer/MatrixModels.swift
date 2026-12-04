import Foundation

public struct GridCoord: Codable, Hashable, Sendable {
    public var r: Int
    public var c: Int

    public init(_ r: Int, _ c: Int) {
        self.r = r
        self.c = c
    }
}

public struct MatrixCell: Codable, Hashable, Sendable {
    public var val: String
    public var colorHex: String?
    public var isWall: Bool

    public init(val: String = "0", colorHex: String? = nil, isWall: Bool = false) {
        self.val = val
        self.colorHex = colorHex
        self.isWall = isWall
    }
}

public enum MatrixSelectionMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case rect, cell, row, col, diag, antidiag
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .rect: return "Rect"
        case .cell: return "Cell"
        case .row: return "Row"
        case .col: return "Col"
        case .diag: return "Diag"
        case .antidiag: return "Anti"
        }
    }
}

public enum MatrixInputMode: String, CaseIterable, Codable, Sendable {
    case auto, matrix
}

public enum MatrixDirMode: Int, CaseIterable, Codable, Sendable {
    case four = 4
    case eight = 8
}

public enum MatrixBoardKind: String, Codable, Sendable {
    case grid
    case chess
}

public enum MatrixOverlayKind: String, CaseIterable, Sendable {
    case none
    case prefixSum
    case diffArray
    case kadane
    case slidingWindow
    case bfs
    case dijkstra
    case components
    case dpMinPath
    case dpWays
    case spiral
    case rings
}

public struct MatrixAlgoOverlay: Sendable {
    public var kind: MatrixOverlayKind
    public var values: [[String?]]
    public var cellColors: [[String?]]?
    public var path: [GridCoord]
    public var summaryText: String

    public init(
        kind: MatrixOverlayKind,
        values: [[String?]] = [],
        cellColors: [[String?]]? = nil,
        path: [GridCoord] = [],
        summaryText: String = ""
    ) {
        self.kind = kind
        self.values = values
        self.cellColors = cellColors
        self.path = path
        self.summaryText = summaryText
    }
}

public struct SubmatrixStats: Sendable {
    public var rangeText: String
    public var area: Int
    public var sumText: String
    public var minText: String
    public var maxText: String
    public var avgText: String
    public var xorText: String
    public var gcdText: String

    public static let empty = SubmatrixStats(
        rangeText: "None selected",
        area: 0,
        sumText: "0",
        minText: "-",
        maxText: "-",
        avgText: "-",
        xorText: "-",
        gcdText: "-"
    )
}

public struct MatrixGridEntry: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var kind: MatrixBoardKind
    public var rows: Int
    public var cols: Int
    public var offsetX: Double
    public var offsetY: Double
    public var cells: [[MatrixCell]]
    public var startCells: [GridCoord]
    public var endCell: GridCoord?
    public var inputText: String

    public init(
        id: UUID = UUID(),
        name: String,
        kind: MatrixBoardKind = .grid,
        rows: Int = 10,
        cols: Int = 10,
        offsetX: Double = 0,
        offsetY: Double = 0,
        cells: [[MatrixCell]]? = nil,
        startCells: [GridCoord] = [],
        endCell: GridCoord? = nil,
        inputText: String = ""
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.rows = max(1, min(100, rows))
        self.cols = max(1, min(100, cols))
        self.offsetX = offsetX
        self.offsetY = offsetY
        self.cells = cells ?? Array(
            repeating: Array(repeating: MatrixCell(val: kind == .chess ? "." : "0"), count: self.cols),
            count: self.rows
        )
        self.startCells = startCells
        self.endCell = endCell
        self.inputText = inputText
    }
}

public struct MatrixCanvasNote: Identifiable, Codable, Hashable, Sendable {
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
