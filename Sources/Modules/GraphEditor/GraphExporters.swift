import Foundation

/// Exports Graph Editor structures to C++20, Python, LeetCode 2D arrays, and normalized CP input.
public enum GraphExporters {
    public static func toCppAdjacencyList(_ data: GraphData, settings: GraphSettings) -> String {
        let n = data.nodes.count
        var idxMap: [String: Int] = [:]
        for (i, node) in data.nodes.enumerated() { idxMap[node.id] = i }

        let vecSize = settings.isZeroIndexed ? n : n + 1
        var lines: [String] = []
        if settings.isWeighted {
            lines.append("int n = \(n);")
            lines.append("vector<vector<pair<int, long long>>> adj(\(vecSize));")
            for e in data.edges {
                guard let u = idxMap[e.source], let v = idxMap[e.target] else { continue }
                let w = Int64(e.numericWeight ?? 1)
                let du = settings.isZeroIndexed ? u : u + 1
                let dv = settings.isZeroIndexed ? v : v + 1
                lines.append("adj[\(du)].push_back({\(dv), \(w)});")
                if !settings.isDirected && du != dv {
                    lines.append("adj[\(dv)].push_back({\(du), \(w)});")
                }
            }
        } else {
            lines.append("int n = \(n);")
            lines.append("vector<vector<int>> adj(\(vecSize));")
            for e in data.edges {
                guard let u = idxMap[e.source], let v = idxMap[e.target] else { continue }
                let du = settings.isZeroIndexed ? u : u + 1
                let dv = settings.isZeroIndexed ? v : v + 1
                lines.append("adj[\(du)].push_back(\(dv));")
                if !settings.isDirected && du != dv {
                    lines.append("adj[\(dv)].push_back(\(du));")
                }
            }
        }
        return lines.joined(separator: "\n")
    }

    public static func toPythonAdjacencyList(_ data: GraphData, settings: GraphSettings) -> String {
        var lines = ["from collections import defaultdict", "adj = defaultdict(list)"]
        let labelMap = Dictionary(uniqueKeysWithValues: data.nodes.map { ($0.id, $0.label) })
        for e in data.edges {
            let u = labelMap[e.source] ?? e.source
            let v = labelMap[e.target] ?? e.target
            if settings.isWeighted, let w = e.weight {
                lines.append("adj[\(pyToken(u))].append((\(pyToken(v)), \(w)))")
                if !settings.isDirected && u != v {
                    lines.append("adj[\(pyToken(v))].append((\(pyToken(u)), \(w)))")
                }
            } else {
                lines.append("adj[\(pyToken(u))].append(\(pyToken(v)))")
                if !settings.isDirected && u != v {
                    lines.append("adj[\(pyToken(v))].append(\(pyToken(u)))")
                }
            }
        }
        return lines.joined(separator: "\n")
    }

    private static func pyToken(_ s: String) -> String {
        Int(s) != nil ? s : "\"\(s)\""
    }
}
