import Foundation
import SwiftUI

public enum GraphNodeValueType: String, Codable, Sendable {
    case int, char, bool, string
}

public struct GraphNode: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var label: String
    public var nodeType: GraphNodeValueType
    public var index: Int
    public var x: Double
    public var y: Double
    public var colorHex: String
    public var weight: String?
    public var badge: String?

    public init(
        id: String,
        label: String,
        nodeType: GraphNodeValueType = .int,
        index: Int = 0,
        x: Double = 0,
        y: Double = 0,
        colorHex: String = "#3B82F6",
        weight: String? = nil,
        badge: String? = nil
    ) {
        self.id = id
        self.label = label
        self.nodeType = nodeType
        self.index = index
        self.x = x
        self.y = y
        self.colorHex = colorHex
        self.weight = weight
        self.badge = badge
    }
}

public enum GraphEdgeStyle: String, Codable, Sendable {
    case solid, dashed, dotted
}

public struct GraphEdge: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var source: String
    public var target: String
    public var weight: String?
    public var numericWeight: Double?
    public var colorHex: String
    public var directed: Bool
    public var style: GraphEdgeStyle
    public var parallelIndex: Int
    public var parallelTotal: Int

    public init(
        id: String = UUID().uuidString,
        source: String,
        target: String,
        weight: String? = nil,
        numericWeight: Double? = nil,
        colorHex: String = "#64748B",
        directed: Bool = false,
        style: GraphEdgeStyle = .solid,
        parallelIndex: Int = 0,
        parallelTotal: Int = 1
    ) {
        self.id = id
        self.source = source
        self.target = target
        self.weight = weight
        self.numericWeight = numericWeight ?? weight.flatMap { Double($0) }
        self.colorHex = colorHex
        self.directed = directed
        self.style = style
        self.parallelIndex = parallelIndex
        self.parallelTotal = parallelTotal
    }
}

public struct GraphData: Codable, Hashable, Sendable {
    public var nodes: [GraphNode]
    public var edges: [GraphEdge]

    public init(nodes: [GraphNode] = [], edges: [GraphEdge] = []) {
        self.nodes = nodes
        self.edges = edges
    }
}

public enum GraphLayoutMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case force, tree, dag, bipartite, circular, grid
    public var id: String { rawValue }
    public var displayName: String {
        switch self {
        case .force: return "Force"
        case .tree: return "Tree"
        case .dag: return "DAG"
        case .bipartite: return "Bipartite"
        case .circular: return "Circle"
        case .grid: return "Grid"
        }
    }
}

public struct GraphSettings: Codable, Hashable, Sendable {
    public var isDirected: Bool = false
    public var isWeighted: Bool = false
    public var isZeroIndexed: Bool = false
    public var hasHeader: Bool = false
    public var layout: GraphLayoutMode = .force
    public var treeRootId: String?

    public init(
        isDirected: Bool = false,
        isWeighted: Bool = false,
        isZeroIndexed: Bool = false,
        hasHeader: Bool = false,
        layout: GraphLayoutMode = .force,
        treeRootId: String? = nil
    ) {
        self.isDirected = isDirected
        self.isWeighted = isWeighted
        self.isZeroIndexed = isZeroIndexed
        self.hasHeader = hasHeader
        self.layout = layout
        self.treeRootId = treeRootId
    }
}

public struct GraphStats: Sendable, Equatable {
    public var nodeCount: Int
    public var edgeCount: Int
    public var componentCount: Int
    public var isTree: Bool
    public var isForest: Bool
    public var isDAG: Bool
    public var isBipartite: Bool
    public var hasSelfLoops: Bool
    public var hasMultiEdges: Bool
    public var minDegree: Int
    public var maxDegree: Int
    public var avgDegree: Double
}

public enum GraphAlgorithmKind: String, CaseIterable, Codable, Sendable, Identifiable {
    case bfs
    case dfs
    case dijkstra
    case bellmanFord
    case toposort
    case tarjanSCC
    case bridgesAndCutVertices
    case kruskalMST
    case primMST
    case bipartiteCheck
    case maxBipartiteMatching
    case eulerianPath
    case treeDiameter
    case treeLCA
    case treeSubtreeDP
    case treeMISDP
    case treeCentroid

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .bfs: return "BFS Traversal"
        case .dfs: return "DFS (tin/tout)"
        case .dijkstra: return "Dijkstra Shortest Path"
        case .bellmanFord: return "Bellman-Ford & Neg Cycle"
        case .toposort: return "Kahn Topological Sort"
        case .tarjanSCC: return "Tarjan SCC"
        case .bridgesAndCutVertices: return "Bridges & Cut Vertices"
        case .kruskalMST: return "Kruskal MST"
        case .primMST: return "Prim MST"
        case .bipartiteCheck: return "Bipartite 2-Coloring"
        case .maxBipartiteMatching: return "Kuhn Max Matching"
        case .eulerianPath: return "Eulerian Path / Circuit"
        case .treeDiameter: return "Tree Diameter"
        case .treeLCA: return "Binary Lifting LCA"
        case .treeSubtreeDP: return "Tree Subtree Size DP"
        case .treeMISDP: return "Tree Max Indep Set DP"
        case .treeCentroid: return "Tree Centroid"
        }
    }

    public var needsStartNode: Bool {
        switch self {
        case .bfs, .dfs, .dijkstra, .bellmanFord, .primMST, .treeLCA, .treeSubtreeDP, .treeMISDP:
            return true
        default:
            return false
        }
    }
}

public struct GraphHighlightedEdge: Hashable, Sendable {
    public var edgeId: String
    public var colorHex: String?
    public var isDashed: Bool

    public init(edgeId: String, colorHex: String? = nil, isDashed: Bool = false) {
        self.edgeId = edgeId
        self.colorHex = colorHex
        self.isDashed = isDashed
    }
}

public struct GraphDataStructureView: Hashable, Sendable {
    public var name: String
    public var items: [String]
}

public struct GraphAlgorithmStep: Identifiable, Sendable {
    public let id = UUID()
    public var stepNumber: Int
    public var title: String
    public var description: String
    public var activeNodes: [String]
    public var visitedNodes: [String]
    public var frontierNodes: [String]
    public var highlightedEdges: [GraphHighlightedEdge]
    public var nodeAnnotations: [String: String]
    public var nodeColors: [String: String]
    public var edgeColors: [String: String]
    public var dataStructureView: GraphDataStructureView?
    public var isFinished: Bool

    public init(
        stepNumber: Int,
        title: String,
        description: String,
        activeNodes: [String] = [],
        visitedNodes: [String] = [],
        frontierNodes: [String] = [],
        highlightedEdges: [GraphHighlightedEdge] = [],
        nodeAnnotations: [String: String] = [:],
        nodeColors: [String: String] = [:],
        edgeColors: [String: String] = [:],
        dataStructureView: GraphDataStructureView? = nil,
        isFinished: Bool = false
    ) {
        self.stepNumber = stepNumber
        self.title = title
        self.description = description
        self.activeNodes = activeNodes
        self.visitedNodes = visitedNodes
        self.frontierNodes = frontierNodes
        self.highlightedEdges = highlightedEdges
        self.nodeAnnotations = nodeAnnotations
        self.nodeColors = nodeColors
        self.edgeColors = edgeColors
        self.dataStructureView = dataStructureView
        self.isFinished = isFinished
    }
}

public enum GraphGeneratorKind: String, CaseIterable, Codable, Sendable, Identifiable {
    case bamboo, star, complete, randomTree, grid, randomDAG, cycle
    public var id: String { rawValue }
    public var displayName: String {
        switch self {
        case .bamboo: return "Path / Bamboo"
        case .star: return "Star"
        case .complete: return "Complete (K_n)"
        case .randomTree: return "Random Tree"
        case .grid: return "2D Grid"
        case .randomDAG: return "Random DAG"
        case .cycle: return "Cycle (C_n)"
        }
    }
}

public enum GraphCanvasTool: String, CaseIterable, Sendable {
    case select, lasso, addNode, addEdge
}

public struct GraphCanvasNote: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var text: String
    public var x: Double
    public var y: Double
    public var width: Double
    public var colorHex: String
    public var isMinimized: Bool

    public init(
        id: UUID = UUID(),
        title: String = "Note",
        text: String = "",
        x: Double = 80,
        y: Double = 80,
        width: Double = 220,
        colorHex: String = "#F59E0B",
        isMinimized: Bool = false
    ) {
        self.id = id
        self.title = title
        self.text = text
        self.x = x
        self.y = y
        self.width = width
        self.colorHex = colorHex
        self.isMinimized = isMinimized
    }
}

public struct GraphWorkspaceTab: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var inputText: String
    public var settings: GraphSettings
    public var data: GraphData
    public var notes: [GraphCanvasNote]

    public init(
        id: UUID = UUID(),
        name: String,
        inputText: String,
        settings: GraphSettings = GraphSettings(),
        data: GraphData = GraphData(),
        notes: [GraphCanvasNote] = []
    ) {
        self.id = id
        self.name = name
        self.inputText = inputText
        self.settings = settings
        self.data = data
        self.notes = notes
    }
}
