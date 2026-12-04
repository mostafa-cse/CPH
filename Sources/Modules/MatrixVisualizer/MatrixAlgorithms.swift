import Foundation

public enum MatrixAlgorithms {
    private static let mod: Int64 = 1_000_000_007
    private static let compPalette = [
        "#38BDF8", "#10B981", "#F59E0B", "#F43F5E", "#A855F7", "#EC4899", "#14B8A6", "#84CC16"
    ]

    public static func numericValue(_ val: String) -> Double {
        let trimmed = val.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed == "#" { return 0 }
        return Double(trimmed) ?? 0
    }

    public static func resizePreserving(_ item: MatrixGridEntry, newRows: Int, newCols: Int) -> MatrixGridEntry {
        let rMax = max(1, min(100, newRows))
        let cMax = max(1, min(100, newCols))
        let defaultVal = item.kind == .chess ? "." : "0"
        var outCells: [[MatrixCell]] = []
        for r in 0..<rMax {
            var row: [MatrixCell] = []
            for c in 0..<cMax {
                if r < item.cells.count && c < item.cells[r].count {
                    row.append(item.cells[r][c])
                } else {
                    row.append(MatrixCell(val: defaultVal))
                }
            }
            outCells.append(row)
        }
        var next = item
        next.rows = rMax
        next.cols = cMax
        next.cells = outCells
        next.startCells = item.startCells.filter { $0.r < rMax && $0.c < cMax }
        if let end = item.endCell, end.r >= rMax || end.c >= cMax {
            next.endCell = nil
        }
        return next
    }

    // MARK: - Two-Way Input Parsing

    public static func parseBatchInput(
        _ rawText: String,
        into item: MatrixGridEntry,
        mode: MatrixInputMode,
        isOneIndexed: Bool,
        isReversed: Bool
    ) -> MatrixGridEntry {
        var next = item
        next.inputText = rawText
        let defaultVal = item.kind == .chess ? "." : "0"
        next.startCells = []
        next.endCell = nil
        for r in 0..<next.rows {
            for c in 0..<next.cols {
                next.cells[r][c].val = defaultVal
                next.cells[r][c].isWall = false
            }
        }

        let lines = rawText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !lines.isEmpty else { return next }

        let tokenized = lines.map { $0.split { $0.isWhitespace || $0 == "," || $0 == ";" }.map(String.init) }
        var startLine = 0
        var headerDim: (r: Int, c: Int)?

        if mode != .matrix, tokenized.count > 1, tokenized[0].count == 1, let nCount = Int(tokenized[0][0]), nCount > 0, tokenized.count - 1 == nCount {
            startLine = 1
        } else if tokenized.count > 1, tokenized[0].count == 2, let hr = Int(tokenized[0][0]), let hc = Int(tokenized[0][1]), hr > 0, hc > 0 {
            let rest = Array(tokenized.dropFirst())
            if rest.count == hr && rest.allSatisfy({ $0.count == 1 && $0[0].count == hc }) {
                return applyCompactCharGrid(rest.map { $0[0] }, to: next)
            } else if rest.count == hr && rest.allSatisfy({ $0.count == hc }) {
                startLine = 1
                headerDim = (hr, hc)
            } else if rest.count == hc && rest.allSatisfy({ $0.count == 3 }) {
                startLine = 1
            }
        }

        let dataRows = Array(tokenized.dropFirst(startLine))
        guard !dataRows.isEmpty else { return next }

        let isSingleTokRows = dataRows.allSatisfy { $0.count == 1 && $0[0].count >= 2 }
        let hasGridChars = dataRows.contains { $0[0].contains(where: { !"0123456789-".contains($0) }) }
        let isUniformBinary = isSingleTokRows && dataRows.allSatisfy {
            $0[0].count == dataRows[0][0].count && $0[0].allSatisfy({ $0 == "0" || $0 == "1" })
        }
        if isSingleTokRows && (hasGridChars || isUniformBinary) {
            return applyCompactCharGrid(dataRows.map { $0[0] }, to: next)
        }

        let firstLen = dataRows[0].count
        let looksLikeCoords = (firstLen == 2 || firstLen == 3) && dataRows.allSatisfy {
            $0.count == firstLen && Int($0[0]) != nil && Int($0[1]) != nil
        }
        let isUniformMatrix = headerDim != nil ||
            (mode == .matrix && dataRows.allSatisfy { $0.count == firstLen }) ||
            (mode == .auto && dataRows.allSatisfy { $0.count == firstLen } && (firstLen >= 4 || (firstLen >= 2 && !looksLikeCoords)))

        var entries: [(r: Int, c: Int, val: String)] = []
        if isUniformMatrix {
            if let dim = headerDim {
                next = resizePreserving(next, newRows: dim.r, newCols: dim.c)
            } else {
                next = resizePreserving(next, newRows: max(next.rows, dataRows.count), newCols: max(next.cols, firstLen))
            }
            for (r, row) in dataRows.enumerated() {
                for (c, tok) in row.enumerated() {
                    entries.append((r, c, tok))
                }
            }
        } else {
            var minR = Int.max, minC = Int.max
            for toks in dataRows where (toks.count == 2 || toks.count == 3) {
                guard let rr = Int(toks[0]), let cc = Int(toks[1]) else { continue }
                let val = toks.count == 3 ? toks[2] : "1"
                entries.append((rr, cc, val))
                minR = min(minR, rr)
                minC = min(minC, cc)
            }
            if isOneIndexed && minR >= 1 && minC >= 1 {
                entries = entries.map { ($0.r - 1, $0.c - 1, $0.val) }
            }
        }

        let maxR = entries.map(\.r).max() ?? -1
        let maxC = entries.map(\.c).max() ?? -1
        if maxR >= next.rows || maxC >= next.cols {
            next = resizePreserving(next, newRows: max(next.rows, maxR + 1), newCols: max(next.cols, maxC + 1))
        }

        for e in entries where e.r >= 0 && e.c >= 0 {
            let rr = (!isUniformMatrix && isReversed) ? (next.rows - 1 - e.r) : e.r
            let cc = (!isUniformMatrix && isReversed) ? (next.cols - 1 - e.c) : e.c
            if rr >= 0 && rr < next.rows && cc >= 0 && cc < next.cols {
                next.cells[rr][cc].val = e.val
                next.cells[rr][cc].isWall = (e.val == "#")
                if e.val == "S" { next.startCells.append(GridCoord(rr, cc)) }
                if e.val == "E" || e.val == "T" { next.endCell = GridCoord(rr, cc) }
            }
        }
        return next
    }

    private static func applyCompactCharGrid(_ rows: [String], to item: MatrixGridEntry) -> MatrixGridEntry {
        let rCount = min(100, rows.count)
        let cCount = min(100, rows.map(\.count).max() ?? item.cols)
        var next = resizePreserving(item, newRows: rCount, newCols: cCount)
        for (r, line) in rows.prefix(rCount).enumerated() {
            for (c, ch) in line.prefix(cCount).enumerated() {
                let s = String(ch)
                next.cells[r][c].val = s
                next.cells[r][c].isWall = (s == "#")
                if s == "S" { next.startCells.append(GridCoord(r, c)) }
                if s == "E" || s == "T" { next.endCell = GridCoord(r, c) }
            }
        }
        return next
    }

    public static func formatBatchInput(
        _ item: MatrixGridEntry,
        mode: MatrixInputMode,
        isOneIndexed: Bool,
        isReversed: Bool,
        existingInput: String? = nil
    ) -> String {
        let existingText = existingInput ?? item.inputText
        let existingLines = existingText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let existingTokens = existingLines.map { $0.split { $0.isWhitespace || $0 == "," || $0 == ";" }.map(String.init) }
        let existingFirstLen = existingTokens.first?.count ?? 0
        let existingLooksLikeCoords = (existingFirstLen == 2 || existingFirstLen == 3) &&
            existingTokens.allSatisfy { $0.count == existingFirstLen && Int($0[0]) != nil && Int($0[1]) != nil }
        let looksLikeMatrix = !existingLines.isEmpty && (
            (existingFirstLen >= 4 && existingTokens.allSatisfy { $0.count == existingFirstLen }) ||
            (existingFirstLen >= 2 && existingTokens.allSatisfy { $0.count == existingFirstLen } && !existingLooksLikeCoords) ||
            (existingTokens.count >= 2 && existingFirstLen == 2 && existingTokens.dropFirst().allSatisfy { $0.count >= 4 }) ||
            existingTokens.allSatisfy { $0.count == 1 && $0[0].count >= 2 && $0[0].contains(where: { !"0123456789-".contains($0) }) }
        )

        var nonDefaultCount = 0
        for r in 0..<item.rows {
            for c in 0..<item.cols {
                let cell = item.cells[r][c]
                let v = cell.val.trimmingCharacters(in: .whitespacesAndNewlines)
                if cell.isWall || (v != "0" && v != "." && !v.isEmpty) {
                    nonDefaultCount += 1
                }
            }
        }
        guard nonDefaultCount > 0 else { return "" }

        let totalCells = item.rows * item.cols
        let useMatrixFormat = mode == .matrix || looksLikeMatrix || (item.cols >= 4 && nonDefaultCount > max(4, totalCells / 2))

        if useMatrixFormat {
            var lines: [String] = []
            for r in 0..<item.rows {
                lines.append(item.cells[r].map { $0.isWall ? "#" : $0.val }.joined(separator: " "))
            }
            return lines.joined(separator: "\n")
        } else {
            var lines: [String] = []
            for r in 0..<item.rows {
                for c in 0..<item.cols {
                    let cell = item.cells[r][c]
                    let v = cell.val.trimmingCharacters(in: .whitespacesAndNewlines)
                    if cell.isWall || (v != "0" && v != "." && !v.isEmpty) {
                        let baseR = isReversed ? (item.rows - 1 - r) : r
                        let baseC = isReversed ? (item.cols - 1 - c) : c
                        let dispR = isOneIndexed ? baseR + 1 : baseR
                        let dispC = isOneIndexed ? baseC + 1 : baseC
                        lines.append("\(dispR) \(dispC) \(cell.isWall ? "#" : v)")
                    }
                }
            }
            return lines.joined(separator: "\n")
        }
    }

    public static func serializeMatrixIO(_ item: MatrixGridEntry) -> String {
        var lines = ["\(item.rows) \(item.cols)"]
        for r in 0..<item.rows {
            lines.append(item.cells[r].map { $0.isWall ? "#" : $0.val }.joined(separator: " "))
        }
        return lines.joined(separator: "\n")
    }

    public static func exportCpp(_ item: MatrixGridEntry) -> String {
        let allInt = item.cells.allSatisfy { row in
            row.allSatisfy { !$0.isWall && CPBigInt(parsing: $0.val.trimmingCharacters(in: .whitespacesAndNewlines)) != nil }
        }
        if allInt {
            var out = ["vector<vector<long long>> grid = {"]
            for r in 0..<item.rows {
                out.append("    {\(item.cells[r].map { $0.val.trimmingCharacters(in: .whitespacesAndNewlines) }.joined(separator: ", "))},")
            }
            out.append("};")
            return out.joined(separator: "\n")
        } else {
            let allSingleChar = item.cells.allSatisfy { row in
                row.allSatisfy { ($0.isWall ? "#" : ($0.val.isEmpty ? "." : $0.val)).count == 1 }
            }
            if allSingleChar {
                var out = ["vector<string> grid = {"]
                for r in 0..<item.rows {
                    let line = item.cells[r].map { $0.isWall ? "#" : ($0.val.isEmpty ? "." : $0.val) }.joined()
                    out.append("    \"\(line)\",")
                }
                out.append("};")
                return out.joined(separator: "\n")
            } else {
                var out = ["vector<vector<string>> grid = {"]
                for r in 0..<item.rows {
                    let rowItems = item.cells[r].map {
                        let s = ($0.isWall ? "#" : $0.val).replacingOccurrences(of: "\"", with: "\\\"")
                        return "\"\(s)\""
                    }.joined(separator: ", ")
                    out.append("    {\(rowItems)},")
                }
                out.append("};")
                return out.joined(separator: "\n")
            }
        }
    }

    // MARK: - Submatrix Calculator (Arbitrary-Precision BigInt XOR/GCD/Sum)

    public static func computeSubmatrixStats(
        _ item: MatrixGridEntry,
        selected: [GridCoord],
        rangeText: String
    ) -> SubmatrixStats {
        guard !selected.isEmpty else { return .empty }
        var area = 0
        var numericCount = 0
        var intSum = CPBigInt.zero
        var floatSum = 0.0
        var allInts = true
        var xorAcc = CPBigInt.zero
        var gcdAcc = CPBigInt.zero
        var minVal: Double?
        var maxVal: Double?
        var minBig: CPBigInt?
        var maxBig: CPBigInt?

        for coord in selected {
            guard coord.r >= 0, coord.r < item.rows, coord.c >= 0, coord.c < item.cols else { continue }
            let cell = item.cells[coord.r][coord.c]
            area += 1
            if cell.isWall || cell.val == "#" { continue }
            let raw = cell.val.trimmingCharacters(in: .whitespacesAndNewlines)
            if let bi = CPBigInt(parsing: raw) {
                numericCount += 1
                intSum = intSum + bi
                xorAcc = xorAcc ^ bi
                gcdAcc = gcdAcc.isZero ? bi.magnitude : CPBigInt.gcd(gcdAcc, bi)
                minBig = minBig.map { min($0, bi) } ?? bi
                maxBig = maxBig.map { max($0, bi) } ?? bi
                let d = Double(raw) ?? 0
                floatSum += d
                minVal = minVal.map { min($0, d) } ?? d
                maxVal = maxVal.map { max($0, d) } ?? d
            } else if let d = Double(raw) {
                numericCount += 1
                allInts = false
                floatSum += d
                minVal = minVal.map { min($0, d) } ?? d
                maxVal = maxVal.map { max($0, d) } ?? d
            } else {
                allInts = false
            }
        }

        guard area > 0 else { return .empty }
        guard numericCount > 0 else {
            return SubmatrixStats(
                rangeText: rangeText,
                area: area,
                sumText: "-",
                minText: "-",
                maxText: "-",
                avgText: "-",
                xorText: "-",
                gcdText: "-"
            )
        }
        let sumText = allInts ? intSum.description : String(format: "%.4g", floatSum)
        let minT = allInts ? (minBig?.description ?? "-") : (minVal.map { String(format: "%.4g", $0) } ?? "-")
        let maxT = allInts ? (maxBig?.description ?? "-") : (maxVal.map { String(format: "%.4g", $0) } ?? "-")
        let avgVal = (allInts ? (Double(intSum.description) ?? floatSum) : floatSum) / Double(numericCount)
        let avgT = String(format: "%.2f", avgVal)

        return SubmatrixStats(
            rangeText: rangeText,
            area: area,
            sumText: sumText,
            minText: minT,
            maxText: maxT,
            avgText: avgT,
            xorText: allInts ? xorAcc.description : "-",
            gcdText: allInts ? gcdAcc.description : "-"
        )
    }

    // MARK: - Overlays & Algorithms

    public static func computePrefixOverlay(_ item: MatrixGridEntry) -> MatrixAlgoOverlay {
        var pref = Array(repeating: Array(repeating: CPBigInt.zero, count: item.cols), count: item.rows)
        var vals: [[String?]] = Array(repeating: Array(repeating: nil, count: item.cols), count: item.rows)
        for r in 0..<item.rows {
            for c in 0..<item.cols {
                let cur = CPBigInt(parsing: item.cells[r][c].val) ?? CPBigInt(Int(numericValue(item.cells[r][c].val)))
                let top = r > 0 ? pref[r - 1][c] : .zero
                let left = c > 0 ? pref[r][c - 1] : .zero
                let diag = (r > 0 && c > 0) ? pref[r - 1][c - 1] : .zero
                let res = cur + top + left - diag
                pref[r][c] = res
                vals[r][c] = res.description
            }
        }
        return MatrixAlgoOverlay(kind: .prefixSum, values: vals, summaryText: "2D Prefix Sums computed (O(1) query table)")
    }

    public static func computeDiffOverlay(_ item: MatrixGridEntry) -> MatrixAlgoOverlay {
        var vals: [[String?]] = Array(repeating: Array(repeating: nil, count: item.cols), count: item.rows)
        for r in 0..<item.rows {
            for c in 0..<item.cols {
                let a = numericValue(item.cells[r][c].val)
                let top = r > 0 ? numericValue(item.cells[r - 1][c].val) : 0
                let left = c > 0 ? numericValue(item.cells[r][c - 1].val) : 0
                let diag = (r > 0 && c > 0) ? numericValue(item.cells[r - 1][c - 1].val) : 0
                let d = a - top - left + diag
                vals[r][c] = CPNumberFormat.format(d, precision: "%.2g")
            }
        }
        return MatrixAlgoOverlay(kind: .diffArray, values: vals, summaryText: "2D Difference Array")
    }

    public static func applyRangeDelta(_ item: MatrixGridEntry, coords: [GridCoord], delta: Int) -> MatrixGridEntry {
        var next = item
        for p in coords where p.r >= 0 && p.r < next.rows && p.c >= 0 && p.c < next.cols {
            let raw = next.cells[p.r][p.c].val
            if let bi = CPBigInt(parsing: raw) {
                next.cells[p.r][p.c].val = (bi + CPBigInt(delta)).description
            } else {
                let updated = numericValue(raw) + Double(delta)
                next.cells[p.r][p.c].val = CPNumberFormat.format(updated, precision: "%.3g")
            }
        }
        return next
    }

    public static func runKadane2D(_ item: MatrixGridEntry) -> (overlay: MatrixAlgoOverlay, selection: [GridCoord]) {
        let R = item.rows, C = item.cols
        var bestSum = -Double.infinity
        var bestRect = (r1: 0, c1: 0, r2: 0, c2: 0)

        for top in 0..<R {
            var colSum = [Double](repeating: 0, count: C)
            for bottom in top..<R {
                for c in 0..<C { colSum[c] += numericValue(item.cells[bottom][c].val) }
                var cur = 0.0
                var startC = 0
                for c in 0..<C {
                    if cur <= 0 {
                        cur = colSum[c]
                        startC = c
                    } else {
                        cur += colSum[c]
                    }
                    if cur > bestSum {
                        bestSum = cur
                        bestRect = (top, startC, bottom, c)
                    }
                }
            }
        }

        var colors: [[String?]] = Array(repeating: Array(repeating: nil, count: C), count: R)
        var sel: [GridCoord] = []
        for r in bestRect.r1...bestRect.r2 {
            for c in bestRect.c1...bestRect.c2 {
                colors[r][c] = "#10B981"
                sel.append(GridCoord(r, c))
            }
        }
        let sumStr = CPNumberFormat.format(bestSum, precision: "%.2f")
        let overlay = MatrixAlgoOverlay(
            kind: .kadane,
            values: Array(repeating: Array(repeating: nil, count: C), count: R),
            cellColors: colors,
            summaryText: "2D Kadane Max Sum = \(sumStr) [(\(bestRect.r1),\(bestRect.c1))..(\(bestRect.r2),\(bestRect.c2))]"
        )
        return (overlay, sel)
    }

    private static func neighbors(of r: Int, _ c: Int, rows: Int, cols: Int, dirMode: MatrixDirMode) -> [GridCoord] {
        let dirs = dirMode == .four
            ? [(-1, 0), (1, 0), (0, -1), (0, 1)]
            : [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1)]
        return dirs.compactMap { dr, dc in
            let nr = r + dr, nc = c + dc
            guard nr >= 0, nr < rows, nc >= 0, nc < cols else { return nil }
            return GridCoord(nr, nc)
        }
    }

    public static func runBFS(_ item: MatrixGridEntry, dirMode: MatrixDirMode) -> MatrixAlgoOverlay {
        let starts = item.startCells.isEmpty ? [GridCoord(0, 0)] : item.startCells
        let target = item.endCell ?? GridCoord(item.rows - 1, item.cols - 1)
        var dist = Array(repeating: Array(repeating: Int?.none, count: item.cols), count: item.rows)
        var parent = Array(repeating: Array(repeating: GridCoord?.none, count: item.cols), count: item.rows)
        var q: [GridCoord] = []

        for s in starts where s.r >= 0 && s.r < item.rows && s.c >= 0 && s.c < item.cols {
            if !item.cells[s.r][s.c].isWall && dist[s.r][s.c] == nil {
                dist[s.r][s.c] = 0
                q.append(s)
            }
        }
        var head = 0
        while head < q.count {
            let cur = q[head]
            head += 1
            for nxt in neighbors(of: cur.r, cur.c, rows: item.rows, cols: item.cols, dirMode: dirMode) {
                if !item.cells[nxt.r][nxt.c].isWall && dist[nxt.r][nxt.c] == nil {
                    dist[nxt.r][nxt.c] = (dist[cur.r][cur.c] ?? 0) + 1
                    parent[nxt.r][nxt.c] = cur
                    q.append(nxt)
                }
            }
        }

        var path: [GridCoord] = []
        if target.r >= 0 && target.r < item.rows && target.c >= 0 && target.c < item.cols && dist[target.r][target.c] != nil {
            var cur: GridCoord? = target
            while let c = cur {
                path.append(c)
                cur = parent[c.r][c.c]
            }
            path.reverse()
        }
        let vals = dist.map { row in row.map { $0.map(String.init) } }
        let dText = (target.r >= 0 && target.r < item.rows && target.c >= 0 && target.c < item.cols ? dist[target.r][target.c] : nil)
            .map(String.init) ?? "Unreachable"
        return MatrixAlgoOverlay(kind: .bfs, values: vals, path: path, summaryText: "\(dirMode.rawValue)-Dir BFS: Dist = \(dText) | Visited = \(q.count)")
    }

    public static func runDijkstra(_ item: MatrixGridEntry, dirMode: MatrixDirMode) -> MatrixAlgoOverlay {
        let starts = item.startCells.isEmpty ? [GridCoord(0, 0)] : item.startCells
        let target = item.endCell ?? GridCoord(item.rows - 1, item.cols - 1)
        var dist = Array(repeating: Array(repeating: Double.infinity, count: item.cols), count: item.rows)
        var parent = Array(repeating: Array(repeating: GridCoord?.none, count: item.cols), count: item.rows)
        var pq: [(r: Int, c: Int, d: Double)] = []

        for s in starts where s.r >= 0 && s.r < item.rows && s.c >= 0 && s.c < item.cols && !item.cells[s.r][s.c].isWall {
            let w0 = max(0, numericValue(item.cells[s.r][s.c].val))
            dist[s.r][s.c] = w0
            pq.append((s.r, s.c, w0))
        }
        while !pq.isEmpty {
            pq.sort { $0.d < $1.d }
            let cur = pq.removeFirst()
            if cur.d > dist[cur.r][cur.c] { continue }
            for nxt in neighbors(of: cur.r, cur.c, rows: item.rows, cols: item.cols, dirMode: dirMode) {
                if item.cells[nxt.r][nxt.c].isWall { continue }
                let nd = cur.d + max(0, numericValue(item.cells[nxt.r][nxt.c].val))
                if nd < dist[nxt.r][nxt.c] {
                    dist[nxt.r][nxt.c] = nd
                    parent[nxt.r][nxt.c] = GridCoord(cur.r, cur.c)
                    pq.append((nxt.r, nxt.c, nd))
                }
            }
        }
        var path: [GridCoord] = []
        let targetInBounds = target.r >= 0 && target.r < item.rows && target.c >= 0 && target.c < item.cols
        if targetInBounds && dist[target.r][target.c].isFinite {
            var cur: GridCoord? = target
            while let c = cur {
                path.append(c)
                cur = parent[c.r][c.c]
            }
            path.reverse()
        }
        let vals = dist.map { row in row.map { $0.isFinite ? CPNumberFormat.format($0, precision: "%.2g") : nil } }
        let ans = targetInBounds ? dist[target.r][target.c] : .infinity
        return MatrixAlgoOverlay(kind: .dijkstra, values: vals, path: path, summaryText: "\(dirMode.rawValue)-Dir Dijkstra: Cost = \(ans.isFinite ? CPNumberFormat.format(ans, precision: "%.4g") : "Unreachable")")
    }

    public static func runComponents(_ item: MatrixGridEntry, dirMode: MatrixDirMode) -> MatrixAlgoOverlay {
        var vals: [[String?]] = Array(repeating: Array(repeating: nil, count: item.cols), count: item.rows)
        var colors: [[String?]] = Array(repeating: Array(repeating: nil, count: item.cols), count: item.rows)
        var count = 0
        var maxSize = 0
        for r in 0..<item.rows {
            for c in 0..<item.cols where !item.cells[r][c].isWall && vals[r][c] == nil {
                count += 1
                let hex = compPalette[(count - 1) % compPalette.count]
                var q = [GridCoord(r, c)]
                vals[r][c] = "#\(count)"
                colors[r][c] = hex
                var head = 0
                while head < q.count {
                    let cur = q[head]; head += 1
                    for nxt in neighbors(of: cur.r, cur.c, rows: item.rows, cols: item.cols, dirMode: dirMode) {
                        if !item.cells[nxt.r][nxt.c].isWall && vals[nxt.r][nxt.c] == nil {
                            vals[nxt.r][nxt.c] = "#\(count)"
                            colors[nxt.r][nxt.c] = hex
                            q.append(nxt)
                        }
                    }
                }
                maxSize = max(maxSize, q.count)
            }
        }
        return MatrixAlgoOverlay(kind: .components, values: vals, cellColors: colors, summaryText: "\(dirMode.rawValue)-Dir Components: \(count) | Max Size: \(maxSize)")
    }

    public static func runDPMinPath(_ item: MatrixGridEntry) -> MatrixAlgoOverlay {
        var dp = Array(repeating: Array(repeating: Double.infinity, count: item.cols), count: item.rows)
        var parent = Array(repeating: Array(repeating: GridCoord?.none, count: item.cols), count: item.rows)
        for r in 0..<item.rows {
            for c in 0..<item.cols where !item.cells[r][c].isWall {
                let w = numericValue(item.cells[r][c].val)
                if r == 0 && c == 0 {
                    dp[r][c] = w
                } else {
                    let top = r > 0 ? dp[r - 1][c] : .infinity
                    let left = c > 0 ? dp[r][c - 1] : .infinity
                    if top <= left && top.isFinite {
                        dp[r][c] = top + w
                        parent[r][c] = GridCoord(r - 1, c)
                    } else if left.isFinite {
                        dp[r][c] = left + w
                        parent[r][c] = GridCoord(r, c - 1)
                    }
                }
            }
        }
        var path: [GridCoord] = []
        let ans = dp[item.rows - 1][item.cols - 1]
        if ans.isFinite {
            var cur: GridCoord? = GridCoord(item.rows - 1, item.cols - 1)
            while let c = cur {
                path.append(c)
                cur = parent[c.r][c.c]
            }
            path.reverse()
        }
        let vals = dp.map { row in row.map { $0.isFinite ? CPNumberFormat.format($0, precision: "%.3g") : nil } }
        return MatrixAlgoOverlay(kind: .dpMinPath, values: vals, path: path, summaryText: "DP Min Path Sum = \(ans.isFinite ? CPNumberFormat.format(ans, precision: "%.4g") : "Blocked")")
    }

    public static func runDPWays(_ item: MatrixGridEntry) -> MatrixAlgoOverlay {
        var dp = Array(repeating: Array(repeating: Int64(0), count: item.cols), count: item.rows)
        for r in 0..<item.rows {
            for c in 0..<item.cols {
                if item.cells[r][c].isWall { dp[r][c] = 0; continue }
                if r == 0 && c == 0 { dp[r][c] = 1 }
                else {
                    let t = r > 0 ? dp[r - 1][c] : 0
                    let l = c > 0 ? dp[r][c - 1] : 0
                    dp[r][c] = (t + l) % mod
                }
            }
        }
        let vals = dp.map { row in row.map { String($0) } }
        return MatrixAlgoOverlay(kind: .dpWays, values: vals, summaryText: "DP Paths (mod 10⁹+7) = \(dp[item.rows - 1][item.cols - 1])")
    }

    public static func runSpiralOverlay(_ item: MatrixGridEntry) -> MatrixAlgoOverlay {
        var vals: [[String?]] = Array(repeating: Array(repeating: nil, count: item.cols), count: item.rows)
        var path: [GridCoord] = []
        var top = 0, bottom = item.rows - 1, left = 0, right = item.cols - 1
        var step = 1
        while top <= bottom && left <= right {
            for c in left...right { vals[top][c] = "\(step)"; step += 1; path.append(GridCoord(top, c)) }
            top += 1
            if top <= bottom {
                for r in top...bottom { vals[r][right] = "\(step)"; step += 1; path.append(GridCoord(r, right)) }
            }
            right -= 1
            if top <= bottom && left <= right {
                for c in stride(from: right, through: left, by: -1) { vals[bottom][c] = "\(step)"; step += 1; path.append(GridCoord(bottom, c)) }
                bottom -= 1
            }
            if top <= bottom && left <= right {
                for r in stride(from: bottom, through: top, by: -1) { vals[r][left] = "\(step)"; step += 1; path.append(GridCoord(r, left)) }
                left += 1
            }
        }
        return MatrixAlgoOverlay(kind: .spiral, values: vals, path: path, summaryText: "Spiral Traversal: 1 → \(item.rows * item.cols)")
    }

    public static func runRingLayersOverlay(_ item: MatrixGridEntry) -> MatrixAlgoOverlay {
        var vals: [[String?]] = Array(repeating: Array(repeating: nil, count: item.cols), count: item.rows)
        var colors: [[String?]] = Array(repeating: Array(repeating: nil, count: item.cols), count: item.rows)
        var maxLayer = 0
        for r in 0..<item.rows {
            for c in 0..<item.cols {
                let layer = min(r, c, item.rows - 1 - r, item.cols - 1 - c)
                vals[r][c] = "L\(layer)"
                colors[r][c] = compPalette[layer % compPalette.count]
                maxLayer = max(maxLayer, layer)
            }
        }
        return MatrixAlgoOverlay(kind: .rings, values: vals, cellColors: colors, summaryText: "Concentric Rings: L0–L\(maxLayer)")
    }

    // MARK: - Matrix Transforms & Maze

    public static func rotateCW(_ item: MatrixGridEntry) -> MatrixGridEntry {
        var outCells = Array(repeating: Array(repeating: MatrixCell(), count: item.rows), count: item.cols)
        for r in 0..<item.rows {
            for c in 0..<item.cols {
                outCells[c][item.rows - 1 - r] = item.cells[r][c]
            }
        }
        var next = item
        next.rows = item.cols
        next.cols = item.rows
        next.cells = outCells
        return next
    }

    public static func transpose(_ item: MatrixGridEntry) -> MatrixGridEntry {
        var outCells = Array(repeating: Array(repeating: MatrixCell(), count: item.rows), count: item.cols)
        for r in 0..<item.rows {
            for c in 0..<item.cols {
                outCells[c][r] = item.cells[r][c]
            }
        }
        var next = item
        next.rows = item.cols
        next.cols = item.rows
        next.cells = outCells
        return next
    }

    public static func flipH(_ item: MatrixGridEntry) -> MatrixGridEntry {
        var next = item
        next.cells = item.cells.map { $0.reversed() }
        return next
    }

    public static func flipV(_ item: MatrixGridEntry) -> MatrixGridEntry {
        var next = item
        next.cells = item.cells.reversed()
        return next
    }

    public static func fillRandom(_ item: MatrixGridEntry) -> MatrixGridEntry {
        var next = item
        for r in 0..<next.rows {
            for c in 0..<next.cols {
                next.cells[r][c].val = String(Int.random(in: -9...25))
                next.cells[r][c].isWall = false
            }
        }
        return next
    }

    public static func generateMaze(_ item: MatrixGridEntry) -> MatrixGridEntry {
        var next = item
        for r in 0..<next.rows {
            for c in 0..<next.cols {
                let wall = (r == 0 && c == 0) || (r == next.rows - 1 && c == next.cols - 1) ? false : Double.random(in: 0...1) < 0.28
                next.cells[r][c].isWall = wall
                next.cells[r][c].val = wall ? "#" : "."
            }
        }
        next.cells[0][0].val = "S"
        next.cells[next.rows - 1][next.cols - 1].val = "E"
        next.startCells = [GridCoord(0, 0)]
        next.endCell = GridCoord(next.rows - 1, next.cols - 1)
        return next
    }
}
