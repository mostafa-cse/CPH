import Foundation

/// All 6 Graph Layout Engines (Force, Tree, DAG, Bipartite, Circular, Grid) + overlap resolution.
public enum GraphLayouts {
    public static func apply(_ mode: GraphLayoutMode, to data: GraphData, rootId: String? = nil) -> GraphData {
        guard !data.nodes.isEmpty else { return data }
        switch mode {
        case .force: return applyForce(data)
        case .tree: return applyTree(data, rootId: rootId)
        case .dag: return applyDAG(data)
        case .bipartite: return applyBipartite(data)
        case .circular: return applyCircular(data)
        case .grid: return applyGrid(data)
        }
    }

    public static func applyCircular(_ data: GraphData) -> GraphData {
        var out = data
        let n = out.nodes.count
        let radius = max(130.0, Double(n) * 26.0)
        for i in 0..<n {
            let angle = (Double(i) / Double(max(1, n))) * 2.0 * Double.pi - Double.pi / 2.0
            out.nodes[i].x = radius * cos(angle)
            out.nodes[i].y = radius * sin(angle)
        }
        return out
    }

    public static func applyGrid(_ data: GraphData) -> GraphData {
        var out = data
        let n = out.nodes.count
        let cols = max(1, Int(ceil(sqrt(Double(n)))))
        let rows = Int(ceil(Double(n) / Double(cols)))
        let spacing = 105.0
        let offX = -Double(cols - 1) * spacing * 0.5
        let offY = -Double(rows - 1) * spacing * 0.5
        for i in 0..<n {
            let r = i / cols
            let c = i % cols
            out.nodes[i].x = offX + Double(c) * spacing
            out.nodes[i].y = offY + Double(r) * spacing
        }
        return out
    }

    public static func applyTree(_ data: GraphData, rootId: String? = nil) -> GraphData {
        var out = data
        let n = out.nodes.count
        var adj: [String: [String]] = [:]
        for node in out.nodes { adj[node.id] = [] }
        for e in out.edges {
            adj[e.source, default: []].append(e.target)
            if !e.directed {
                adj[e.target, default: []].append(e.source)
            }
        }

        let start = (rootId != nil && out.nodes.contains(where: { $0.id == rootId })) ? rootId! : out.nodes[0].id
        var visited = Set<String>()
        var levels: [[String]] = []

        func bfsComponent(from seed: String) {
            var q = [seed]
            visited.insert(seed)
            while !q.isEmpty {
                levels.append(q)
                var next: [String] = []
                for u in q {
                    for v in adj[u] ?? [] where !visited.contains(v) {
                        visited.insert(v)
                        next.append(v)
                    }
                }
                q = next
            }
        }

        bfsComponent(from: start)
        for node in out.nodes where !visited.contains(node.id) {
            bfsComponent(from: node.id)
        }

        let levelSpacing = 110.0
        let nodeSpacing = 96.0
        let offY = -Double(max(0, levels.count - 1)) * levelSpacing * 0.5
        var posMap: [String: (Double, Double)] = [:]
        for (lvlIdx, row) in levels.enumerated() {
            let offX = -Double(max(0, row.count - 1)) * nodeSpacing * 0.5
            for (cIdx, nid) in row.enumerated() {
                posMap[nid] = (offX + Double(cIdx) * nodeSpacing, offY + Double(lvlIdx) * levelSpacing)
            }
        }
        for i in 0..<n {
            if let p = posMap[out.nodes[i].id] {
                out.nodes[i].x = p.0
                out.nodes[i].y = p.1
            }
        }
        return resolveOverlaps(out, minDistance: 64)
    }

    public static func applyDAG(_ data: GraphData) -> GraphData {
        var out = data
        var inDeg: [String: Int] = [:]
        var adj: [String: [String]] = [:]
        for n in out.nodes {
            inDeg[n.id] = 0
            adj[n.id] = []
        }
        for e in out.edges {
            adj[e.source, default: []].append(e.target)
            inDeg[e.target, default: 0] += 1
        }
        var layer: [String: Int] = [:]
        var q = out.nodes.filter { (inDeg[$0.id] ?? 0) == 0 }.map(\.id)
        for id in q { layer[id] = 0 }
        var head = 0
        while head < q.count {
            let u = q[head]
            head += 1
            for v in adj[u] ?? [] {
                layer[v] = max(layer[v] ?? 0, (layer[u] ?? 0) + 1)
                inDeg[v, default: 0] -= 1
                if inDeg[v] == 0 {
                    q.append(v)
                }
            }
        }
        for n in out.nodes where layer[n.id] == nil {
            layer[n.id] = 0
        }
        var groups: [Int: [String]] = [:]
        for n in out.nodes {
            groups[layer[n.id] ?? 0, default: []].append(n.id)
        }
        let sortedLayers = groups.keys.sorted()
        let xSpacing = 125.0
        let ySpacing = 96.0
        let offX = -Double(max(0, sortedLayers.count - 1)) * xSpacing * 0.5
        var posMap: [String: (Double, Double)] = [:]
        for (lx, lKey) in sortedLayers.enumerated() {
            let ids = groups[lKey] ?? []
            let offY = -Double(max(0, ids.count - 1)) * ySpacing * 0.5
            for (yi, id) in ids.enumerated() {
                posMap[id] = (offX + Double(lx) * xSpacing, offY + Double(yi) * ySpacing)
            }
        }
        for i in out.nodes.indices {
            if let p = posMap[out.nodes[i].id] {
                out.nodes[i].x = p.0
                out.nodes[i].y = p.1
            }
        }
        return out
    }

    public static func applyBipartite(_ data: GraphData) -> GraphData {
        var out = data
        var adj: [String: [String]] = [:]
        for n in out.nodes { adj[n.id] = [] }
        for e in out.edges {
            adj[e.source, default: []].append(e.target)
            adj[e.target, default: []].append(e.source)
        }
        var side: [String: Int] = [:]
        for n in out.nodes where side[n.id] == nil {
            side[n.id] = 0
            var q = [n.id]
            while !q.isEmpty {
                let u = q.removeFirst()
                for v in adj[u] ?? [] where side[v] == nil {
                    side[v] = 1 - (side[u] ?? 0)
                    q.append(v)
                }
            }
        }
        let left = out.nodes.filter { side[$0.id] == 0 }.map(\.id)
        let right = out.nodes.filter { side[$0.id] != 0 }.map(\.id)
        let ySpacing = 88.0
        let xHalf = 140.0
        var posMap: [String: (Double, Double)] = [:]
        let offL = -Double(max(0, left.count - 1)) * ySpacing * 0.5
        for (i, id) in left.enumerated() { posMap[id] = (-xHalf, offL + Double(i) * ySpacing) }
        let offR = -Double(max(0, right.count - 1)) * ySpacing * 0.5
        for (i, id) in right.enumerated() { posMap[id] = (xHalf, offR + Double(i) * ySpacing) }

        for i in out.nodes.indices {
            if let p = posMap[out.nodes[i].id] {
                out.nodes[i].x = p.0
                out.nodes[i].y = p.1
            }
        }
        return out
    }

    public static func applyForce(_ data: GraphData) -> GraphData {
        var out = data
        let n = out.nodes.count
        guard n > 1 else {
            if n == 1 { out.nodes[0].x = 0; out.nodes[0].y = 0 }
            return out
        }

        // Seed nodes cleanly on a circle if clustered at (0,0).
        let needsSeed = out.nodes.allSatisfy { abs($0.x) < 1 && abs($0.y) < 1 }
        if needsSeed {
            out = applyCircular(out)
        }

        var idToIdx: [String: Int] = [:]
        for (i, node) in out.nodes.enumerated() { idToIdx[node.id] = i }

        let idealLen = 120.0
        let repulseK = idealLen * idealLen * 1.1
        var temp = 80.0

        for _ in 0..<85 {
            var dispX = [Double](repeating: 0, count: n)
            var dispY = [Double](repeating: 0, count: n)

            for i in 0..<n {
                for j in (i + 1)..<n {
                    let dx = out.nodes[i].x - out.nodes[j].x
                    let dy = out.nodes[i].y - out.nodes[j].y
                    let dist = max(8.0, hypot(dx, dy))
                    let force = repulseK / dist
                    let fx = (dx / dist) * force
                    let fy = (dy / dist) * force
                    dispX[i] += fx; dispY[i] += fy
                    dispX[j] -= fx; dispY[j] -= fy
                }
            }

            for e in out.edges {
                guard let u = idToIdx[e.source], let v = idToIdx[e.target], u != v else { continue }
                let dx = out.nodes[u].x - out.nodes[v].x
                let dy = out.nodes[u].y - out.nodes[v].y
                let dist = max(1.0, hypot(dx, dy))
                let force = (dist * dist) / idealLen
                let fx = (dx / dist) * force
                let fy = (dy / dist) * force
                dispX[u] -= fx; dispY[u] -= fy
                dispX[v] += fx; dispY[v] += fy
            }

            // Gentle centering gravity.
            for i in 0..<n {
                dispX[i] -= out.nodes[i].x * 0.08
                dispY[i] -= out.nodes[i].y * 0.08
                let d = max(1.0, hypot(dispX[i], dispY[i]))
                let step = min(d, temp)
                out.nodes[i].x += (dispX[i] / d) * step
                out.nodes[i].y += (dispY[i] / d) * step
            }
            temp *= 0.94
        }

        return resolveOverlaps(out, minDistance: 66)
    }

    public static func resolveOverlaps(_ data: GraphData, minDistance: Double = 62) -> GraphData {
        var out = data
        let n = out.nodes.count
        guard n > 1 else { return out }
        for _ in 0..<18 {
            var moved = false
            for i in 0..<n {
                for j in (i + 1)..<n {
                    var dx = out.nodes[j].x - out.nodes[i].x
                    var dy = out.nodes[j].y - out.nodes[i].y
                    var d = hypot(dx, dy)
                    if d < 0.01 {
                        dx = 1; dy = 0; d = 1
                    }
                    if d < minDistance {
                        let push = (minDistance - d) * 0.52
                        let nx = dx / d
                        let ny = dy / d
                        out.nodes[i].x -= nx * push
                        out.nodes[i].y -= ny * push
                        out.nodes[j].x += nx * push
                        out.nodes[j].y += ny * push
                        moved = true
                    }
                }
            }
            if !moved { break }
        }
        return out
    }
}
