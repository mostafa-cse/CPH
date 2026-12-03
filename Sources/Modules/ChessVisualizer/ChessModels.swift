import Foundation

public enum ChessPieceKind: String, CaseIterable, Codable, Sendable, Identifiable {
    case knight = "N"
    case queen = "Q"
    case rook = "R"
    case bishop = "B"
    case king = "K"
    case pawn = "P"
    case wall = "#"

    public var id: String { rawValue }

    public var glyph: String {
        switch self {
        case .knight: return "♞"
        case .queen: return "♛"
        case .rook: return "♜"
        case .bishop: return "♝"
        case .king: return "♚"
        case .pawn: return "♟"
        case .wall: return "▪"
        }
    }

    public var title: String {
        switch self {
        case .knight: return "Knight"
        case .queen: return "Queen"
        case .rook: return "Rook"
        case .bishop: return "Bishop"
        case .king: return "King"
        case .pawn: return "Pawn"
        case .wall: return "Wall #"
        }
    }

    public var isMovablePiece: Bool { self != .wall }
}

public enum ChessToolMode: Hashable, Sendable {
    case place(ChessPieceKind)
    case select
    case erase
}

public enum ChessOverlayMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case none
    case attack
    case manhattan
    case chebyshev
    case bipartite

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .none: return "None"
        case .attack: return "Attacked & Safe Map"
        case .manhattan: return "Manhattan Distance"
        case .chebyshev: return "Chebyshev Distance"
        case .bipartite: return "Bipartite Parity ((r+c)%2)"
        }
    }
}

public enum ChessInputMode: String, CaseIterable, Codable, Sendable {
    case auto, board
}

public struct ChessSquare: Codable, Hashable, Sendable {
    public var piece: ChessPieceKind?
    public init(piece: ChessPieceKind? = nil) { self.piece = piece }
}

public struct ChessBoardEntry: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var rows: Int
    public var cols: Int
    public var offsetX: Double
    public var offsetY: Double
    public var squares: [[ChessSquare]]
    public var inputText: String

    public init(
        id: UUID = UUID(),
        name: String = "Board 1",
        rows: Int = 8,
        cols: Int = 8,
        offsetX: Double = 0,
        offsetY: Double = 0,
        squares: [[ChessSquare]]? = nil,
        inputText: String = ""
    ) {
        self.id = id
        self.name = name
        self.rows = max(1, min(30, rows))
        self.cols = max(1, min(30, cols))
        self.offsetX = offsetX
        self.offsetY = offsetY
        self.squares = squares ?? Array(repeating: Array(repeating: ChessSquare(), count: self.cols), count: self.rows)
        self.inputText = inputText
    }
}

public struct ChessBFSResult: Sendable {
    public var piece: ChessPieceKind
    public var distances: [[Int?]]
    public var parents: [[GridCoord?]]
    public var reachableCount: Int
    public var traversableCount: Int
    public var path: [GridCoord]
}

public struct ChessAttackStats: Sendable {
    public var attackedMap: [[Bool]]
    public var pieceCount: Int
    public var wallCount: Int
    public var attackedCount: Int
    public var safeCount: Int
}
