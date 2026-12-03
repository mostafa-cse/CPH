import Foundation

/// All 7 competitive-programming graph test generators matching `graph-editor.github.io`.
public enum GraphGenerators {
    public struct Options: Sendable {
        public var nodeCount: Int
        public var rows: Int
        public var cols: Int
        public var isZeroIndexed: Bool
        public var isWeighted: Bool
        public var minWeight: Int
        public var maxWeight: Int

        public init(
            nodeCount: Int = 7,
            rows: Int = 3,
            cols: Int = 4,
            isZeroIndexed: Bool = false,
            isWeighted: Bool = false,
            minWeight: Int = 1,
            maxWeight: Int = 15
        ) {
            self.nodeCount = max(1, nodeCount)
            self.rows = max(1, rows)
            self.cols = max(1, cols)
            self.isZeroIndexed = isZeroIndexed
            self.isWeighted = isWeighted
            self.minWeight = minWeight
            self.maxWeight = maxWeight
        }
    }

    public static func generate(_ kind: GraphGeneratorKind, options: Options) -> (data: GraphData, settings: GraphSettings) {
        switch kind {
        case .bamboo: return generateBamboo(options)
        case .star: return generateStar(options)
        case .complete: return generateComplete(options)
        case .randomTree: return generateRandomTree(options)
        case .grid: return generateGrid(options)
        case .randomDAG: return generateRandomDAG(options)
        case .cycle: return generateCycle(options)
        }
    }

    private static func randomWeight(_ opt: Options) -> (String?, Double?) {
        guard opt.isWeighted else { return (nil, nil) }
        let lo = min(opt.minWeight, opt.maxWeight)
        let hi = max(opt.minWeight, opt.maxWeight)
        let val = Int.random(in: lo...hi)
        return (String(val), Double(val))
    }

    private static func label(for i: Int, zero: Bool) -> String {
        String(zero ? i : i + 1)
    }

    public static func generateBamboo(_ opt: Options) -> (GraphData, GraphSettings) {
        let n = opt.nodeCount
        var nodes: [GraphNode] = []
        var edges: [GraphEdge] = []
        let spacing = 95.0
        let startX = -(Double(n - 1) * spacing) * 0.5
        for i in 0..<n {
            let lbl = label(for: i, zero: opt.isZeroIndexed)
            nodes.append(GraphNode(id: lbl, label: lbl, index: i, x: startX + Double(i) * spacing, y: 0))
            if i > 0 {
                let prev = label(for: i - 1, zero: opt.isZeroIndexed)
                let (wStr, wNum) = randomWeight(opt)
                edges.append(GraphEdge(source: prev, target: lbl, weight: wStr, numericWeight: wNum, directed: false))
            }
        }
        return (GraphData(nodes: nodes, edges: edges), GraphSettings(isDirected: false, isWeighted: opt.isWeighted, isZeroIndexed: opt.isZeroIndexed, layout: .tree, treeRootId: nodes.first?.id))
    }

    public static func generateStar(_ opt: Options) -> (GraphData, GraphSettings) {
        let n = opt.nodeCount
        var nodes: [GraphNode] = []
        var edges: [GraphEdge] = []
        let rootLbl = label(for: 0, zero: opt.isZeroIndexed)
        nodes.append(GraphNode(id: rootLbl, label: rootLbl, index: 0, x: 0, y: 0))
        let radius = max(130.0, Double(n) * 18.0)
        for i in 1..<n {
            let angle = (Double(i - 1) / Double(max(1, n - 1))) * 2.0 * Double.pi
            let lbl = label(for: i, zero: opt.isZeroIndexed)
            nodes.append(GraphNode(id: lbl, label: lbl, index: i, x: radius * cos(angle), y: radius * sin(angle)))
            let (wStr, wNum) = randomWeight(opt)
            edges.append(GraphEdge(source: rootLbl, target: lbl, weight: wStr, numericWeight: wNum, directed: false))
        }
        return (GraphData(nodes: nodes, edges: edges), GraphSettings(isDirected: false, isWeighted: opt.isWeighted, isZeroIndexed: opt.isZeroIndexed, layout: .tree, treeRootId: rootLbl))
    }

    public static func generateComplete(_ opt: Options) -> (GraphData, GraphSettings) {
        let n = min(opt.nodeCount, 18)
        var nodes: [GraphNode] = []
        var edges: [GraphEdge] = []
        let radius = max(140.0, Double(n) * 20.0)
        for i in 0..<n {
            let angle = (Double(i) / Double(n)) * 2.0 * Double.pi - Double.pi / 2.0
            let lbl = label(for: i, zero: opt.isZeroIndexed)
            nodes.append(GraphNode(id: lbl, label: lbl, index: i, x: radius * cos(angle), y: radius * sin(angle)))
        }
        for i in 0..<n {
            for j in (i + 1)..<n {
                let (wStr, wNum) = randomWeight(opt)
                edges.append(GraphEdge(source: nodes[i].id, target: nodes[j].id, weight: wStr, numericWeight: wNum, directed: false))
            }
        }
        return (GraphData(nodes: nodes, edges: edges), GraphSettings(isDirected: false, isWeighted: opt.isWeighted, isZeroIndexed: opt.isZeroIndexed, layout: .circular))
    }

    public static func generateRandomTree(_ opt: Options) -> (GraphData, GraphSettings) {
        let n = opt.nodeCount
        var nodes: [GraphNode] = []
        var edges: [GraphEdge] = []
        for i in 0..<n {
            let lbl = label(for: i, zero: opt.isZeroIndexed)
            nodes.append(GraphNode(id: lbl, label: lbl, index: i, x: 0, y: 0))
            if i > 0 {
                let parentIdx = Int.random(in: 0..<i)
                let parentLbl = label(for: parentIdx, zero: opt.isZeroIndexed)
                let (wStr, wNum) = randomWeight(opt)
                edges.append(GraphEdge(source: parentLbl, target: lbl, weight: wStr, numericWeight: wNum, directed: false))
            }
        }
        let laidOut = GraphLayouts.apply(.tree, to: GraphData(nodes: nodes, edges: edges), rootId: nodes.first?.id)
        return (laidOut, GraphSettings(isDirected: false, isWeighted: opt.isWeighted, isZeroIndexed: opt.isZeroIndexed, layout: .tree, treeRootId: nodes.first?.id))
    }

    public static func generateGrid(_ opt: Options) -> (GraphData, GraphSettings) {
        let rows = opt.rows
        let cols = opt.cols
        var nodes: [GraphNode] = []
        var edges: [GraphEdge] = []
        let spacing = 92.0
        let offX = -Double(cols - 1) * spacing * 0.5
        let offY = -Double(rows - 1) * spacing * 0.5
        for r in 0..<rows {
            for c in 0..<cols {
                let idx = r * cols + c
                let lbl = label(for: idx, zero: opt.isZeroIndexed)
                nodes.append(GraphNode(id: lbl, label: lbl, index: idx, x: offX + Double(c) * spacing, y: offY + Double(r) * spacing))
                if c + 1 < cols {
                    let rightLbl = label(for: r * cols + (c + 1), zero: opt.isZeroIndexed)
                    let (wStr, wNum) = randomWeight(opt)
                    edges.append(GraphEdge(source: lbl, target: rightLbl, weight: wStr, numericWeight: wNum, directed: false))
                }
                if r + 1 < rows {
                    let downLbl = label(for: (r + 1) * cols + c, zero: opt.isZeroIndexed)
                    let (wStr, wNum) = randomWeight(opt)
                    edges.append(GraphEdge(source: lbl, target: downLbl, weight: wStr, numericWeight: wNum, directed: false))
                }
            }
        }
        return (GraphData(nodes: nodes, edges: edges), GraphSettings(isDirected: false, isWeighted: opt.isWeighted, isZeroIndexed: opt.isZeroIndexed, layout: .grid))
    }

    public static func generateRandomDAG(_ opt: Options) -> (GraphData, GraphSettings) {
        let n = opt.nodeCount
        var nodes: [GraphNode] = []
        var edges: [GraphEdge] = []
        for i in 0..<n {
            let lbl = label(for: i, zero: opt.isZeroIndexed)
            nodes.append(GraphNode(id: lbl, label: lbl, index: i, x: 0, y: 0))
        }
        var seen = Set<String>()
        for i in 0..<n {
            for j in (i + 1)..<n {
                if Double.random(in: 0...1) < 0.35 || (j == i + 1 && i < n - 1) {
                    let key = "\(i)->\(j)"
                    if seen.insert(key).inserted {
                        let (wStr, wNum) = randomWeight(opt)
                        edges.append(GraphEdge(source: nodes[i].id, target: nodes[j].id, weight: wStr, numericWeight: wNum, directed: true))
                    }
                }
            }
        }
        let laidOut = GraphLayouts.apply(.dag, to: GraphData(nodes: nodes, edges: edges))
        return (laidOut, GraphSettings(isDirected: true, isWeighted: opt.isWeighted, isZeroIndexed: opt.isZeroIndexed, layout: .dag))
    }

    public static func generateCycle(_ opt: Options) -> (GraphData, GraphSettings) {
        let n = max(3, opt.nodeCount)
        var nodes: [GraphNode] = []
        var edges: [GraphEdge] = []
        let radius = max(130.0, Double(n) * 22.0)
        for i in 0..<n {
            let angle = (Double(i) / Double(n)) * 2.0 * Double.pi - Double.pi / 2.0
            let lbl = label(for: i, zero: opt.isZeroIndexed)
            nodes.append(GraphNode(id: lbl, label: lbl, index: i, x: radius * cos(angle), y: radius * sin(angle)))
        }
        for i in 0..<n {
            let next = (i + 1) % n
            let (wStr, wNum) = randomWeight(opt)
            edges.append(GraphEdge(source: nodes[i].id, target: nodes[next].id, weight: wStr, numericWeight: wNum, directed: false))
        }
        return (GraphData(nodes: nodes, edges: edges), GraphSettings(isDirected: false, isWeighted: opt.isWeighted, isZeroIndexed: opt.isZeroIndexed, layout: .circular))
    }
}
