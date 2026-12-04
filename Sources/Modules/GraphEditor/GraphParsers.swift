import Foundation

public struct GraphParseResult: Sendable {
    public var data: GraphData
    public var settings: GraphSettings
    public var multiTestCases: [(name: String, text: String)]?
}

public enum GraphParsers {
    public static func detectNodeType(_ raw: String) -> GraphNodeValueType {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if Int(t) != nil { return .int }
        let lower = t.lowercased()
        if lower == "true" || lower == "false" { return .bool }
        if t.count == 1 || (t.count == 3 && ((t.hasPrefix("'") && t.hasSuffix("'")) || (t.hasPrefix("\"") && t.hasSuffix("\"")))) {
            return .char
        }
        return .string
    }

    public static func splitLineTokens(_ line: String) -> [String] {
        var tokens: [String] = []
        let chars = Array(line)
        var i = 0
        while i < chars.count {
            while i < chars.count && chars[i].isWhitespace { i += 1 }
            if i >= chars.count { break }
            let ch = chars[i]
            if ch == "\"" || ch == "'" {
                var closeIdx = i + 1
                var found = false
                while closeIdx < chars.count {
                    if chars[closeIdx] == ch && (closeIdx + 1 == chars.count || chars[closeIdx + 1].isWhitespace) {
                        found = true
                        break
                    }
                    closeIdx += 1
                }
                if found {
                    let inner = String(chars[(i + 1)..<closeIdx])
                    if !inner.isEmpty { tokens.append(inner) }
                    i = closeIdx + 1
                    continue
                }
            }
            let start = i
            while i < chars.count && !chars[i].isWhitespace { i += 1 }
            tokens.append(String(chars[start..<i]))
        }
        return tokens
    }

    public static func detectMultiTestcases(_ rawText: String) -> [(name: String, text: String)]? {
        let cleanLines = rawText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") && !$0.hasPrefix("//") }

        guard cleanLines.count >= 4 else { return nil }

        // 1. Explicit separator markers (--- / === / Testcase X:)
        var sepIndices: [Int] = []
        for (i, line) in cleanLines.enumerated() {
            if line.range(of: #"^[-=]{3,}$"#, options: .regularExpression) != nil ||
               line.range(of: #"^(test\s*case|case)\s*#?\s*\d+"#, options: [.regularExpression, .caseInsensitive]) != nil {
                sepIndices.append(i)
            }
        }
        if !sepIndices.isEmpty {
            var cases: [(String, String)] = []
            var prev = 0
            var num = 1
            for idx in sepIndices {
                let slice = cleanLines[prev..<idx]
                if !slice.isEmpty {
                    cases.append(("Graph \(num)", slice.joined(separator: "\n")))
                    num += 1
                }
                prev = idx + 1
            }
            if prev < cleanLines.count {
                let tail = cleanLines[prev..<cleanLines.count]
                if !tail.isEmpty {
                    cases.append(("Graph \(num)", tail.joined(separator: "\n")))
                }
            }
            if cases.count >= 2 { return cases }
        }

        // 2. Standard CP T testcases header
        if let t = Int(cleanLines[0]), t >= 2, t <= 20 {
            var lineIdx = 1
            var cases: [(String, String)] = []
            for c in 0..<t {
                guard lineIdx < cleanLines.count else { return nil }
                let headerTokens = cleanLines[lineIdx].split(whereSeparator: \.isWhitespace).map(String.init)
                lineIdx += 1
                if headerTokens.count >= 2, let _ = Int(headerTokens[0]), let m = Int(headerTokens[1]), m >= 0 {
                    guard lineIdx + m <= cleanLines.count else { return nil }
                    let slice = cleanLines[lineIdx..<(lineIdx + m)]
                    lineIdx += m
                    cases.append(("Graph \(c + 1)", slice.joined(separator: "\n")))
                } else if headerTokens.count == 1, let n = Int(headerTokens[0]), n >= 1 {
                    let m = n - 1
                    guard lineIdx + m <= cleanLines.count else { return nil }
                    let slice = cleanLines[lineIdx..<(lineIdx + m)]
                    lineIdx += m
                    cases.append(("Graph \(c + 1)", slice.joined(separator: "\n")))
                } else {
                    return nil
                }
            }
            if lineIdx == cleanLines.count && cases.count >= 2 {
                return cases
            }
        }
        return nil
    }

    private static func stripVariablePrefix(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let range = trimmed.range(of: #"^[a-zA-Z_$][a-zA-Z0-9_$]*\s*=\s*"#, options: .regularExpression) {
            return String(trimmed[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return trimmed
    }

    public static func parseLeetCode2DArray(_ text: String) -> (lines: [String], isWeighted: Bool)? {
        let cleaned = stripVariablePrefix(text)
        guard cleaned.hasPrefix("[[") && cleaned.hasSuffix("]]") else { return nil }
        guard let regex = try? NSRegularExpression(pattern: #"\[\s*([^\[\]]+)\s*\]"#) else { return nil }
        let ns = cleaned as NSString
        let matches = regex.matches(in: cleaned, range: NSRange(location: 0, length: ns.length))
        var edgeLines: [String] = []
        var isWeighted = false
        for m in matches {
            let content = ns.substring(with: m.range(at: 1)).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !content.isEmpty else { continue }
            let parts = content.split(separator: ",").map { raw -> String in
                var t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                if (t.hasPrefix("'") && t.hasSuffix("'")) || (t.hasPrefix("\"") && t.hasSuffix("\"")), t.count >= 2 {
                    t = String(t.dropFirst().dropLast())
                }
                return t
            }
            if parts.count >= 2 {
                if parts.count >= 3 && !parts[2].isEmpty {
                    isWeighted = true
                    edgeLines.append("\(parts[0]) \(parts[1]) \(parts[2])")
                } else {
                    edgeLines.append("\(parts[0]) \(parts[1])")
                }
            }
        }
        return edgeLines.isEmpty ? nil : (edgeLines, isWeighted)
    }

    public static func parseParentArrayFormat(_ text: String) -> (lines: [String], isZeroIndexed: Bool, root: String?)? {
        let cleaned = stripVariablePrefix(text)
        guard cleaned.hasPrefix("[") && cleaned.hasSuffix("]") && !cleaned.hasPrefix("[[") else { return nil }
        let inner = String(cleaned.dropFirst().dropLast()).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !inner.isEmpty else { return nil }
        let rawTokens = inner.split { $0 == "," || $0.isWhitespace }.map(String.init)
        let nums = rawTokens.compactMap { Int($0) }
        guard nums.count >= 2 && nums.count == rawTokens.count else { return nil }

        let isZero = nums.contains(-1) || nums.contains(0)
        let start = isZero ? 0 : 1
        var lines: [String] = []
        var root: String?
        for (idx, p) in nums.enumerated() {
            let nodeIdx = start + idx
            if p == -1 || (p == nodeIdx && root == nil) {
                root = String(nodeIdx)
                continue
            }
            lines.append("\(p) \(nodeIdx)")
        }
        if let root, lines.isEmpty { lines.append(root) }
        return (lines, isZero, root)
    }

    public static func parseParentChildArrays(_ text: String) -> [String]? {
        let lines = text.components(separatedBy: .newlines).map { stripVariablePrefix($0) }.filter { !$0.isEmpty }
        guard lines.count == 2,
              lines[0].hasPrefix("[") && lines[0].hasSuffix("]"),
              lines[1].hasPrefix("[") && lines[1].hasSuffix("]") else { return nil }
        let pTokens = String(lines[0].dropFirst().dropLast()).split { $0 == "," || $0.isWhitespace }.map(String.init)
        let cTokens = String(lines[1].dropFirst().dropLast()).split { $0 == "," || $0.isWhitespace }.map(String.init)
        guard !pTokens.isEmpty && pTokens.count == cTokens.count else { return nil }
        return zip(pTokens, cTokens).map { "\($0) \($1)" }
    }

    public static func isAdjacencyMatrix(_ lines: [String]) -> Bool {
        let n = lines.count
        guard n >= 2 else { return false }
        var rows: [[Double]] = []
        for line in lines {
            let toks = line.split(whereSeparator: \.isWhitespace).map(String.init)
            guard toks.count == n else { return false }
            let nums = toks.compactMap { Double($0) }
            guard nums.count == n else { return false }
            rows.append(nums)
        }
        if n >= 4 { return true }
        let diagZero = (0..<n).allSatisfy { rows[$0][$0] == 0 }
        guard diagZero else { return false }
        let allBinary = rows.allSatisfy { $0.allSatisfy { $0 == 0 || $0 == 1 } }
        let symmetric = (0..<n).allSatisfy { i in (0..<n).allSatisfy { j in rows[i][j] == rows[j][i] } }
        return allBinary || symmetric
    }

    public static func parse(
        rawText: String,
        settings currentSettings: GraphSettings,
        existingNodes: [String: GraphNode] = [:]
    ) -> GraphParseResult {
        var nextSettings = currentSettings

        if let lc = parseLeetCode2DArray(rawText) {
            nextSettings.isWeighted = lc.isWeighted || nextSettings.isWeighted
            let data = parseEdgeListLines(lc.lines, settings: &nextSettings, existingNodes: existingNodes)
            return GraphParseResult(data: data, settings: nextSettings, multiTestCases: nil)
        }

        if let pa = parseParentArrayFormat(rawText) {
            nextSettings.isZeroIndexed = pa.isZeroIndexed
            nextSettings.treeRootId = pa.root ?? nextSettings.treeRootId
            let data = parseEdgeListLines(pa.lines, settings: &nextSettings, existingNodes: existingNodes)
            return GraphParseResult(data: data, settings: nextSettings, multiTestCases: nil)
        }

        if let pc = parseParentChildArrays(rawText) {
            let data = parseEdgeListLines(pc, settings: &nextSettings, existingNodes: existingNodes)
            return GraphParseResult(data: data, settings: nextSettings, multiTestCases: nil)
        }

        let multi = detectMultiTestcases(rawText)

        let cleanLines = rawText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") && !$0.hasPrefix("//") }

        guard !cleanLines.isEmpty else {
            return GraphParseResult(data: GraphData(), settings: nextSettings, multiTestCases: multi)
        }

        if cleanLines.contains(where: { $0.contains(":") || $0.contains("->") }) {
            let data = parseAdjacencyList(cleanLines, settings: &nextSettings, existingNodes: existingNodes)
            return GraphParseResult(data: data, settings: nextSettings, multiTestCases: multi)
        }

        if isAdjacencyMatrix(cleanLines) {
            let data = parseAdjacencyMatrix(cleanLines, settings: &nextSettings, existingNodes: existingNodes)
            return GraphParseResult(data: data, settings: nextSettings, multiTestCases: multi)
        }

        let data = parseEdgeListLines(cleanLines, settings: &nextSettings, existingNodes: existingNodes)
        return GraphParseResult(data: data, settings: nextSettings, multiTestCases: multi)
    }

    private static func parseAdjacencyList(
        _ lines: [String],
        settings: inout GraphSettings,
        existingNodes: [String: GraphNode]
    ) -> GraphData {
        var edgeLines: [String] = []
        for line in lines {
            guard let sepRange = line.range(of: "->") ?? line.range(of: ":") else {
                edgeLines.append(line)
                continue
            }
            let u = line[..<sepRange.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
            let rhs = line[sepRange.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
            if rhs.isEmpty {
                edgeLines.append(u)
            } else {
                let neighbors = rhs.split { $0 == "," || $0.isWhitespace }.map(String.init)
                for v in neighbors where !v.isEmpty {
                    edgeLines.append("\(u) \(v)")
                }
            }
        }
        return parseEdgeListLines(edgeLines, settings: &settings, existingNodes: existingNodes)
    }

    private static func parseAdjacencyMatrix(
        _ lines: [String],
        settings: inout GraphSettings,
        existingNodes: [String: GraphNode]
    ) -> GraphData {
        let n = lines.count
        var matrix: [[Double]] = []
        for l in lines {
            matrix.append(l.split(whereSeparator: \.isWhitespace).compactMap { Double($0) })
        }
        let symmetric = (0..<n).allSatisfy { i in (0..<n).allSatisfy { j in matrix[i][j] == matrix[j][i] } }
        let directed = !symmetric
        settings.isDirected = directed
        let allBinary = matrix.allSatisfy { $0.allSatisfy { $0 == 0 || $0 == 1 } }
        settings.isWeighted = !allBinary

        var nodes: [GraphNode] = []
        for i in 0..<n {
            let lbl = String(settings.isZeroIndexed ? i : i + 1)
            let old = existingNodes[lbl]
            nodes.append(GraphNode(
                id: lbl,
                label: lbl,
                nodeType: .int,
                index: i,
                x: old?.x ?? 0,
                y: old?.y ?? 0,
                colorHex: old?.colorHex ?? "#3B82F6"
            ))
        }

        var edges: [GraphEdge] = []
        for i in 0..<n {
            let startJ = directed ? 0 : i
            for j in startJ..<n {
                let val = matrix[i][j]
                guard val != 0 else { continue }
                let wStr = allBinary ? nil : CPNumberFormat.format(val, precision: "%.3g")
                edges.append(GraphEdge(
                    source: nodes[i].id,
                    target: nodes[j].id,
                    weight: wStr,
                    numericWeight: allBinary ? nil : val,
                    directed: directed
                ))
            }
        }
        var result = GraphData(nodes: nodes, edges: annotateParallelEdges(edges, directed: directed))
        if nodes.allSatisfy({ $0.x == 0 && $0.y == 0 }) {
            result = GraphLayouts.apply(settings.layout, to: result, rootId: settings.treeRootId)
        }
        return result
    }

    private static func parseEdgeListLines(
        _ rawLines: [String],
        settings: inout GraphSettings,
        existingNodes: [String: GraphNode]
    ) -> GraphData {
        var startIdx = 0
        var declaredN: Int?
        if settings.hasHeader, let first = rawLines.first {
            let toks = splitLineTokens(first)
            if toks.count >= 1, let nVal = Int(toks[0]), toks.count <= 2 {
                declaredN = nVal
                startIdx = 1
            }
        }

        var nodeOrder: [String] = []
        var nodeDict: [String: GraphNode] = [:]
        var edges: [GraphEdge] = []
        var foundWeight = false

        func ensureNode(_ rawToken: String, weight: String? = nil) -> String {
            let lbl = rawToken
            if var existing = nodeDict[lbl] {
                if let weight { existing.weight = weight; nodeDict[lbl] = existing }
                return lbl
            }
            let old = existingNodes[lbl]
            let node = GraphNode(
                id: lbl,
                label: lbl,
                nodeType: detectNodeType(lbl),
                index: Int(lbl) ?? nodeOrder.count,
                x: old?.x ?? 0,
                y: old?.y ?? 0,
                colorHex: old?.colorHex ?? "#3B82F6",
                weight: weight ?? old?.weight
            )
            nodeOrder.append(lbl)
            nodeDict[lbl] = node
            return lbl
        }

        for line in rawLines.dropFirst(startIdx) {
            // Check inline node weight e.g. `SRC [100]`
            if let bracketMatch = line.range(of: #"^(\S+)\s+\[([^\]]+)\]$"#, options: .regularExpression) {
                let matched = String(line[bracketMatch])
                if let open = matched.firstIndex(of: "["), let close = matched.lastIndex(of: "]") {
                    let nodeLbl = matched[..<open].trimmingCharacters(in: .whitespacesAndNewlines)
                    let nodeW = String(matched[matched.index(after: open)..<close])
                    _ = ensureNode(nodeLbl, weight: nodeW)
                    continue
                }
            }

            let toks = splitLineTokens(line)
            guard !toks.isEmpty else { continue }
            if toks.count == 1 {
                _ = ensureNode(toks[0])
            } else {
                let u = ensureNode(toks[0])
                let v = ensureNode(toks[1])
                var wStr: String?
                var wNum: Double?
                if toks.count >= 3 {
                    foundWeight = true
                    wStr = toks[2..<toks.count].joined(separator: " ")
                    wNum = Double(wStr ?? "")
                }
                edges.append(GraphEdge(
                    source: u,
                    target: v,
                    weight: wStr,
                    numericWeight: wNum,
                    directed: settings.isDirected
                ))
            }
        }

        if let declaredN, declaredN > 0 && nodeOrder.count < declaredN {
            let start = settings.isZeroIndexed ? 0 : 1
            for i in 0..<declaredN {
                _ = ensureNode(String(start + i))
            }
        }

        if foundWeight { settings.isWeighted = true }
        let orderedNodes = nodeOrder.compactMap { nodeDict[$0] }
        let anyUnpositioned = orderedNodes.contains { abs($0.x) < 0.01 && abs($0.y) < 0.01 }
        var graph = GraphData(nodes: orderedNodes, edges: annotateParallelEdges(edges, directed: settings.isDirected))
        if anyUnpositioned && orderedNodes.count > 0 {
            graph = GraphLayouts.apply(settings.layout, to: graph, rootId: settings.treeRootId)
        }
        return graph
    }

    public static func annotateParallelEdges(_ edges: [GraphEdge], directed: Bool) -> [GraphEdge] {
        var groups: [String: [Int]] = [:]
        for (i, e) in edges.enumerated() {
            let key = directed ? "\(e.source)->\(e.target)" : (e.source < e.target ? "\(e.source)-\(e.target)" : "\(e.target)-\(e.source)")
            groups[key, default: []].append(i)
        }
        var out = edges
        for indices in groups.values {
            let total = indices.count
            for (rank, idx) in indices.enumerated() {
                out[idx].parallelIndex = rank
                out[idx].parallelTotal = total
            }
        }
        return out
    }

    public static func serializeToCPInput(_ data: GraphData, settings: GraphSettings) -> String {
        var lines: [String] = []
        if settings.hasHeader {
            lines.append("\(data.nodes.count) \(data.edges.count)")
        }
        var connected = Set<String>()
        let labelMap = Dictionary(uniqueKeysWithValues: data.nodes.map { ($0.id, $0.label) })
        for n in data.nodes where n.weight != nil {
            lines.append("\(n.label) [\(n.weight!)]")
        }
        for e in data.edges {
            let u = labelMap[e.source] ?? e.source
            let v = labelMap[e.target] ?? e.target
            connected.insert(e.source)
            connected.insert(e.target)
            if settings.isWeighted, let w = e.weight, !w.isEmpty {
                lines.append("\(u) \(v) \(w)")
            } else {
                lines.append("\(u) \(v)")
            }
        }
        for n in data.nodes where !connected.contains(n.id) && n.weight == nil {
            lines.append(n.label)
        }
        return lines.joined(separator: "\n")
    }

    public static func serializeToLeetCode(_ data: GraphData, settings: GraphSettings) -> String {
        let labelMap = Dictionary(uniqueKeysWithValues: data.nodes.map { ($0.id, $0.label) })
        let items = data.edges.map { e -> String in
            let u = labelMap[e.source] ?? e.source
            let v = labelMap[e.target] ?? e.target
            let uTok = Int(u) != nil ? u : "\"\(u)\""
            let vTok = Int(v) != nil ? v : "\"\(v)\""
            if settings.isWeighted, let w = e.weight, !w.isEmpty {
                let wTok = Double(w) != nil ? w : "\"\(w)\""
                return "[\(uTok),\(vTok),\(wTok)]"
            }
            return "[\(uTok),\(vTok)]"
        }
        return "[\(items.joined(separator: ","))]"
    }

    public static func toggleIndexing(_ data: GraphData, toZeroIndexed: Bool) -> GraphData {
        let intLabels = data.nodes.compactMap { Int($0.label) }
        guard !intLabels.isEmpty else { return data }
        let minLabel = intLabels.min() ?? 0
        if toZeroIndexed && minLabel <= 0 {
            // Already 0-indexed (or has negative labels); shifting down would cause ID collisions.
            return data
        }
        if !toZeroIndexed && minLabel >= 1 {
            // Already 1-indexed; avoid double-shifting.
            return data
        }
        var out = data
        let shift = toZeroIndexed ? -1 : 1
        var remap: [String: String] = [:]
        for i in out.nodes.indices {
            if let num = Int(out.nodes[i].label) {
                let nextVal = num + shift
                let nextStr = String(nextVal)
                remap[out.nodes[i].id] = nextStr
                out.nodes[i].id = nextStr
                out.nodes[i].label = nextStr
                out.nodes[i].index = nextVal
            }
        }
        for i in out.edges.indices {
            if let ns = remap[out.edges[i].source] { out.edges[i].source = ns }
            if let nt = remap[out.edges[i].target] { out.edges[i].target = nt }
        }
        return out
    }

    public static func computeStats(_ data: GraphData, isDirected: Bool) -> GraphStats {
        let n = data.nodes.count
        let m = data.edges.count
        guard n > 0 else {
            return GraphStats(nodeCount: 0, edgeCount: 0, componentCount: 0, isTree: false, isForest: false, isDAG: false, isBipartite: true, hasSelfLoops: false, hasMultiEdges: false, minDegree: 0, maxDegree: 0, avgDegree: 0)
        }
        var nodeMap: [String: Int] = [:]
        for (i, node) in data.nodes.enumerated() { nodeMap[node.id] = i }

        var adj = [[Int]](repeating: [], count: n)
        var inDeg = [Int](repeating: 0, count: n)
        var outDeg = [Int](repeating: 0, count: n)
        var hasSelfLoops = false
        var hasMultiEdges = false
        var edgeSet = Set<String>()

        for e in data.edges {
            guard let u = nodeMap[e.source], let v = nodeMap[e.target] else { continue }
            if u == v { hasSelfLoops = true }
            let pairKey = isDirected ? "\(u)->\(v)" : "\(min(u, v))-\(max(u, v))"
            if !edgeSet.insert(pairKey).inserted { hasMultiEdges = true }
            adj[u].append(v)
            outDeg[u] += 1
            inDeg[v] += 1
            if !isDirected && u != v {
                adj[v].append(u)
                outDeg[v] += 1
                inDeg[u] += 1
            }
        }

        var visited = [Bool](repeating: false, count: n)
        var components = 0
        for i in 0..<n where !visited[i] {
            components += 1
            var q = [i]
            visited[i] = true
            while !q.isEmpty {
                let u = q.removeFirst()
                for v in adj[u] where !visited[v] {
                    visited[v] = true
                    q.append(v)
                }
            }
        }

        var color = [Int](repeating: -1, count: n)
        var isBipartite = true
        for i in 0..<n where color[i] == -1 && isBipartite {
            color[i] = 0
            var q = [i]
            while !q.isEmpty && isBipartite {
                let u = q.removeFirst()
                for v in adj[u] {
                    if v == u { isBipartite = false; break }
                    if color[v] == -1 {
                        color[v] = 1 - color[u]
                        q.append(v)
                    } else if color[v] == color[u] {
                        isBipartite = false; break
                    }
                }
            }
        }

        var isDAG = isDirected
        if isDirected {
            var tempIn = inDeg
            var q = (0..<n).filter { tempIn[$0] == 0 }
            var processed = 0
            while !q.isEmpty {
                let u = q.removeFirst()
                processed += 1
                for v in adj[u] {
                    tempIn[v] -= 1
                    if tempIn[v] == 0 { q.append(v) }
                }
            }
            isDAG = (processed == n)
        }

        let isTree = !isDirected && components == 1 && m == n - 1 && !hasSelfLoops
        let isForest = !isDirected && m == n - components && !hasSelfLoops
        let minD = outDeg.min() ?? 0
        let maxD = outDeg.max() ?? 0
        let avgD = Double(outDeg.reduce(0, +)) / Double(n)

        return GraphStats(
            nodeCount: n,
            edgeCount: m,
            componentCount: components,
            isTree: isTree,
            isForest: isForest,
            isDAG: isDAG,
            isBipartite: isBipartite,
            hasSelfLoops: hasSelfLoops,
            hasMultiEdges: hasMultiEdges,
            minDegree: minD,
            maxDegree: maxD,
            avgDegree: (avgD * 100).rounded() / 100
        )
    }
}
