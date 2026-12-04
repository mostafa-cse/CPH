import Foundation

/// All 17 step-by-step Competitive Programming Graph & Tree algorithm tracers.
public enum GraphAlgorithms {
    private static let paletteCycle = [
        "#10B981", "#3B82F6", "#F59E0B", "#8B5CF6", "#EC4899", "#06B6D4", "#84CC16", "#F43F5E"
    ]

    public static func run(
        _ kind: GraphAlgorithmKind,
        data: GraphData,
        startNodeId: String?,
        isDirected: Bool
    ) -> [GraphAlgorithmStep] {
        guard !data.nodes.isEmpty else { return [] }
        let start = (startNodeId != nil && data.nodes.contains(where: { $0.id == startNodeId }))
            ? startNodeId!
            : data.nodes[0].id

        switch kind {
        case .bfs: return runBFS(data, start: start, isDirected: isDirected)
        case .dfs: return runDFS(data, start: start, isDirected: isDirected)
        case .dijkstra: return runDijkstra(data, start: start, isDirected: isDirected)
        case .bellmanFord: return runBellmanFord(data, start: start, isDirected: isDirected)
        case .toposort: return runTopologicalSort(data)
        case .tarjanSCC: return runTarjanSCC(data)
        case .bridgesAndCutVertices: return runBridgesAndCutVertices(data)
        case .kruskalMST: return runKruskalMST(data)
        case .primMST: return runPrimMST(data, start: start, isDirected: isDirected)
        case .bipartiteCheck: return runBipartiteCheck(data)
        case .maxBipartiteMatching: return runMaxBipartiteMatching(data)
        case .eulerianPath: return runEulerianPath(data, isDirected: isDirected)
        case .treeDiameter: return runTreeDiameter(data)
        case .treeLCA: return runTreeLCA(data, root: start)
        case .treeSubtreeDP: return runTreeSubtreeDP(data, root: start)
        case .treeMISDP: return runTreeMISDP(data, root: start)
        case .treeCentroid: return runTreeCentroid(data)
        }
    }

    private struct AdjEdge {
        let to: String
        let edgeId: String
        let weight: Double
    }

    private static func buildAdjacency(_ data: GraphData, directed: Bool) -> [String: [AdjEdge]] {
        var adj: [String: [AdjEdge]] = [:]
        for n in data.nodes { adj[n.id] = [] }
        for e in data.edges {
            let w = e.numericWeight ?? 1.0
            adj[e.source, default: []].append(AdjEdge(to: e.target, edgeId: e.id, weight: w))
            if !directed && e.source != e.target {
                adj[e.target, default: []].append(AdjEdge(to: e.source, edgeId: e.id, weight: w))
            }
        }
        return adj
    }

    private static func labelMap(_ data: GraphData) -> [String: String] {
        Dictionary(uniqueKeysWithValues: data.nodes.map { ($0.id, $0.label) })
    }

    private static func fmtWeight(_ w: Double) -> String {
        CPNumberFormat.format(w, precision: "%.2g")
    }

    // MARK: - 1. BFS
    public static func runBFS(_ data: GraphData, start: String, isDirected: Bool) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        let adj = buildAdjacency(data, directed: isDirected)
        var steps: [GraphAlgorithmStep] = []
        var visited = Set<String>([start])
        var dist: [String: Int] = [start: 0]
        var queue = [start]
        var treeEdges: [GraphHighlightedEdge] = []

        steps.append(GraphAlgorithmStep(
            stepNumber: 1,
            title: "Initialize BFS at \(labels[start] ?? start)",
            description: "Distance = 0. Enqueue source vertex.",
            activeNodes: [start],
            visitedNodes: [],
            frontierNodes: queue,
            nodeAnnotations: [start: "d:0"],
            dataStructureView: GraphDataStructureView(name: "Queue (FIFO)", items: queue.map { labels[$0] ?? $0 })
        ))

        while !queue.isEmpty {
            let u = queue.removeFirst()
            for nb in adj[u] ?? [] where !visited.contains(nb.to) {
                visited.insert(nb.to)
                dist[nb.to] = (dist[u] ?? 0) + 1
                queue.append(nb.to)
                treeEdges.append(GraphHighlightedEdge(edgeId: nb.edgeId, colorHex: "#10B981"))
            }
            let ann = dist.mapValues { "d:\($0)" }
            steps.append(GraphAlgorithmStep(
                stepNumber: steps.count + 1,
                title: "Visit \(labels[u] ?? u)",
                description: "Explored neighbors of \(labels[u] ?? u) at distance \(dist[u] ?? 0).",
                activeNodes: [u],
                visitedNodes: Array(visited),
                frontierNodes: queue,
                highlightedEdges: treeEdges,
                nodeAnnotations: ann,
                dataStructureView: GraphDataStructureView(name: "Queue (FIFO)", items: queue.map { labels[$0] ?? $0 })
            ))
        }

        steps.append(GraphAlgorithmStep(
            stepNumber: steps.count + 1,
            title: "BFS Complete",
            description: "Visited \(visited.count) / \(data.nodes.count) nodes.",
            visitedNodes: Array(visited),
            highlightedEdges: treeEdges,
            nodeAnnotations: dist.mapValues { "d:\($0)" },
            isFinished: true
        ))
        return steps
    }

    // MARK: - 2. DFS (tin / tout)
    public static func runDFS(_ data: GraphData, start: String, isDirected: Bool) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        let adj = buildAdjacency(data, directed: isDirected)
        var steps: [GraphAlgorithmStep] = []
        var visited = Set<String>()
        var tin: [String: Int] = [:]
        var tout: [String: Int] = [:]
        var timer = 0
        var stack: [String] = []
        var treeEdges: [GraphHighlightedEdge] = []

        func dfs(_ u: String) {
            visited.insert(u)
            timer += 1
            tin[u] = timer
            stack.append(u)
            var ann: [String: String] = [:]
            for id in visited {
                ann[id] = tout[id] != nil ? "in:\(tin[id]!) out:\(tout[id]!)" : "in:\(tin[id]!)"
            }
            steps.append(GraphAlgorithmStep(
                stepNumber: steps.count + 1,
                title: "Enter \(labels[u] ?? u) (tin=\(timer))",
                description: "Pushed \(labels[u] ?? u) onto DFS recursion stack.",
                activeNodes: [u],
                visitedNodes: Array(visited),
                frontierNodes: stack,
                highlightedEdges: treeEdges,
                nodeAnnotations: ann,
                dataStructureView: GraphDataStructureView(name: "Recursion Stack", items: stack.map { labels[$0] ?? $0 })
            ))

            for nb in adj[u] ?? [] where !visited.contains(nb.to) {
                treeEdges.append(GraphHighlightedEdge(edgeId: nb.edgeId, colorHex: "#3B82F6"))
                dfs(nb.to)
            }

            timer += 1
            tout[u] = timer
            stack.removeLast()
            var outAnn: [String: String] = [:]
            for id in visited {
                outAnn[id] = tout[id] != nil ? "in:\(tin[id]!) out:\(tout[id]!)" : "in:\(tin[id]!)"
            }
            steps.append(GraphAlgorithmStep(
                stepNumber: steps.count + 1,
                title: "Exit \(labels[u] ?? u) (tout=\(timer))",
                description: "Completed subtree of \(labels[u] ?? u).",
                activeNodes: [u],
                visitedNodes: Array(visited),
                frontierNodes: stack,
                highlightedEdges: treeEdges,
                nodeAnnotations: outAnn,
                dataStructureView: GraphDataStructureView(name: "Recursion Stack", items: stack.map { labels[$0] ?? $0 })
            ))
        }

        dfs(start)
        if !steps.isEmpty {
            steps[steps.count - 1].isFinished = true
        }
        return steps
    }

    // MARK: - 3. Dijkstra
    public static func runDijkstra(_ data: GraphData, start: String, isDirected: Bool) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        let adj = buildAdjacency(data, directed: isDirected)
        var dist: [String: Double] = [:]
        var parentEdge: [String: String] = [:]
        var finalized = Set<String>()
        for n in data.nodes { dist[n.id] = .infinity }
        dist[start] = 0

        var pq: [(d: Double, id: String)] = [(0, start)]
        var steps: [GraphAlgorithmStep] = []

        steps.append(GraphAlgorithmStep(
            stepNumber: 1,
            title: "Initialize Dijkstra from \(labels[start] ?? start)",
            description: "Set dist[\(labels[start] ?? start)] = 0 and all others = ∞.",
            activeNodes: [start],
            frontierNodes: [start],
            nodeAnnotations: [start: "0"],
            dataStructureView: GraphDataStructureView(name: "Min-PQ", items: ["(0, \(labels[start] ?? start))"])
        ))

        while !pq.isEmpty {
            pq.sort { $0.d < $1.d }
            let top = pq.removeFirst()
            let u = top.id
            if finalized.contains(u) { continue }
            finalized.insert(u)

            for nb in adj[u] ?? [] {
                let w = max(0, nb.weight)
                let cand = top.d + w
                if cand < (dist[nb.to] ?? .infinity) {
                    dist[nb.to] = cand
                    parentEdge[nb.to] = nb.edgeId
                    pq.append((cand, nb.to))
                }
            }

            let ann = Dictionary(uniqueKeysWithValues: data.nodes.map { n in
                let d = dist[n.id] ?? .infinity
                return (n.id, d.isFinite ? "d:\(fmtWeight(d))" : "∞")
            })
            let spt = parentEdge.values.map { GraphHighlightedEdge(edgeId: $0, colorHex: "#10B981") }
            let pqItems = pq.sorted { $0.d < $1.d }.prefix(6).map { "(\(fmtWeight($0.d)), \(labels[$0.id] ?? $0.id))" }
            steps.append(GraphAlgorithmStep(
                stepNumber: steps.count + 1,
                title: "Settle \(labels[u] ?? u) (dist = \(fmtWeight(top.d)))",
                description: "Relaxed outgoing edges from \(labels[u] ?? u).",
                activeNodes: [u],
                visitedNodes: Array(finalized),
                frontierNodes: pq.map(\.id),
                highlightedEdges: spt,
                nodeAnnotations: ann,
                dataStructureView: GraphDataStructureView(name: "Min-PQ", items: pqItems)
            ))
        }

        if !steps.isEmpty {
            steps[steps.count - 1].isFinished = true
            steps[steps.count - 1].title = "Dijkstra Complete"
        }
        return steps
    }

    // MARK: - 4. Bellman-Ford
    public static func runBellmanFord(_ data: GraphData, start: String, isDirected: Bool) -> [GraphAlgorithmStep] {
        var dist: [String: Double] = Dictionary(uniqueKeysWithValues: data.nodes.map { ($0.id, .infinity) })
        dist[start] = 0
        var parentEdge: [String: String] = [:]
        var steps: [GraphAlgorithmStep] = []

        var allEdges: [(u: String, v: String, w: Double, eid: String)] = []
        for e in data.edges {
            let w = e.numericWeight ?? 1.0
            allEdges.append((e.source, e.target, w, e.id))
            if !isDirected && e.source != e.target {
                allEdges.append((e.target, e.source, w, e.id))
            }
        }

        let n = data.nodes.count
        for iter in 1..<max(1, n) {
            var relaxed = false
            for e in allEdges {
                let du = dist[e.u] ?? .infinity
                if du.isFinite && du + e.w < (dist[e.v] ?? .infinity) {
                    dist[e.v] = du + e.w
                    parentEdge[e.v] = e.eid
                    relaxed = true
                }
            }
            let ann = Dictionary(uniqueKeysWithValues: data.nodes.map { node in
                let d = dist[node.id] ?? .infinity
                return (node.id, d.isFinite ? "d:\(fmtWeight(d))" : "∞")
            })
            steps.append(GraphAlgorithmStep(
                stepNumber: steps.count + 1,
                title: "Relaxation Pass \(iter)/\(max(1, n - 1))",
                description: relaxed ? "Updated shortest path estimates." : "Converged early (no relaxations).",
                activeNodes: [start],
                visitedNodes: dist.filter { $0.value.isFinite }.map(\.key),
                highlightedEdges: parentEdge.values.map { GraphHighlightedEdge(edgeId: $0, colorHex: "#3B82F6") },
                nodeAnnotations: ann
            ))
            if !relaxed { break }
        }

        // Negative cycle check
        var negCycleNodes: [String] = []
        for e in allEdges {
            let du = dist[e.u] ?? .infinity
            if du.isFinite && du + e.w < (dist[e.v] ?? .infinity) {
                negCycleNodes.append(e.v)
            }
        }
        steps.append(GraphAlgorithmStep(
            stepNumber: steps.count + 1,
            title: negCycleNodes.isEmpty ? "Bellman-Ford Complete" : "Negative Cycle Detected!",
            description: negCycleNodes.isEmpty ? "No negative cycles reachable from source." : "Reachable negative-weight cycle affecting nodes.",
            activeNodes: negCycleNodes,
            visitedNodes: dist.filter { $0.value.isFinite }.map(\.key),
            highlightedEdges: parentEdge.values.map { GraphHighlightedEdge(edgeId: $0, colorHex: negCycleNodes.isEmpty ? "#10B981" : "#F43F5E") },
            nodeAnnotations: Dictionary(uniqueKeysWithValues: data.nodes.map { node in
                let d = dist[node.id] ?? .infinity
                return (node.id, d.isFinite ? "d:\(fmtWeight(d))" : "∞")
            }),
            isFinished: true
        ))
        return steps
    }

    // MARK: - 5. Kahn Topological Sort
    public static func runTopologicalSort(_ data: GraphData) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        var inDeg = Dictionary(uniqueKeysWithValues: data.nodes.map { ($0.id, 0) })
        var adj = Dictionary(uniqueKeysWithValues: data.nodes.map { ($0.id, [AdjEdge]()) })
        for e in data.edges {
            adj[e.source, default: []].append(AdjEdge(to: e.target, edgeId: e.id, weight: 1))
            inDeg[e.target, default: 0] += 1
        }
        var q = data.nodes.filter { (inDeg[$0.id] ?? 0) == 0 }.map(\.id)
        var order: [String] = []
        var steps: [GraphAlgorithmStep] = []

        steps.append(GraphAlgorithmStep(
            stepNumber: 1,
            title: "Kahn's Init (In-degree = 0)",
            description: "Queued \(q.count) zero in-degree vertices.",
            frontierNodes: q,
            nodeAnnotations: inDeg.mapValues { "in:\($0)" },
            dataStructureView: GraphDataStructureView(name: "Zero In-Degree Queue", items: q.map { labels[$0] ?? $0 })
        ))

        while !q.isEmpty {
            let u = q.removeFirst()
            order.append(u)
            for nb in adj[u] ?? [] {
                inDeg[nb.to, default: 0] -= 1
                if inDeg[nb.to] == 0 {
                    q.append(nb.to)
                }
            }
            var ann = inDeg.mapValues { "in:\($0)" }
            for (idx, oid) in order.enumerated() { ann[oid] = "#\(idx + 1)" }
            steps.append(GraphAlgorithmStep(
                stepNumber: steps.count + 1,
                title: "Pop \(labels[u] ?? u) -> Order #\(order.count)",
                description: "Topological order so far: \(order.map { labels[$0] ?? $0 }.joined(separator: " → "))",
                activeNodes: [u],
                visitedNodes: order,
                frontierNodes: q,
                nodeAnnotations: ann,
                dataStructureView: GraphDataStructureView(name: "Order", items: order.map { labels[$0] ?? $0 })
            ))
        }

        let hasCycle = order.count < data.nodes.count
        steps.append(GraphAlgorithmStep(
            stepNumber: steps.count + 1,
            title: hasCycle ? "Cycle Detected (Not a DAG)" : "Topological Sort Complete",
            description: hasCycle ? "Only \(order.count)/\(data.nodes.count) nodes sorted." : order.map { labels[$0] ?? $0 }.joined(separator: " → "),
            visitedNodes: order,
            nodeAnnotations: Dictionary(uniqueKeysWithValues: order.enumerated().map { ($0.element, "#\($0.offset + 1)") }),
            isFinished: true
        ))
        return steps
    }

    // MARK: - 6. Tarjan SCC
    public static func runTarjanSCC(_ data: GraphData) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        let adj = buildAdjacency(data, directed: true)
        var index = 0
        var indices: [String: Int] = [:]
        var lowlink: [String: Int] = [:]
        var onStack = Set<String>()
        var stack: [String] = []
        var sccs: [[String]] = []
        var nodeColors: [String: String] = [:]
        var steps: [GraphAlgorithmStep] = []

        func strongConnect(_ u: String) {
            indices[u] = index
            lowlink[u] = index
            index += 1
            stack.append(u)
            onStack.insert(u)

            for nb in adj[u] ?? [] {
                if indices[nb.to] == nil {
                    strongConnect(nb.to)
                    lowlink[u] = min(lowlink[u]!, lowlink[nb.to]!)
                } else if onStack.contains(nb.to) {
                    lowlink[u] = min(lowlink[u]!, indices[nb.to]!)
                }
            }

            if lowlink[u] == indices[u] {
                var comp: [String] = []
                let color = paletteCycle[sccs.count % paletteCycle.count]
                while true {
                    let w = stack.removeLast()
                    onStack.remove(w)
                    comp.append(w)
                    nodeColors[w] = color
                    if w == u { break }
                }
                sccs.append(comp)
                var ann: [String: String] = [:]
                for id in indices.keys {
                    ann[id] = "idx:\(indices[id]!) low:\(lowlink[id]!)"
                }
                steps.append(GraphAlgorithmStep(
                    stepNumber: steps.count + 1,
                    title: "Found SCC #\(sccs.count)",
                    description: "Component: {\(comp.map { labels[$0] ?? $0 }.joined(separator: ", "))}",
                    activeNodes: comp,
                    visitedNodes: Array(indices.keys),
                    nodeAnnotations: ann,
                    nodeColors: nodeColors,
                    dataStructureView: GraphDataStructureView(name: "SCCs Found", items: sccs.map { $0.map { labels[$0] ?? $0 }.joined(separator: ",") })
                ))
            }
        }

        for n in data.nodes where indices[n.id] == nil {
            strongConnect(n.id)
        }
        if !steps.isEmpty {
            steps[steps.count - 1].isFinished = true
            steps[steps.count - 1].title = "Tarjan SCC Complete (\(sccs.count) SCCs)"
        }
        return steps
    }

    // MARK: - 7. Bridges & Articulation Points
    public static func runBridgesAndCutVertices(_ data: GraphData) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        let adj = buildAdjacency(data, directed: false)
        var tin: [String: Int] = [:]
        var low: [String: Int] = [:]
        var timer = 0
        var bridges: [String] = []
        var cuts = Set<String>()
        var steps: [GraphAlgorithmStep] = []

        func dfs(_ u: String, parentEdgeId: String?) {
            timer += 1
            tin[u] = timer
            low[u] = timer
            var children = 0

            for nb in adj[u] ?? [] {
                if nb.edgeId == parentEdgeId { continue }
                if tin[nb.to] != nil {
                    low[u] = min(low[u]!, tin[nb.to]!)
                } else {
                    children += 1
                    dfs(nb.to, parentEdgeId: nb.edgeId)
                    low[u] = min(low[u]!, low[nb.to]!)
                    if low[nb.to]! > tin[u]! {
                        bridges.append(nb.edgeId)
                    }
                    if parentEdgeId != nil && low[nb.to]! >= tin[u]! {
                        cuts.insert(u)
                    }
                }
            }
            if parentEdgeId == nil && children > 1 {
                cuts.insert(u)
            }
        }

        for n in data.nodes where tin[n.id] == nil {
            dfs(n.id, parentEdgeId: nil)
        }

        var ann: [String: String] = [:]
        var nColors: [String: String] = [:]
        for n in data.nodes {
            ann[n.id] = cuts.contains(n.id) ? "CUT t:\(tin[n.id] ?? 0)" : "t:\(tin[n.id] ?? 0) l:\(low[n.id] ?? 0)"
            if cuts.contains(n.id) { nColors[n.id] = "#F43F5E" }
        }
        let bridgeHighlight = bridges.map { GraphHighlightedEdge(edgeId: $0, colorHex: "#F43F5E") }
        steps.append(GraphAlgorithmStep(
            stepNumber: 1,
            title: "Tarjan Bridges & Cut Vertices",
            description: "Found \(bridges.count) bridge(s) and \(cuts.count) articulation point(s).",
            activeNodes: Array(cuts),
            visitedNodes: data.nodes.map(\.id),
            highlightedEdges: bridgeHighlight,
            nodeAnnotations: ann,
            nodeColors: nColors,
            dataStructureView: GraphDataStructureView(name: "Cut Vertices", items: cuts.map { labels[$0] ?? $0 }),
            isFinished: true
        ))
        return steps
    }

    // MARK: - 8. Kruskal MST
    public static func runKruskalMST(_ data: GraphData) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        var parent = Dictionary(uniqueKeysWithValues: data.nodes.map { ($0.id, $0.id) })
        func find(_ x: String) -> String {
            var cur = x
            while parent[cur] != cur { cur = parent[cur]! }
            var r = x
            while r != cur {
                let nxt = parent[r]!
                parent[r] = cur
                r = nxt
            }
            return cur
        }

        let sorted = data.edges.sorted { ($0.numericWeight ?? 1.0) < ($1.numericWeight ?? 1.0) }
        var mstEdges: [GraphHighlightedEdge] = []
        var totalCost = 0.0
        var steps: [GraphAlgorithmStep] = []

        for e in sorted {
            let ru = find(e.source)
            let rv = find(e.target)
            let w = e.numericWeight ?? 1.0
            let accepted = ru != rv
            if accepted {
                parent[ru] = rv
                totalCost += w
                mstEdges.append(GraphHighlightedEdge(edgeId: e.id, colorHex: "#10B981"))
            }
            steps.append(GraphAlgorithmStep(
                stepNumber: steps.count + 1,
                title: "\(accepted ? "Accept" : "Skip") \(labels[e.source] ?? e.source)–\(labels[e.target] ?? e.target) (w=\(fmtWeight(w)))",
                description: accepted ? "Merged components. MST cost = \(fmtWeight(totalCost))." : "Cycle detected — skipped edge.",
                activeNodes: [e.source, e.target],
                visitedNodes: Array(Set(mstEdges.flatMap { id -> [String] in
                    guard let edge = data.edges.first(where: { $0.id == id.edgeId }) else { return [] }
                    return [edge.source, edge.target]
                })),
                highlightedEdges: mstEdges + (accepted ? [] : [GraphHighlightedEdge(edgeId: e.id, colorHex: "#F43F5E", isDashed: true)]),
                dataStructureView: GraphDataStructureView(name: "MST Cost", items: [fmtWeight(totalCost)])
            ))
        }

        if steps.isEmpty {
            return [GraphAlgorithmStep(
                stepNumber: 1,
                title: "Kruskal MST Complete (Cost = 0)",
                description: "No edges to span (\(data.nodes.count) isolated vertices).",
                visitedNodes: data.nodes.map(\.id),
                dataStructureView: GraphDataStructureView(name: "MST Cost", items: ["0"]),
                isFinished: true
            )]
        }
        steps[steps.count - 1].isFinished = true
        steps[steps.count - 1].title = "Kruskal MST Complete (Cost = \(fmtWeight(totalCost)))"
        return steps
    }

    // MARK: - 9. Prim MST
    public static func runPrimMST(_ data: GraphData, start: String, isDirected: Bool) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        let adj = buildAdjacency(data, directed: isDirected)
        var inMST = Set<String>([start])
        var pq: [(w: Double, to: String, eid: String)] = (adj[start] ?? []).map { ($0.weight, $0.to, $0.edgeId) }
        var mstEdges: [GraphHighlightedEdge] = []
        var totalCost = 0.0
        var steps: [GraphAlgorithmStep] = []

        steps.append(GraphAlgorithmStep(
            stepNumber: 1,
            title: "Start Prim's MST at \(labels[start] ?? start)",
            description: "Added seed node \(labels[start] ?? start) to MST.",
            activeNodes: [start],
            visitedNodes: [start]
        ))

        while !pq.isEmpty {
            pq.sort { $0.w < $1.w }
            let best = pq.removeFirst()
            if inMST.contains(best.to) { continue }
            inMST.insert(best.to)
            totalCost += best.w
            mstEdges.append(GraphHighlightedEdge(edgeId: best.eid, colorHex: "#10B981"))
            for nb in adj[best.to] ?? [] where !inMST.contains(nb.to) {
                pq.append((nb.weight, nb.to, nb.edgeId))
            }
            steps.append(GraphAlgorithmStep(
                stepNumber: steps.count + 1,
                title: "Add \(labels[best.to] ?? best.to) (w=\(fmtWeight(best.w)))",
                description: "Total MST weight = \(fmtWeight(totalCost)).",
                activeNodes: [best.to],
                visitedNodes: Array(inMST),
                highlightedEdges: mstEdges,
                dataStructureView: GraphDataStructureView(name: "MST Cost", items: [fmtWeight(totalCost)])
            ))
        }
        if !steps.isEmpty { steps[steps.count - 1].isFinished = true }
        return steps
    }

    // MARK: - 10. Bipartite Check
    public static func runBipartiteCheck(_ data: GraphData) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        let adj = buildAdjacency(data, directed: false)
        var color: [String: Int] = [:]
        var nColors: [String: String] = [:]
        var steps: [GraphAlgorithmStep] = []
        var isBipartite = true

        for n in data.nodes where color[n.id] == nil && isBipartite {
            color[n.id] = 0
            nColors[n.id] = "#3B82F6"
            var q = [n.id]
            while !q.isEmpty && isBipartite {
                let u = q.removeFirst()
                for nb in adj[u] ?? [] {
                    if color[nb.to] == nil {
                        let c = 1 - color[u]!
                        color[nb.to] = c
                        nColors[nb.to] = c == 0 ? "#3B82F6" : "#F59E0B"
                        q.append(nb.to)
                    } else if color[nb.to] == color[u] {
                        isBipartite = false
                        steps.append(GraphAlgorithmStep(
                            stepNumber: steps.count + 1,
                            title: "Odd Cycle Conflict!",
                            description: "Both \(labels[u] ?? u) and \(labels[nb.to] ?? nb.to) share color \(color[u]!).",
                            activeNodes: [u, nb.to],
                            visitedNodes: Array(color.keys),
                            highlightedEdges: [GraphHighlightedEdge(edgeId: nb.edgeId, colorHex: "#F43F5E")],
                            nodeColors: nColors,
                            isFinished: true
                        ))
                        return steps
                    }
                }
                steps.append(GraphAlgorithmStep(
                    stepNumber: steps.count + 1,
                    title: "2-Color \(labels[u] ?? u)",
                    description: "Partition A (Blue) vs Partition B (Amber).",
                    activeNodes: [u],
                    visitedNodes: Array(color.keys),
                    frontierNodes: q,
                    nodeColors: nColors
                ))
            }
        }
        steps.append(GraphAlgorithmStep(
            stepNumber: steps.count + 1,
            title: "Graph is Bipartite!",
            description: "Valid 2-coloring found across all \(data.nodes.count) nodes.",
            visitedNodes: data.nodes.map(\.id),
            nodeColors: nColors,
            isFinished: true
        ))
        return steps
    }

    // MARK: - 11. Kuhn Max Bipartite Matching
    public static func runMaxBipartiteMatching(_ data: GraphData) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        let adj = buildAdjacency(data, directed: false)
        var side: [String: Int] = [:]
        for n in data.nodes where side[n.id] == nil {
            side[n.id] = 0
            var q = [n.id]
            while !q.isEmpty {
                let u = q.removeFirst()
                for nb in adj[u] ?? [] {
                    if side[nb.to] == nil {
                        side[nb.to] = 1 - side[u]!
                        q.append(nb.to)
                    } else if side[nb.to] == side[u] {
                        return [GraphAlgorithmStep(
                            stepNumber: 1,
                            title: "Not Bipartite",
                            description: "Graph contains an odd cycle; Kuhn matching requires a bipartite graph.",
                            activeNodes: [u, nb.to],
                            isFinished: true
                        )]
                    }
                }
            }
        }

        let leftNodes = data.nodes.filter { side[$0.id] == 0 }.map(\.id)
        var matchWith: [String: String] = [:]
        var steps: [GraphAlgorithmStep] = []

        func tryKuhn(_ u: String, seen: inout Set<String>) -> Bool {
            for nb in adj[u] ?? [] {
                if seen.contains(nb.to) { continue }
                seen.insert(nb.to)
                if matchWith[nb.to] == nil || tryKuhn(matchWith[nb.to]!, seen: &seen) {
                    matchWith[nb.to] = u
                    return true
                }
            }
            return false
        }

        var count = 0
        for u in leftNodes {
            var seen = Set<String>()
            if tryKuhn(u, seen: &seen) { count += 1 }
            var matchedEdges: [GraphHighlightedEdge] = []
            for (r, l) in matchWith {
                if let e = data.edges.first(where: { ($0.source == l && $0.target == r) || ($0.source == r && $0.target == l) }) {
                    matchedEdges.append(GraphHighlightedEdge(edgeId: e.id, colorHex: "#10B981"))
                }
            }
            steps.append(GraphAlgorithmStep(
                stepNumber: steps.count + 1,
                title: "Augment from \(labels[u] ?? u) (Matching = \(count))",
                description: "Current matching pairs: \(matchWith.map { "\(labels[$0.value] ?? $0.value)–\(labels[$0.key] ?? $0.key)" }.joined(separator: ", "))",
                activeNodes: [u],
                visitedNodes: Array(matchWith.keys) + Array(matchWith.values),
                highlightedEdges: matchedEdges,
                dataStructureView: GraphDataStructureView(name: "Max Matching", items: ["\(count) pairs"])
            ))
        }
        if !steps.isEmpty { steps[steps.count - 1].isFinished = true }
        return steps
    }

    // MARK: - 12. Eulerian Path / Circuit
    public static func runEulerianPath(_ data: GraphData, isDirected: Bool) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        guard !data.edges.isEmpty else {
            return [GraphAlgorithmStep(stepNumber: 1, title: "No Edges", description: "Add edges to find an Eulerian trail.", isFinished: true)]
        }

        var deg = Dictionary(uniqueKeysWithValues: data.nodes.map { ($0.id, 0) })
        var inDeg = deg
        var outDeg = deg
        var adj: [String: [(to: String, eid: String)]] = Dictionary(uniqueKeysWithValues: data.nodes.map { ($0.id, []) })
        for e in data.edges {
            adj[e.source, default: []].append((e.target, e.id))
            outDeg[e.source, default: 0] += 1
            inDeg[e.target, default: 0] += 1
            if !isDirected {
                adj[e.target, default: []].append((e.source, e.id))
                deg[e.source, default: 0] += 1
                deg[e.target, default: 0] += 1
            }
        }

        var startId = data.nodes.first(where: { !(adj[$0.id]?.isEmpty ?? true) })?.id ?? data.nodes[0].id
        if isDirected {
            var plus1 = 0, minus1 = 0
            for n in data.nodes {
                let d = (outDeg[n.id] ?? 0) - (inDeg[n.id] ?? 0)
                if d == 1 { plus1 += 1; startId = n.id }
                else if d == -1 { minus1 += 1 }
                else if d != 0 {
                    return [GraphAlgorithmStep(stepNumber: 1, title: "No Eulerian Trail", description: "In/out-degree mismatch at \(labels[n.id] ?? n.id).", activeNodes: [n.id], isFinished: true)]
                }
            }
            if !((plus1 == 0 && minus1 == 0) || (plus1 == 1 && minus1 == 1)) {
                return [GraphAlgorithmStep(stepNumber: 1, title: "No Eulerian Trail", description: "Too many imbalanced vertices.", isFinished: true)]
            }
        } else {
            let odd = data.nodes.filter { (deg[$0.id] ?? 0) % 2 == 1 }
            if odd.count != 0 && odd.count != 2 {
                return [GraphAlgorithmStep(stepNumber: 1, title: "No Eulerian Trail", description: "Found \(odd.count) odd-degree vertices (must be 0 or 2).", activeNodes: odd.map(\.id), isFinished: true)]
            }
            if let firstOdd = odd.first { startId = firstOdd.id }
        }

        // Hierholzer's Algorithm
        var usedEdge = Set<String>()
        var stack = [startId]
        var trail: [String] = []
        var trailEdges: [String] = []

        while let u = stack.last {
            if let idx = adj[u]?.firstIndex(where: { !usedEdge.contains($0.eid) }) {
                let nxt = adj[u]![idx]
                usedEdge.insert(nxt.eid)
                stack.append(nxt.to)
            } else {
                trail.append(stack.removeLast())
            }
        }
        trail.reverse()

        if usedEdge.count < data.edges.count {
            return [GraphAlgorithmStep(
                stepNumber: 1,
                title: "No Eulerian Trail",
                description: "Graph edges are disconnected (\(usedEdge.count)/\(data.edges.count) edges traversed).",
                visitedNodes: trail,
                isFinished: true
            )]
        }

        var matchedEdgeIds = Set<String>()
        for i in 0..<(max(0, trail.count - 1)) {
            let u = trail[i], v = trail[i + 1]
            if let e = data.edges.first(where: { e in
                !matchedEdgeIds.contains(e.id) &&
                ((e.source == u && e.target == v) || (!isDirected && e.source == v && e.target == u))
            }) {
                matchedEdgeIds.insert(e.id)
                trailEdges.append(e.id)
            }
        }

        return [GraphAlgorithmStep(
            stepNumber: 1,
            title: trail.first == trail.last ? "Eulerian Circuit Found" : "Eulerian Path Found",
            description: trail.map { labels[$0] ?? $0 }.joined(separator: " → "),
            visitedNodes: trail,
            highlightedEdges: trailEdges.map { GraphHighlightedEdge(edgeId: $0, colorHex: "#10B981") },
            dataStructureView: GraphDataStructureView(name: "Eulerian Order", items: trail.map { labels[$0] ?? $0 }),
            isFinished: true
        )]
    }

    // MARK: - 13. Tree Diameter
    public static func runTreeDiameter(_ data: GraphData) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        let adj = buildAdjacency(data, directed: false)

        func farthest(from root: String) -> (node: String, dist: [String: Int], parentEdge: [String: String], parentNode: [String: String]) {
            var dist: [String: Int] = [root: 0]
            var pEdge: [String: String] = [:]
            var pNode: [String: String] = [:]
            var q = [root]
            var best = root
            while !q.isEmpty {
                let u = q.removeFirst()
                if (dist[u] ?? 0) > (dist[best] ?? 0) { best = u }
                for nb in adj[u] ?? [] where dist[nb.to] == nil {
                    dist[nb.to] = (dist[u] ?? 0) + 1
                    pEdge[nb.to] = nb.edgeId
                    pNode[nb.to] = u
                    q.append(nb.to)
                }
            }
            return (best, dist, pEdge, pNode)
        }

        let pass1 = farthest(from: data.nodes[0].id)
        let pass2 = farthest(from: pass1.node)
        var pathNodes: [String] = []
        var pathEdges: [GraphHighlightedEdge] = []
        var cur: String? = pass2.node
        while let c = cur {
            pathNodes.append(c)
            if let eid = pass2.parentEdge[c] {
                pathEdges.append(GraphHighlightedEdge(edgeId: eid, colorHex: "#F59E0B"))
            }
            cur = pass2.parentNode[c]
        }
        let diamLen = pass2.dist[pass2.node] ?? 0

        var endAnn: [String: String] = [:]
        endAnn[pass1.node] = "End A"
        endAnn[pass2.node] = pass1.node == pass2.node ? "End A/B" : "End B"

        return [
            GraphAlgorithmStep(
                stepNumber: 1,
                title: "Pass 1: Farthest from \(labels[data.nodes[0].id] ?? "") is \(labels[pass1.node] ?? "")",
                description: "First BFS locates one diameter endpoint.",
                activeNodes: [pass1.node],
                visitedNodes: Array(pass1.dist.keys),
                nodeAnnotations: pass1.dist.mapValues { "d:\($0)" }
            ),
            GraphAlgorithmStep(
                stepNumber: 2,
                title: "Tree Diameter = \(diamLen)",
                description: "Path: \(pathNodes.reversed().map { labels[$0] ?? $0 }.joined(separator: " – "))",
                activeNodes: Array(Set([pass1.node, pass2.node])),
                visitedNodes: pathNodes,
                highlightedEdges: pathEdges,
                nodeAnnotations: endAnn,
                isFinished: true
            )
        ]
    }

    // MARK: - 14. Binary Lifting LCA
    public static func runTreeLCA(_ data: GraphData, root: String) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        let adj = buildAdjacency(data, directed: false)
        var depth: [String: Int] = [:]
        var up: [String: [String]] = [:]
        let logN = max(1, Int(ceil(log2(Double(data.nodes.count + 1)))))

        func dfs(_ u: String, _ p: String, _ d: Int) {
            depth[u] = d
            var arr = [p] + Array(repeating: p, count: logN)
            for j in 1...logN {
                let mid = arr[j - 1]
                arr[j] = up[mid]?[j - 1] ?? mid
            }
            up[u] = arr
            for nb in adj[u] ?? [] where nb.to != p && depth[nb.to] == nil {
                dfs(nb.to, u, d + 1)
            }
        }
        dfs(root, root, 0)

        let reachableNodes = data.nodes.filter { depth[$0.id] != nil }
        let leaves = reachableNodes.filter { (adj[$0.id]?.count ?? 0) <= 1 && $0.id != root }
        let qA = leaves.first?.id ?? reachableNodes.last?.id ?? root
        let qB = leaves.count >= 2 ? leaves.last!.id : (reachableNodes.count >= 2 ? reachableNodes[1].id : root)

        var u = qA, v = qB
        if (depth[u] ?? 0) < (depth[v] ?? 0) { swap(&u, &v) }
        let diff = (depth[u] ?? 0) - (depth[v] ?? 0)
        if diff > 0 {
            for k in stride(from: logN, through: 0, by: -1) where (diff & (1 << k)) != 0 {
                u = up[u]?[k] ?? u
            }
        }
        var lca = u
        if u != v {
            for k in stride(from: logN, through: 0, by: -1) {
                if up[u]?[k] != up[v]?[k] {
                    u = up[u]![k]
                    v = up[v]![k]
                }
            }
            lca = up[u]?[0] ?? root
        }

        let dist = (depth[qA] ?? 0) + (depth[qB] ?? 0) - 2 * (depth[lca] ?? 0)
        var lcaAnn: [String: String] = [:]
        lcaAnn[qA] = "A"
        lcaAnn[qB] = "B"
        lcaAnn[lca] = "LCA"
        var lcaColors: [String: String] = [:]
        lcaColors[qA] = "#3B82F6"
        lcaColors[qB] = "#8B5CF6"
        lcaColors[lca] = "#10B981"

        return [
            GraphAlgorithmStep(
                stepNumber: 1,
                title: "Precompute 2^k Table (Root: \(labels[root] ?? root))",
                description: "Querying LCA(\(labels[qA] ?? qA), \(labels[qB] ?? qB)).",
                activeNodes: Array(Set([qA, qB])),
                visitedNodes: Array(depth.keys),
                nodeAnnotations: depth.mapValues { "d:\($0)" }
            ),
            GraphAlgorithmStep(
                stepNumber: 2,
                title: "LCA Found: \(labels[lca] ?? lca)",
                description: "LCA(\(labels[qA] ?? qA), \(labels[qB] ?? qB)) = \(labels[lca] ?? lca) (dist = \(dist)).",
                activeNodes: Array(Set([lca, qA, qB])),
                visitedNodes: data.nodes.map(\.id),
                nodeAnnotations: lcaAnn,
                nodeColors: lcaColors,
                isFinished: true
            )
        ]
    }

    // MARK: - 15. Tree Subtree Size DP
    public static func runTreeSubtreeDP(_ data: GraphData, root: String) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        let adj = buildAdjacency(data, directed: false)
        var sz: [String: Int] = [:]
        var visited = Set<String>()
        var steps: [GraphAlgorithmStep] = []

        func dfs(_ u: String) {
            visited.insert(u)
            var total = 1
            for nb in adj[u] ?? [] where !visited.contains(nb.to) {
                dfs(nb.to)
                total += sz[nb.to] ?? 0
            }
            sz[u] = total
            steps.append(GraphAlgorithmStep(
                stepNumber: steps.count + 1,
                title: "Subtree[\(labels[u] ?? u)] = \(total)",
                description: "Accumulated child subtree sizes into \(labels[u] ?? u).",
                activeNodes: [u],
                visitedNodes: Array(sz.keys),
                nodeAnnotations: sz.mapValues { "sz:\($0)" }
            ))
        }
        dfs(root)
        if !steps.isEmpty { steps[steps.count - 1].isFinished = true }
        return steps
    }

    // MARK: - 16. Tree MIS DP (Include / Exclude)
    public static func runTreeMISDP(_ data: GraphData, root: String) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        let adj = buildAdjacency(data, directed: false)
        var dp0: [String: Int] = [:]
        var dp1: [String: Int] = [:]
        var visited = Set<String>()
        var steps: [GraphAlgorithmStep] = []

        func dfs(_ u: String) {
            visited.insert(u)
            var excl = 0
            var incl = 1
            for nb in adj[u] ?? [] where !visited.contains(nb.to) {
                dfs(nb.to)
                excl += max(dp0[nb.to] ?? 0, dp1[nb.to] ?? 0)
                incl += dp0[nb.to] ?? 0
            }
            dp0[u] = excl
            dp1[u] = incl
            let ann = Dictionary(uniqueKeysWithValues: dp0.keys.map { id in
                (id, "[\(dp0[id]!), \(dp1[id]!)]")
            })
            steps.append(GraphAlgorithmStep(
                stepNumber: steps.count + 1,
                title: "DP[\(labels[u] ?? u)] = (excl:\(excl), incl:\(incl))",
                description: "Best MIS in subtree = \(max(excl, incl)).",
                activeNodes: [u],
                visitedNodes: Array(dp0.keys),
                nodeAnnotations: ann
            ))
        }
        dfs(root)
        if !steps.isEmpty {
            let best = max(dp0[root] ?? 0, dp1[root] ?? 0)
            steps[steps.count - 1].title = "Tree MIS = \(best)"
            steps[steps.count - 1].isFinished = true
        }
        return steps
    }

    // MARK: - 17. Tree Centroid
    public static func runTreeCentroid(_ data: GraphData) -> [GraphAlgorithmStep] {
        let labels = labelMap(data)
        let adj = buildAdjacency(data, directed: false)
        let n = data.nodes.count
        var sz: [String: Int] = [:]
        var visited = Set<String>()

        func calcSize(_ u: String) {
            visited.insert(u)
            var s = 1
            for nb in adj[u] ?? [] where !visited.contains(nb.to) {
                calcSize(nb.to)
                s += sz[nb.to] ?? 0
            }
            sz[u] = s
        }
        calcSize(data.nodes[0].id)
        let compSize = sz[data.nodes[0].id] ?? n

        var cur = data.nodes[0].id
        var parent: String?
        while true {
            var heavyChild: String?
            for nb in adj[cur] ?? [] where nb.to != parent {
                if (sz[nb.to] ?? 0) > compSize / 2 {
                    heavyChild = nb.to
                    break
                }
            }
            if let next = heavyChild {
                parent = cur
                cur = next
            } else {
                break
            }
        }

        return [GraphAlgorithmStep(
            stepNumber: 1,
            title: "Tree Centroid: \(labels[cur] ?? cur)",
            description: "All subtrees rooted at \(labels[cur] ?? cur) have size ≤ ⌊\(compSize)/2⌋ = \(compSize / 2).",
            activeNodes: [cur],
            visitedNodes: data.nodes.map(\.id),
            nodeAnnotations: sz.mapValues { "sz:\($0)" },
            nodeColors: [cur: "#10B981"],
            isFinished: true
        )]
    }
}
