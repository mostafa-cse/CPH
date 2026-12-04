import Foundation

public enum ChessSolvers {
    private static let knightDirs = [(-2, -1), (-2, 1), (-1, -2), (-1, 2), (1, -2), (1, 2), (2, -1), (2, 1)]
    private static let kingDirs = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]
    private static let rookDirs = [(-1, 0), (1, 0), (0, -1), (0, 1)]
    private static let bishopDirs = [(-1, -1), (-1, 1), (1, -1), (1, 1)]
    private static let pawnCaptureDirs = [(-1, -1), (-1, 1)]
    private static let pawnMoveDirs = [(-1, 0), (-1, -1), (-1, 1)]

    public static func resizePreserving(_ board: ChessBoardEntry, rows: Int, cols: Int) -> ChessBoardEntry {
        let nr = max(1, min(30, rows))
        let nc = max(1, min(30, cols))
        var out = Array(repeating: Array(repeating: ChessSquare(), count: nc), count: nr)
        for r in 0..<min(nr, board.rows) {
            for c in 0..<min(nc, board.cols) {
                out[r][c] = board.squares[r][c]
            }
        }
        var next = board
        next.rows = nr
        next.cols = nc
        next.squares = out
        return next
    }

    public static func algebraicNotation(r: Int, c: Int, rows: Int) -> String {
        let colChar = c < 26 ? String(UnicodeScalar(97 + c)!) : "c\(c)"
        return "\(colChar)\(rows - r)"
    }

    public static func serializeBoard(_ board: ChessBoardEntry) -> String {
        var lines = ["\(board.rows) \(board.cols)"]
        for r in 0..<board.rows {
            let rowStr = board.squares[r].map { $0.piece?.rawValue ?? "." }.joined()
            lines.append(rowStr)
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Two-Way Board / FEN / Algebraic Parser

    public static func parseInput(
        _ rawText: String,
        into board: ChessBoardEntry,
        mode: ChessInputMode,
        isOneIndexed: Bool,
        isReversed: Bool
    ) -> ChessBoardEntry {
        var next = board
        next.inputText = rawText

        let lines = rawText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !$0.hasPrefix("//") }

        guard !lines.isEmpty else {
            next.squares = Array(repeating: Array(repeating: ChessSquare(), count: next.cols), count: next.rows)
            return next
        }

        // FEN detection (single line with '/')
        if lines.count == 1, let firstTok = lines[0].split(whereSeparator: \.isWhitespace).first, firstTok.contains("/") {
            if let fenBoard = parseFEN(String(firstTok), template: next) {
                return fenBoard
            }
        }

        let tokenized = lines.map { $0.split { $0.isWhitespace || $0 == "," || $0 == ";" }.map(String.init) }
        var startLine = 0
        var headerDim: (r: Int, c: Int)?

        if mode != .board, tokenized.count > 1, tokenized[0].count == 1, let n = Int(tokenized[0][0]), n > 0, tokenized.count - 1 == n {
            startLine = 1
        } else if tokenized.count > 1, tokenized[0].count == 2, let hr = Int(tokenized[0][0]), let hc = Int(tokenized[0][1]), hr > 0, hc > 0 {
            let rest = Array(tokenized.dropFirst())
            if rest.count == hr && (rest.allSatisfy { $0.count == 1 && $0[0].count == hc } || rest.allSatisfy { $0.count == hc }) {
                startLine = 1
                headerDim = (hr, hc)
            } else if rest.count == hc {
                startLine = 1
            }
        }

        let dataRows = Array(tokenized.dropFirst(startLine))
        guard !dataRows.isEmpty else { return next }

        // Compact single-string rows e.g. "..#..N.."
        if dataRows.allSatisfy({ $0.count == 1 && $0[0].count >= 2 }) {
            let nr = min(30, headerDim?.r ?? dataRows.count)
            let nc = min(30, headerDim?.c ?? (dataRows.map { $0[0].count }.max() ?? next.cols))
            next = resizePreserving(next, rows: nr, cols: nc)
            for r in 0..<nr {
                for c in 0..<nc { next.squares[r][c] = ChessSquare() }
                let rowChars = Array(dataRows[r][0])
                for c in 0..<min(nc, rowChars.count) {
                    next.squares[r][c].piece = piece(from: String(rowChars[c]))
                }
            }
            return next
        }

        let firstLen = dataRows[0].count
        let isUniform = headerDim != nil || (mode == .board && dataRows.allSatisfy { $0.count == firstLen }) ||
            (dataRows.allSatisfy { $0.count == firstLen } && firstLen >= 4)

        if isUniform {
            let nr = min(30, headerDim?.r ?? dataRows.count)
            let nc = min(30, headerDim?.c ?? firstLen)
            next = resizePreserving(next, rows: nr, cols: nc)
            for r in 0..<nr where r < dataRows.count {
                for c in 0..<nc {
                    let tok = c < dataRows[r].count ? dataRows[r][c] : "."
                    next.squares[r][c] = ChessSquare(piece: piece(from: tok))
                }
            }
            return next
        }

        // Sparse coordinates: "r c N", "d5 Q", "f2 #"
        var numEntries: [(r: Int, c: Int, p: ChessPieceKind)] = []
        var algEntries: [(col: Int, rank: Int, p: ChessPieceKind)] = []
        var minR = Int.max, minC = Int.max

        for toks in dataRows {
            if (toks.count == 2 || toks.count == 3), let rr = Int(toks[0]), let cc = Int(toks[1]) {
                let pk = toks.count == 3 ? (piece(from: toks[2]) ?? .knight) : .knight
                numEntries.append((rr, cc, pk))
                minR = min(minR, rr); minC = min(minC, cc)
            } else if let m = parseAlgebraicSquare(toks[0]) {
                let pk = toks.count >= 2 ? (piece(from: toks[1]) ?? .knight) : .knight
                algEntries.append((m.col, m.rank, pk))
            } else if toks.count >= 2, let m = parseAlgebraicSquare(toks[1]) {
                let pk = piece(from: toks[0]) ?? .knight
                algEntries.append((m.col, m.rank, pk))
            }
        }

        let sub1 = isOneIndexed && minR >= 1 && minC >= 1
        var neededR = next.rows
        var neededC = next.cols
        for e in numEntries {
            neededR = max(neededR, (sub1 ? e.r - 1 : e.r) + 1)
            neededC = max(neededC, (sub1 ? e.c - 1 : e.c) + 1)
        }
        for a in algEntries {
            neededR = max(neededR, a.rank)
            neededC = max(neededC, a.col + 1)
        }
        let finalR = min(30, neededR)
        let finalC = min(30, neededC)
        next = ChessBoardEntry(id: next.id, name: next.name, rows: finalR, cols: finalC, offsetX: next.offsetX, offsetY: next.offsetY, inputText: rawText)

        for e in numEntries {
            let r0 = sub1 ? e.r - 1 : e.r
            let c0 = sub1 ? e.c - 1 : e.c
            let rr = isReversed ? (finalR - 1 - r0) : r0
            let cc = isReversed ? (finalC - 1 - c0) : c0
            if rr >= 0 && rr < finalR && cc >= 0 && cc < finalC {
                next.squares[rr][cc].piece = e.p
            }
        }
        for a in algEntries {
            let cc = isReversed ? (finalC - 1 - a.col) : a.col
            let rr = isReversed ? (a.rank - 1) : (finalR - a.rank)
            if rr >= 0 && rr < finalR && cc >= 0 && cc < finalC {
                next.squares[rr][cc].piece = a.p
            }
        }
        return next
    }

    private static func parseAlgebraicSquare(_ s: String) -> (col: Int, rank: Int)? {
        let lower = s.lowercased()
        guard let first = lower.first, first >= "a", first <= "z",
              let rank = Int(lower.dropFirst()), rank >= 1 else { return nil }
        return (Int(first.asciiValue! - 97), rank)
    }

    public static func parseFEN(_ rankField: String, template: ChessBoardEntry) -> ChessBoardEntry? {
        let ranks = rankField.split(separator: "/").map(String.init)
        guard !ranks.isEmpty else { return nil }
        var rowsTokens: [[String]] = []
        var maxCols = 0
        for rank in ranks {
            var row: [String] = []
            var i = rank.startIndex
            while i < rank.endIndex {
                let ch = rank[i]
                if ch.isNumber {
                    var numStr = ""
                    while i < rank.endIndex && rank[i].isNumber {
                        numStr.append(rank[i])
                        i = rank.index(after: i)
                    }
                    let count = min(30, Int(numStr) ?? 0)
                    row.append(contentsOf: Array(repeating: ".", count: count))
                    continue
                } else if "pnbrqkPNBRQK".contains(ch) {
                    row.append(String(ch).uppercased())
                } else {
                    return nil
                }
                i = rank.index(after: i)
            }
            maxCols = max(maxCols, row.count)
            rowsTokens.append(row)
        }

        let nr = max(1, min(30, rowsTokens.count))
        let nc = max(1, min(30, maxCols))
        let preservedInput = template.inputText.isEmpty ? rankField : template.inputText
        var out = ChessBoardEntry(id: template.id, name: template.name, rows: nr, cols: nc, offsetX: template.offsetX, offsetY: template.offsetY, inputText: preservedInput)
        for r in 0..<nr {
            for c in 0..<min(nc, rowsTokens[r].count) {
                out.squares[r][c].piece = piece(from: rowsTokens[r][c])
            }
        }
        return out
    }

    private static func piece(from token: String) -> ChessPieceKind? {
        let u = token.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if u == "." || u == "0" || u == "_" { return nil }
        return ChessPieceKind(rawValue: u)
    }

    // MARK: - Attack Map

    public static func computeAttackMap(_ board: ChessBoardEntry) -> ChessAttackStats {
        var attacked = Array(repeating: Array(repeating: false, count: board.cols), count: board.rows)
        var pieceCount = 0
        var wallCount = 0

        for r in 0..<board.rows {
            for c in 0..<board.cols {
                guard let p = board.squares[r][c].piece else { continue }
                if p == .wall { wallCount += 1; continue }
                pieceCount += 1

                switch p {
                case .knight:
                    for (dr, dc) in knightDirs { markIfOpen(r + dr, c + dc, board, &attacked) }
                case .king:
                    for (dr, dc) in kingDirs { markIfOpen(r + dr, c + dc, board, &attacked) }
                case .pawn:
                    for (dr, dc) in pawnCaptureDirs { markIfOpen(r + dr, c + dc, board, &attacked) }
                case .rook:
                    raycast(from: (r, c), dirs: rookDirs, board: board, attacked: &attacked)
                case .bishop:
                    raycast(from: (r, c), dirs: bishopDirs, board: board, attacked: &attacked)
                case .queen:
                    raycast(from: (r, c), dirs: kingDirs, board: board, attacked: &attacked)
                case .wall:
                    break
                }
            }
        }

        var attackedCount = 0
        var safeCount = 0
        for r in 0..<board.rows {
            for c in 0..<board.cols where board.squares[r][c].piece != .wall {
                if attacked[r][c] { attackedCount += 1 } else { safeCount += 1 }
            }
        }
        return ChessAttackStats(attackedMap: attacked, pieceCount: pieceCount, wallCount: wallCount, attackedCount: attackedCount, safeCount: safeCount)
    }

    private static func markIfOpen(_ r: Int, _ c: Int, _ board: ChessBoardEntry, _ attacked: inout [[Bool]]) {
        guard r >= 0, r < board.rows, c >= 0, c < board.cols else { return }
        if board.squares[r][c].piece != .wall { attacked[r][c] = true }
    }

    private static func raycast(from origin: (Int, Int), dirs: [(Int, Int)], board: ChessBoardEntry, attacked: inout [[Bool]]) {
        for (dr, dc) in dirs {
            var nr = origin.0 + dr, nc = origin.1 + dc
            while nr >= 0, nr < board.rows, nc >= 0, nc < board.cols {
                if board.squares[nr][nc].piece == .wall { break }
                attacked[nr][nc] = true
                if board.squares[nr][nc].piece != nil { break }
                nr += dr; nc += dc
            }
        }
    }

    // MARK: - Piece BFS & Path Trace

    public static func computePieceBFS(
        board: ChessBoardEntry,
        starts: [GridCoord],
        pieceType: ChessPieceKind
    ) -> ChessBFSResult {
        var dist = Array(repeating: Array(repeating: Int?.none, count: board.cols), count: board.rows)
        var parents = Array(repeating: Array(repeating: GridCoord?.none, count: board.cols), count: board.rows)
        var q: [GridCoord] = []

        for s in starts where s.r >= 0 && s.r < board.rows && s.c >= 0 && s.c < board.cols {
            if board.squares[s.r][s.c].piece != .wall && dist[s.r][s.c] == nil {
                dist[s.r][s.c] = 0
                q.append(s)
            }
        }

        let isSliding = pieceType == .rook || pieceType == .bishop || pieceType == .queen
        let dirs: [(Int, Int)] = {
            switch pieceType {
            case .knight: return knightDirs
            case .king: return kingDirs
            case .pawn: return pawnMoveDirs
            case .rook: return rookDirs
            case .bishop: return bishopDirs
            case .queen, .wall: return kingDirs
            }
        }()

        var head = 0
        while head < q.count {
            let cur = q[head]; head += 1
            let nextD = (dist[cur.r][cur.c] ?? 0) + 1
            if !isSliding {
                for (dr, dc) in dirs {
                    let nr = cur.r + dr, nc = cur.c + dc
                    guard nr >= 0, nr < board.rows, nc >= 0, nc < board.cols else { continue }
                    if board.squares[nr][nc].piece == .wall { continue }
                    if dist[nr][nc] == nil {
                        dist[nr][nc] = nextD
                        parents[nr][nc] = cur
                        q.append(GridCoord(nr, nc))
                    }
                }
            } else {
                for (dr, dc) in dirs {
                    var nr = cur.r + dr, nc = cur.c + dc
                    while nr >= 0, nr < board.rows, nc >= 0, nc < board.cols {
                        let p = board.squares[nr][nc].piece
                        if p == .wall { break }
                        if p != nil && dist[nr][nc] != 0 { break }
                        if dist[nr][nc] == nil {
                            dist[nr][nc] = nextD
                            parents[nr][nc] = cur
                            q.append(GridCoord(nr, nc))
                        }
                        nr += dr; nc += dc
                    }
                }
            }
        }

        var reachable = 0, traversable = 0
        for r in 0..<board.rows {
            for c in 0..<board.cols where board.squares[r][c].piece != .wall {
                traversable += 1
                if dist[r][c] != nil { reachable += 1 }
            }
        }
        return ChessBFSResult(piece: pieceType, distances: dist, parents: parents, reachableCount: reachable, traversableCount: traversable, path: [])
    }

    public static func tracePath(to target: GridCoord, bfs: ChessBFSResult) -> [GridCoord] {
        guard target.r >= 0, target.r < bfs.distances.count,
              target.c >= 0, target.c < bfs.distances[target.r].count,
              bfs.distances[target.r][target.c] != nil else { return [] }
        var path: [GridCoord] = []
        var cur: GridCoord? = target
        while let c = cur {
            path.append(c)
            cur = bfs.parents[c.r][c.c]
        }
        return path.reversed()
    }

    // MARK: - N-Queens (Obstacle-Aware)

    public static func solveNQueens(_ board: ChessBoardEntry) -> [[Int]] {
        let n = board.rows
        guard board.rows == board.cols, n <= 12 else { return [] }
        var solutions: [[Int]] = []
        var cols = Set<Int>()
        var d1 = Set<Int>()
        var d2 = Set<Int>()
        var cur = Array(repeating: -1, count: n)

        func backtrack(_ r: Int) {
            if r == n {
                solutions.append(cur)
                return
            }
            for c in 0..<n {
                if board.squares[r][c].piece == .wall { continue }
                if !cols.contains(c) && !d1.contains(r - c) && !d2.contains(r + c) {
                    cols.insert(c); d1.insert(r - c); d2.insert(r + c)
                    cur[r] = c
                    backtrack(r + 1)
                    cols.remove(c); d1.remove(r - c); d2.remove(r + c)
                    cur[r] = -1
                }
            }
        }
        backtrack(0)
        return solutions
    }

    // MARK: - Max Non-Attacking Rooks (Bipartite Segment Matching)

    public static func solveMaxRooks(_ board: ChessBoardEntry) -> [GridCoord] {
        let R = board.rows, C = board.cols
        var rowSeg = Array(repeating: Array(repeating: -1, count: C), count: R)
        var colSeg = Array(repeating: Array(repeating: -1, count: C), count: R)
        var numRowSegs = 0, numColSegs = 0

        for r in 0..<R {
            var inSeg = false
            for c in 0..<C {
                if board.squares[r][c].piece == .wall { inSeg = false }
                else {
                    if !inSeg { numRowSegs += 1; inSeg = true }
                    rowSeg[r][c] = numRowSegs - 1
                }
            }
        }
        for c in 0..<C {
            var inSeg = false
            for r in 0..<R {
                if board.squares[r][c].piece == .wall { inSeg = false }
                else {
                    if !inSeg { numColSegs += 1; inSeg = true }
                    colSeg[r][c] = numColSegs - 1
                }
            }
        }

        var adj = [[(cs: Int, r: Int, c: Int)]](repeating: [], count: numRowSegs)
        for r in 0..<R {
            for c in 0..<C where board.squares[r][c].piece != .wall {
                adj[rowSeg[r][c]].append((colSeg[r][c], r, c))
            }
        }

        var matchCol: [(rs: Int, r: Int, c: Int)?] = Array(repeating: nil, count: numColSegs)
        func dfs(_ u: Int, _ vis: inout [Bool]) -> Bool {
            for e in adj[u] where !vis[e.cs] {
                vis[e.cs] = true
                if matchCol[e.cs] == nil || dfs(matchCol[e.cs]!.rs, &vis) {
                    matchCol[e.cs] = (u, e.r, e.c)
                    return true
                }
            }
            return false
        }
        for u in 0..<numRowSegs {
            var vis = [Bool](repeating: false, count: numColSegs)
            _ = dfs(u, &vis)
        }
        return matchCol.compactMap { $0.map { GridCoord($0.r, $0.c) } }
    }

    // MARK: - Warnsdorff's Knight's Tour (Obstacle-Aware)

    public static func solveKnightsTour(_ board: ChessBoardEntry, start: GridCoord? = nil) -> (moves: [GridCoord], traversable: Int, isClosed: Bool) {
        let N = board.rows, M = board.cols
        var visited = Array(repeating: Array(repeating: 0, count: M), count: N)
        var traversable = 0
        var firstOpen: GridCoord?
        var firstKnight: GridCoord?

        for r in 0..<N {
            for c in 0..<M {
                if board.squares[r][c].piece == .wall {
                    visited[r][c] = -1
                } else {
                    traversable += 1
                    if firstOpen == nil { firstOpen = GridCoord(r, c) }
                    if board.squares[r][c].piece == .knight && firstKnight == nil { firstKnight = GridCoord(r, c) }
                }
            }
        }

        guard traversable > 0 else { return ([], 0, false) }
        let seed: GridCoord = {
            if let s = start, s.r >= 0, s.r < N, s.c >= 0, s.c < M, visited[s.r][s.c] == 0 { return s }
            return firstKnight ?? firstOpen!
        }()

        func degree(_ r: Int, _ c: Int) -> Int {
            var count = 0
            for (dr, dc) in knightDirs {
                let nr = r + dr, nc = c + dc
                if nr >= 0 && nr < N && nc >= 0 && nc < M && visited[nr][nc] == 0 { count += 1 }
            }
            return count
        }

        var cur = seed
        visited[cur.r][cur.c] = 1
        var moves = [cur]

        let centerR = Double(N - 1) * 0.5
        let centerC = Double(M - 1) * 0.5

        for step in 2...max(2, traversable) {
            if traversable < 2 { break }
            var bestDeg = Int.max
            var bestCenterDistSq = -1.0
            var nextSq: GridCoord?
            for (dr, dc) in knightDirs {
                let nr = cur.r + dr, nc = cur.c + dc
                if nr >= 0 && nr < N && nc >= 0 && nc < M && visited[nr][nc] == 0 {
                    let d = degree(nr, nc)
                    let drC = Double(nr) - centerR
                    let dcC = Double(nc) - centerC
                    let centerDistSq = drC * drC + dcC * dcC
                    if d < bestDeg || (d == bestDeg && centerDistSq > bestCenterDistSq) {
                        bestDeg = d
                        bestCenterDistSq = centerDistSq
                        nextSq = GridCoord(nr, nc)
                    }
                }
            }
            guard let nxt = nextSq else { break }
            visited[nxt.r][nxt.c] = step
            moves.append(nxt)
            cur = nxt
        }

        var isClosed = false
        if moves.count == traversable && moves.count > 1 {
            let s = moves[0], e = moves.last!
            isClosed = knightDirs.contains { e.r + $0.0 == s.r && e.c + $0.1 == s.c }
        }
        return (moves, traversable, isClosed)
    }

    // MARK: - Transforms

    public static func rotate90CW(_ board: ChessBoardEntry) -> ChessBoardEntry {
        var out = Array(repeating: Array(repeating: ChessSquare(), count: board.rows), count: board.cols)
        for r in 0..<board.rows {
            for c in 0..<board.cols {
                out[c][board.rows - 1 - r] = board.squares[r][c]
            }
        }
        var next = board
        next.rows = board.cols
        next.cols = board.rows
        next.squares = out
        return next
    }

    public static func flipH(_ board: ChessBoardEntry) -> ChessBoardEntry {
        var next = board
        next.squares = board.squares.map { $0.reversed() }
        return next
    }
}
