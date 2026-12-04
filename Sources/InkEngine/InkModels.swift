import Foundation
import Observation
import SwiftUI

public enum InkToolKind: String, CaseIterable, Codable, Sendable, Identifiable {
    case none
    case fountainPen
    case ballpointPen
    case pencil
    case highlighter
    case eraser
    case lasso
    case tape
    case laser

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .none: return "Pointer"
        case .fountainPen: return "Fountain"
        case .ballpointPen: return "Pen"
        case .pencil: return "Pencil"
        case .highlighter: return "Highlight"
        case .eraser: return "Eraser"
        case .lasso: return "Lasso"
        case .tape: return "Tape"
        case .laser: return "Laser"
        }
    }

    public var systemImage: String {
        switch self {
        case .none: return "cursorarrow"
        case .fountainPen: return "pencil.tip"
        case .ballpointPen: return "pencil.line"
        case .pencil: return "pencil"
        case .highlighter: return "highlighter"
        case .eraser: return "eraser"
        case .lasso: return "lasso"
        case .tape: return "rectangle.dashed"
        case .laser: return "laser.burst"
        }
    }

    public var isDrawingInstrument: Bool {
        switch self {
        case .fountainPen, .ballpointPen, .pencil, .highlighter:
            return true
        default:
            return false
        }
    }
}

public enum InkEraserMode: String, CaseIterable, Codable, Sendable {
    case stroke
    case partial
}

public enum InkColorPreset: String, CaseIterable, Codable, Sendable, Identifiable {
    case adaptive
    case blue
    case emerald
    case amber
    case rose
    case purple

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .adaptive: return "Adaptive Ink"
        case .blue: return "Blue"
        case .emerald: return "Emerald"
        case .amber: return "Amber"
        case .rose: return "Rose"
        case .purple: return "Purple"
        }
    }

    public func color(for theme: CPHThemeMode) -> Color {
        switch self {
        case .adaptive:
            return CPHPalette.forTheme(theme).adaptiveInk
        case .blue:
            return theme.isDark ? Color(hex: "#38BDF8") : Color(hex: "#1D4ED8")
        case .emerald:
            return theme.isDark ? Color(hex: "#34D399") : Color(hex: "#059669")
        case .amber:
            return theme.isDark ? Color(hex: "#FBBF24") : Color(hex: "#D97706")
        case .rose:
            return theme.isDark ? Color(hex: "#FB7185") : Color(hex: "#E11D48")
        case .purple:
            return theme.isDark ? Color(hex: "#A78BFA") : Color(hex: "#7C3AED")
        }
    }

    public var canonicalHex: String {
        switch self {
        case .adaptive: return "adaptive"
        case .blue: return "#38BDF8"
        case .emerald: return "#34D399"
        case .amber: return "#FBBF24"
        case .rose: return "#FB7185"
        case .purple: return "#A78BFA"
        }
    }
}

public enum InkSizePreset: String, CaseIterable, Codable, Sendable, Identifiable {
    case fine
    case medium
    case bold

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .fine: return "S"
        case .medium: return "M"
        case .bold: return "L"
        }
    }

    public func width(for tool: InkToolKind) -> CGFloat {
        switch tool {
        case .highlighter:
            switch self {
            case .fine: return 14
            case .medium: return 22
            case .bold: return 30
            }
        case .pencil:
            switch self {
            case .fine: return 2.0
            case .medium: return 3.6
            case .bold: return 6.0
            }
        default:
            switch self {
            case .fine: return 2.4
            case .medium: return 4.4
            case .bold: return 8.0
            }
        }
    }
}

public enum LaserColorPreset: String, CaseIterable, Codable, Sendable, Identifiable {
    case rose
    case cyan
    case amber

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .rose: return "Red Laser"
        case .cyan: return "Cyan Laser"
        case .amber: return "Amber Laser"
        }
    }

    public var swatchColor: Color {
        switch self {
        case .rose: return Color(hex: "#F43F5E")
        case .cyan: return Color(hex: "#06B6D4")
        case .amber: return Color(hex: "#F59E0B")
        }
    }

    public var haloColor: Color {
        switch self {
        case .rose: return Color(hex: "#FB7185")
        case .cyan: return Color(hex: "#22D3EE")
        case .amber: return Color(hex: "#FBBF24")
        }
    }

    public var coreColor: Color {
        switch self {
        case .rose: return Color(hex: "#FFF1F2")
        case .cyan: return Color(hex: "#ECFEFF")
        case .amber: return Color(hex: "#FFFBEB")
        }
    }
}

public struct InkSamplePoint: Codable, Hashable, Sendable {
    public var x: Double
    public var y: Double
    public var force: Double
    public var timestamp: Double

    public init(x: Double, y: Double, force: Double = 0.5, timestamp: Double = 0) {
        self.x = x
        self.y = y
        self.force = force
        self.timestamp = timestamp
    }

    public var cgPoint: CGPoint { CGPoint(x: x, y: y) }
}

public struct InkStroke: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var layerId: UUID?
    public var tool: InkToolKind
    public var colorPreset: InkColorPreset
    public var customHex: String?
    public var baseWidth: Double
    public var points: [InkSamplePoint]
    public var isClosedShape: Bool

    public init(
        id: UUID = UUID(),
        layerId: UUID? = nil,
        tool: InkToolKind,
        colorPreset: InkColorPreset = .adaptive,
        customHex: String? = nil,
        baseWidth: Double,
        points: [InkSamplePoint],
        isClosedShape: Bool = false
    ) {
        self.id = id
        self.layerId = layerId
        self.tool = tool
        self.colorPreset = colorPreset
        self.customHex = customHex
        self.baseWidth = baseWidth
        self.points = points
        self.isClosedShape = isClosedShape
    }

    public func resolvedColor(theme: CPHThemeMode) -> Color {
        if let customHex, !customHex.isEmpty, customHex != "adaptive" {
            return Color(hex: customHex)
        }
        return colorPreset.color(for: theme)
    }
}

/// Active-recall opaque strip inspired by Noteful's Tape tool.
public struct TapeStrip: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var layerId: UUID?
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
    public var colorHex: String
    public var label: String
    public var isRevealed: Bool

    public init(
        id: UUID = UUID(),
        layerId: UUID? = nil,
        x: Double,
        y: Double,
        width: Double,
        height: Double,
        colorHex: String = "#F59E0B",
        label: String = "Tap to Reveal",
        isRevealed: Bool = false
    ) {
        self.id = id
        self.layerId = layerId
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.colorHex = colorHex
        self.label = label
        self.isRevealed = isRevealed
    }

    public var rect: CGRect {
        CGRect(x: x, y: y, width: width, height: height)
    }
}

public struct LaserPoint: Sendable {
    public var point: CGPoint
    public var time: TimeInterval

    public init(point: CGPoint, time: TimeInterval) {
        self.point = point
        self.time = time
    }
}

public struct LaserTrail: Identifiable, Sendable {
    public let id = UUID()
    public var color: LaserColorPreset
    public var points: [LaserPoint]
    public var isActive: Bool
    public var endedAt: TimeInterval?

    public init(color: LaserColorPreset, points: [LaserPoint], isActive: Bool = true) {
        self.color = color
        self.points = points
        self.isActive = isActive
    }
}

/// Pure geometric helper functions for stroke simplification and hit testing.
public enum InkGeometry {
    public static func simplify(_ points: [InkSamplePoint], epsilon: Double = 0.85) -> [InkSamplePoint] {
        guard points.count > 2 else {
            return points.map(quantize)
        }
        var keep = [Bool](repeating: false, count: points.count)
        keep[0] = true
        keep[points.count - 1] = true
        rdp(points, start: 0, end: points.count - 1, epsilon: epsilon, keep: &keep)
        var result: [InkSamplePoint] = []
        result.reserveCapacity(points.count / 2 + 2)
        for i in points.indices where keep[i] {
            result.append(quantize(points[i]))
        }
        return result
    }

    private static func quantize(_ p: InkSamplePoint) -> InkSamplePoint {
        InkSamplePoint(
            x: (p.x * 10).rounded() / 10,
            y: (p.y * 10).rounded() / 10,
            force: p.force,
            timestamp: p.timestamp
        )
    }

    private static func rdp(_ pts: [InkSamplePoint], start: Int, end: Int, epsilon: Double, keep: inout [Bool]) {
        guard end - start > 1 else { return }
        var maxDist = 0.0
        var splitIdx = -1
        for i in (start + 1)..<end {
            let d = perpendicularDistance(pts[i], from: pts[start], to: pts[end])
            if d > maxDist {
                maxDist = d
                splitIdx = i
            }
        }
        if maxDist > epsilon, splitIdx != -1 {
            keep[splitIdx] = true
            rdp(pts, start: start, end: splitIdx, epsilon: epsilon, keep: &keep)
            rdp(pts, start: splitIdx, end: end, epsilon: epsilon, keep: &keep)
        }
    }

    private static func perpendicularDistance(_ p: InkSamplePoint, from a: InkSamplePoint, to b: InkSamplePoint) -> Double {
        let dx = b.x - a.x
        let dy = b.y - a.y
        let magSq = dx * dx + dy * dy
        if magSq <= 1e-6 {
            return hypot(p.x - a.x, p.y - a.y)
        }
        let t = ((p.x - a.x) * dx + (p.y - a.y) * dy) / magSq
        let projX = a.x + t * dx
        let projY = a.y + t * dy
        return hypot(p.x - projX, p.y - projY)
    }

    public static func distSqToSegment(px: Double, py: Double, ax: Double, ay: Double, bx: Double, by: Double) -> Double {
        let dx = bx - ax
        let dy = by - ay
        let lenSq = dx * dx + dy * dy
        if lenSq <= 1e-6 {
            let dpx = px - ax
            let dpy = py - ay
            return dpx * dpx + dpy * dpy
        }
        let t = max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / lenSq))
        let cx = ax + t * dx
        let cy = ay + t * dy
        let dpx = px - cx
        let dpy = py - cy
        return dpx * dpx + dpy * dpy
    }

    public static func doesCircleIntersectStroke(cx: Double, cy: Double, radius: Double, stroke: InkStroke) -> Bool {
        let pts = stroke.points
        guard !pts.isEmpty else { return false }
        let hitR = radius + stroke.baseWidth * 0.5
        let hitRSq = hitR * hitR

        var minX = pts[0].x, maxX = pts[0].x
        var minY = pts[0].y, maxY = pts[0].y
        for p in pts.dropFirst() {
            minX = min(minX, p.x)
            maxX = max(maxX, p.x)
            minY = min(minY, p.y)
            maxY = max(maxY, p.y)
        }
        if cx < minX - hitR || cx > maxX + hitR || cy < minY - hitR || cy > maxY + hitR {
            return false
        }
        if pts.count == 1 {
            let dx = cx - pts[0].x
            let dy = cy - pts[0].y
            return dx * dx + dy * dy <= hitRSq
        }
        for i in 0..<(pts.count - 1) {
            if distSqToSegment(px: cx, py: cy, ax: pts[i].x, ay: pts[i].y, bx: pts[i + 1].x, by: pts[i + 1].y) <= hitRSq {
                return true
            }
        }
        return false
    }

    public static func pointInPolygon(_ p: CGPoint, polygon: [CGPoint]) -> Bool {
        guard polygon.count >= 3 else { return false }
        var inside = false
        var j = polygon.count - 1
        for i in polygon.indices {
            let pi = polygon[i]
            let pj = polygon[j]
            if ((pi.y > p.y) != (pj.y > p.y)) &&
                (p.x < (pj.x - pi.x) * (p.y - pi.y) / ((pj.y - pi.y) == 0 ? 1e-9 : (pj.y - pi.y)) + pi.x) {
                inside.toggle()
            }
            j = i
        }
        return inside
    }
}

/// Immutable brush descriptor pushed to the native AppKit/UIKit CALayer for 0-frame-delay handwriting.
public struct LiveInkBrushStyle: Equatable, Sendable {
    public var isDirectInkTool: Bool
    public var isEraser: Bool
    public var isLaser: Bool
    public var strokeColor: CGColor
    public var lineWidth: CGFloat
    public var opacity: Float
    public var hoverRadius: CGFloat
    public var hoverRingColor: CGColor

    public init(
        isDirectInkTool: Bool,
        isEraser: Bool,
        isLaser: Bool,
        strokeColor: CGColor,
        lineWidth: CGFloat,
        opacity: Float,
        hoverRadius: CGFloat,
        hoverRingColor: CGColor
    ) {
        self.isDirectInkTool = isDirectInkTool
        self.isEraser = isEraser
        self.isLaser = isLaser
        self.strokeColor = strokeColor
        self.lineWidth = lineWidth
        self.opacity = opacity
        self.hoverRadius = hoverRadius
        self.hoverRingColor = hoverRingColor
    }
}

public struct RawInkCaptureSample: Sendable {
    public var screenPoint: CGPoint
    public let force: Double
    public let timestamp: TimeInterval

    public init(screenPoint: CGPoint, force: Double, timestamp: TimeInterval) {
        self.screenPoint = screenPoint
        self.force = force
        self.timestamp = timestamp
    }
}

/// Shared observable controller managing active drawing/laser tools, per-scope strokes & tapes,
/// undo/redo, lasso selections, and laser trails.
@Observable
public final class InkController {
    public var activeTool: InkToolKind = .none
    public var lastDrawingTool: InkToolKind = .fountainPen
    public var inkColor: InkColorPreset = .adaptive
    public var inkSize: InkSizePreset = .medium
    public var eraserMode: InkEraserMode = .stroke
    public var laserColor: LaserColorPreset = .rose
    public var pencilOnlyDraws: Bool {
        didSet {
            if store != nil {
                UserDefaults.standard.set(pencilOnlyDraws, forKey: Self.pencilOnlyDefaultsKey)
            }
        }
    }
    @ObservationIgnored public var isActivelyDrawingWithPencil: Bool = false
    public var shapeRecognitionEnabled: Bool = true
    public var tapeColorHex: String = "#F59E0B"

    private static let pencilOnlyDefaultsKey = "cph_ink_pencil_only_draws_v1"

    /// Strokes & tape strips keyed by workspace scope (e.g., "graph", "matrix", "points", "geometry", "chess", or notebook page UUID).
    public var strokesByScope: [String: [InkStroke]] = [:] {
        didSet { strokesRevision &+= 1 }
    }
    public var strokesRevision: Int = 0
    public var tapesByScope: [String: [TapeStrip]] = [:]
    public var selectedStrokeIDs: Set<UUID> = []

    /// Transient laser trails per scope (fading out over ~1.05s).
    public var laserTrailsByScope: [String: [LaserTrail]] = [:]

    @ObservationIgnored private var undoStacks: [String: [[InkStroke]]] = [:]
    @ObservationIgnored private var redoStacks: [String: [[InkStroke]]] = [:]
    private let maxHistory = 40
    public let laserLifetime: TimeInterval = 1.05
    private let store: WorkspaceStore?
    private let storageKey = "ink_annotations_v1"
    @ObservationIgnored private var pendingSaveTask: Task<Void, Never>?

    private struct InkSnapshot: Codable, Sendable {
        var strokesByScope: [String: [InkStroke]]
        var tapesByScope: [String: [TapeStrip]]
    }

    public init(store: WorkspaceStore? = .shared) {
        self.store = store
        #if os(iOS)
        let defaultPencilOnly = true
        #else
        let defaultPencilOnly = false
        #endif
        if store != nil, UserDefaults.standard.object(forKey: Self.pencilOnlyDefaultsKey) != nil {
            self.pencilOnlyDraws = UserDefaults.standard.bool(forKey: Self.pencilOnlyDefaultsKey)
        } else {
            self.pencilOnlyDraws = defaultPencilOnly
        }
        load()
    }

    public func save() {
        pendingSaveTask?.cancel()
        pendingSaveTask = nil
        guard let store else { return }
        let snapshot = InkSnapshot(strokesByScope: strokesByScope, tapesByScope: tapesByScope)
        store.saveCodable(snapshot, key: storageKey)
    }

    /// Debounced background persistence so rapid drawing/erasing never blocks 120Hz ink frames.
    public func scheduleSave() {
        guard let store else { return }
        let key = storageKey
        pendingSaveTask?.cancel()
        pendingSaveTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(1200))
            while let s = self, !Task.isCancelled, s.isActivelyDrawingWithPencil {
                try? await Task.sleep(for: .milliseconds(800))
            }
            guard !Task.isCancelled, let self else { return }
            let snapshot = InkSnapshot(strokesByScope: self.strokesByScope, tapesByScope: self.tapesByScope)
            Task.detached(priority: .utility) {
                store.saveCodable(snapshot, key: key)
            }
        }
    }

    public func load() {
        guard let store, let snap = store.loadCodable(InkSnapshot.self, key: storageKey) else { return }
        strokesByScope = snap.strokesByScope
        tapesByScope = snap.tapesByScope
    }

    public func strokes(for scope: String) -> [InkStroke] {
        strokesByScope[scope] ?? []
    }

    public func tapes(for scope: String) -> [TapeStrip] {
        tapesByScope[scope] ?? []
    }

    public func selectTool(_ tool: InkToolKind) {
        if tool == activeTool {
            activeTool = .none
            selectedStrokeIDs.removeAll()
            return
        }
        if tool.isDrawingInstrument {
            lastDrawingTool = tool
        }
        activeTool = tool
        if tool != .lasso {
            selectedStrokeIDs.removeAll()
        }
    }

    public func togglePencilEraser() {
        if activeTool == .eraser {
            activeTool = lastDrawingTool
        } else {
            if activeTool.isDrawingInstrument {
                lastDrawingTool = activeTool
            }
            activeTool = .eraser
        }
    }

    public func pushHistory(scope: String) {
        var stack = undoStacks[scope] ?? []
        stack.append(strokesByScope[scope] ?? [])
        if stack.count > maxHistory { stack.removeFirst() }
        undoStacks[scope] = stack
        redoStacks[scope] = []
    }

    public func addStroke(_ stroke: InkStroke, scope: String, immediateSave: Bool = true) {
        pushHistory(scope: scope)
        strokesByScope[scope, default: []].append(stroke)
        if immediateSave {
            save()
        } else {
            scheduleSave()
        }
    }

    @discardableResult
    public func eraseAt(
        worldPoint: CGPoint,
        radius: Double,
        scope: String,
        hiddenLayerIDs: Set<UUID> = [],
        lockedLayerIDs: Set<UUID> = [],
        recordHistory: Bool = true,
        autoSave: Bool = true
    ) -> Bool {
        func isProtected(_ layerId: UUID?) -> Bool {
            guard let lid = layerId else { return false }
            return hiddenLayerIDs.contains(lid) || lockedLayerIDs.contains(lid)
        }

        var didModify = false

        // Erase any unlocked/visible active-recall tape strip intersecting the eraser radius.
        if var tapes = tapesByScope[scope], !tapes.isEmpty {
            let beforeTapes = tapes.count
            tapes.removeAll { tape in
                !isProtected(tape.layerId) && tape.rect.insetBy(dx: -radius, dy: -radius).contains(worldPoint)
            }
            if tapes.count != beforeTapes {
                tapesByScope[scope] = tapes
                didModify = true
            }
        }

        guard let list = strokesByScope[scope], !list.isEmpty else {
            if didModify && autoSave { save() }
            return didModify
        }
        let wx = Double(worldPoint.x)
        let wy = Double(worldPoint.y)
        if eraserMode == .stroke {
            let beforeCount = list.count
            let remaining = list.filter { stroke in
                if isProtected(stroke.layerId) { return true }
                return !InkGeometry.doesCircleIntersectStroke(cx: wx, cy: wy, radius: radius, stroke: stroke)
            }
            if remaining.count != beforeCount {
                if recordHistory { pushHistory(scope: scope) }
                strokesByScope[scope] = remaining
                didModify = true
            }
        } else {
            // Partial eraser splits strokes into surviving sub-segments outside radius.
            var modified = false
            var output: [InkStroke] = []
            for stroke in list {
                if isProtected(stroke.layerId) || !InkGeometry.doesCircleIntersectStroke(cx: wx, cy: wy, radius: radius, stroke: stroke) {
                    output.append(stroke)
                    continue
                }
                modified = true
                let hitR = radius + stroke.baseWidth * 0.5
                let hitRSq = hitR * hitR
                var currentRun: [InkSamplePoint] = []
                for pt in stroke.points {
                    let dx = pt.x - wx
                    let dy = pt.y - wy
                    if dx * dx + dy * dy > hitRSq {
                        currentRun.append(pt)
                    } else if currentRun.count >= 2 {
                        var piece = stroke
                        piece.id = UUID()
                        piece.points = currentRun
                        output.append(piece)
                        currentRun.removeAll()
                    } else {
                        currentRun.removeAll()
                    }
                }
                if currentRun.count >= 2 {
                    var piece = stroke
                    piece.id = UUID()
                    piece.points = currentRun
                    output.append(piece)
                }
            }
            if modified {
                if recordHistory { pushHistory(scope: scope) }
                strokesByScope[scope] = output
                didModify = true
            }
        }
        if didModify && autoSave { save() }
        return didModify
    }

    public func addTape(_ tape: TapeStrip, scope: String) {
        tapesByScope[scope, default: []].append(tape)
        save()
    }

    public func toggleTapeReveal(id: UUID, scope: String) {
        guard var tapes = tapesByScope[scope], let idx = tapes.firstIndex(where: { $0.id == id }) else { return }
        tapes[idx].isRevealed.toggle()
        tapesByScope[scope] = tapes
        save()
    }

    public func deleteTape(id: UUID, scope: String) {
        tapesByScope[scope]?.removeAll { $0.id == id }
        save()
    }

    public func setAllTapesRevealed(_ revealed: Bool, scope: String) {
        guard var tapes = tapesByScope[scope], !tapes.isEmpty else { return }
        for i in tapes.indices {
            tapes[i].isRevealed = revealed
        }
        tapesByScope[scope] = tapes
        save()
    }

    public func canUndo(scope: String) -> Bool {
        !(undoStacks[scope]?.isEmpty ?? true)
    }

    public func canRedo(scope: String) -> Bool {
        !(redoStacks[scope]?.isEmpty ?? true)
    }

    public func undo(scope: String) {
        guard var undo = undoStacks[scope], let prev = undo.popLast() else { return }
        undoStacks[scope] = undo
        var redo = redoStacks[scope] ?? []
        redo.append(strokesByScope[scope] ?? [])
        redoStacks[scope] = redo
        strokesByScope[scope] = prev
        selectedStrokeIDs.removeAll()
        save()
    }

    public func redo(scope: String) {
        guard var redo = redoStacks[scope], let next = redo.popLast() else { return }
        redoStacks[scope] = redo
        var undo = undoStacks[scope] ?? []
        undo.append(strokesByScope[scope] ?? [])
        undoStacks[scope] = undo
        strokesByScope[scope] = next
        selectedStrokeIDs.removeAll()
        save()
    }

    public func duplicateScope(from sourceScope: String, to targetScope: String) {
        if let srcStrokes = strokesByScope[sourceScope] {
            strokesByScope[targetScope] = srcStrokes.map { s in
                var copy = s
                copy.id = UUID()
                return copy
            }
        }
        if let srcTapes = tapesByScope[sourceScope] {
            tapesByScope[targetScope] = srcTapes.map { t in
                var copy = t
                copy.id = UUID()
                return copy
            }
        }
        save()
    }

    public func removeScope(_ scope: String) {
        strokesByScope.removeValue(forKey: scope)
        tapesByScope.removeValue(forKey: scope)
        undoStacks.removeValue(forKey: scope)
        redoStacks.removeValue(forKey: scope)
        laserTrailsByScope.removeValue(forKey: scope)
        save()
    }

    public func clearScope(_ scope: String) {
        if !(strokesByScope[scope]?.isEmpty ?? true) {
            pushHistory(scope: scope)
            strokesByScope[scope] = []
        }
        tapesByScope[scope] = []
        selectedStrokeIDs.removeAll()
        save()
    }

    public func selectStrokesInLasso(
        _ polygon: [CGPoint],
        scope: String,
        hiddenLayerIDs: Set<UUID> = [],
        lockedLayerIDs: Set<UUID> = []
    ) {
        let strokes = strokesByScope[scope] ?? []
        var matched = Set<UUID>()
        for stroke in strokes {
            if let lid = stroke.layerId, hiddenLayerIDs.contains(lid) || lockedLayerIDs.contains(lid) {
                continue
            }
            if stroke.points.contains(where: { InkGeometry.pointInPolygon($0.cgPoint, polygon: polygon) }) {
                matched.insert(stroke.id)
            }
        }
        selectedStrokeIDs = matched
    }

    public func moveSelectedStrokes(dx: Double, dy: Double, scope: String) {
        guard !selectedStrokeIDs.isEmpty, var list = strokesByScope[scope] else { return }
        for i in list.indices where selectedStrokeIDs.contains(list[i].id) {
            for j in list[i].points.indices {
                list[i].points[j].x += dx
                list[i].points[j].y += dy
            }
        }
        strokesByScope[scope] = list
    }

    public func recolorSelectedStrokes(_ preset: InkColorPreset, scope: String) {
        guard !selectedStrokeIDs.isEmpty, var list = strokesByScope[scope] else { return }
        pushHistory(scope: scope)
        for i in list.indices where selectedStrokeIDs.contains(list[i].id) {
            list[i].colorPreset = preset
            list[i].customHex = nil
        }
        strokesByScope[scope] = list
        save()
    }

    public func duplicateSelectedStrokes(scope: String, offset: Double = 18.0) {
        guard !selectedStrokeIDs.isEmpty, var list = strokesByScope[scope] else { return }
        pushHistory(scope: scope)
        var newSelection = Set<UUID>()
        for stroke in list where selectedStrokeIDs.contains(stroke.id) {
            var copy = stroke
            copy.id = UUID()
            for j in copy.points.indices {
                copy.points[j].x += offset
                copy.points[j].y += offset
            }
            list.append(copy)
            newSelection.insert(copy.id)
        }
        strokesByScope[scope] = list
        selectedStrokeIDs = newSelection
        save()
    }

    public func clearSelection() {
        selectedStrokeIDs.removeAll()
    }

    public func deleteSelectedStrokes(scope: String) {
        guard !selectedStrokeIDs.isEmpty else { return }
        pushHistory(scope: scope)
        strokesByScope[scope]?.removeAll { selectedStrokeIDs.contains($0.id) }
        selectedStrokeIDs.removeAll()
        save()
    }

    // MARK: - Laser Pointer Trails

    public func beginLaserTrail(at worldPoint: CGPoint, scope: String, now: TimeInterval = Date().timeIntervalSinceReferenceDate) {
        let trail = LaserTrail(
            color: laserColor,
            points: [LaserPoint(point: worldPoint, time: now)],
            isActive: true
        )
        laserTrailsByScope[scope, default: []].append(trail)
    }

    public func appendLaserPoint(_ worldPoint: CGPoint, scope: String, now: TimeInterval = Date().timeIntervalSinceReferenceDate) {
        guard var trails = laserTrailsByScope[scope], let idx = trails.indices.last else {
            beginLaserTrail(at: worldPoint, scope: scope, now: now)
            return
        }
        trails[idx].points.append(LaserPoint(point: worldPoint, time: now))
        // Prune very old points from long continuous laser sessions.
        let cutoff = now - laserLifetime
        while trails[idx].points.count > 3, let first = trails[idx].points.first, first.time < cutoff {
            trails[idx].points.removeFirst()
        }
        laserTrailsByScope[scope] = trails
    }

    public func endLaserTrail(scope: String, now: TimeInterval = Date().timeIntervalSinceReferenceDate) {
        guard var trails = laserTrailsByScope[scope], let idx = trails.indices.last else { return }
        trails[idx].isActive = false
        trails[idx].endedAt = now
        laserTrailsByScope[scope] = trails
    }

    public func pruneExpiredLasers(scope: String, now: TimeInterval = Date().timeIntervalSinceReferenceDate) -> Bool {
        guard var trails = laserTrailsByScope[scope], !trails.isEmpty else { return false }
        trails.removeAll { trail in
            guard !trail.isActive, let ended = trail.endedAt else { return false }
            return (now - ended) > laserLifetime
        }
        laserTrailsByScope[scope] = trails
        return !trails.isEmpty
    }
}
