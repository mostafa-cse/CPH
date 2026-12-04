import SwiftUI
import Observation
import Combine

// MARK: - Official graph-editor.github.io Theme Palette

public struct GraphStudioPalette: Sendable {
    public let isLight: Bool
    public let bgMain: Color
    public let bgSurface: Color
    public let bgElevated: Color
    public let bgCard: Color
    public let bgHover: Color
    public let border: Color
    public let borderSubtle: Color
    public let textPrimary: Color
    public let textSecondary: Color
    public let textMuted: Color
    public let textDisabled: Color
    public let accent: Color
    public let accentStrong: Color
    public let accentInk: Color
    public let accentSoftBg: Color
    public let accentSoftBorder: Color
    public let accentSoftText: Color
    public let actionPrimary: Color
    public let actionPrimaryBorder: Color
    public let actionPrimaryText: Color
    public let clearBg: Color
    public let clearBorder: Color
    public let clearText: Color
    public let badgeOkBg: Color
    public let badgeOkBorder: Color
    public let badgeOkText: Color
    public let canvasBg: Color
    public let gridDot: Color
    public let gridOpacity: Double
    public let nodeDefaultFill: Color
    public let nodeDefaultStroke: Color
    public let nodeColoredStroke: Color
    public let nodeSelectStroke: Color
    public let nodeDefaultText: Color
    public let edgeDefault: Color
    public let edgeSelect: Color
    public let badgeFill: Color
    public let badgeStrokeDefault: Color
    public let badgeStrokeSelect: Color
    public let badgeTextDefault: Color
    public let badgeTextSelect: Color
    public let haloAccent: Color
    public let lassoFill: Color
    public let lassoStroke: Color

    public static func forTheme(_ theme: CPHThemeMode) -> GraphStudioPalette {
        let base = CPHPalette.forTheme(theme)
        let isLight = !theme.isDark
        let accentSoftBg = base.accent.opacity(isLight ? 0.12 : 0.16)
        let accentSoftBorder = base.accent.opacity(isLight ? 0.45 : 0.48)
        let accentSoftText = isLight ? base.accent : base.accent

        switch theme {
        case .graphite:
            // Charcoal — Calm Warm Stone + Single Sand-Gold Accent
            return GraphStudioPalette(
                isLight: false,
                bgMain: base.canvasBackground,
                bgSurface: base.surface,
                bgElevated: base.surfaceElevated,
                bgCard: Color(hex: "#262623"),
                bgHover: Color(hex: "#32322E"),
                border: base.border,
                borderSubtle: Color(hex: "#2D2D29"),
                textPrimary: base.textPrimary,
                textSecondary: base.textSecondary,
                textMuted: base.textMuted,
                textDisabled: Color(hex: "#58554E"),
                accent: base.accent,
                accentStrong: Color(hex: "#DBBA82"),
                accentInk: base.accentInk,
                accentSoftBg: accentSoftBg,
                accentSoftBorder: accentSoftBorder,
                accentSoftText: Color(hex: "#E5C896"),
                actionPrimary: base.accent,
                actionPrimaryBorder: base.accent,
                actionPrimaryText: base.accentInk,
                clearBg: base.surfaceElevated,
                clearBorder: base.border,
                clearText: base.textMuted,
                badgeOkBg: accentSoftBg,
                badgeOkBorder: accentSoftBorder,
                badgeOkText: Color(hex: "#E5C896"),
                canvasBg: base.canvasBackground,
                gridDot: Color(hex: "#3E3D37"),
                gridOpacity: 0.72,
                nodeDefaultFill: Color(hex: "#242422"),
                nodeDefaultStroke: Color(hex: "#E8E4DC"),
                nodeColoredStroke: Color(hex: "#1A1A19"),
                nodeSelectStroke: base.accent,
                nodeDefaultText: Color(hex: "#F2F0EC"),
                edgeDefault: Color(hex: "#ABA69B"),
                edgeSelect: base.accent,
                badgeFill: Color(hex: "#222220"),
                badgeStrokeDefault: Color(hex: "#4A4841"),
                badgeStrokeSelect: base.accent,
                badgeTextDefault: Color(hex: "#F2F0EC"),
                badgeTextSelect: Color(hex: "#E5C896"),
                haloAccent: base.accent,
                lassoFill: base.accent.opacity(0.14),
                lassoStroke: base.accent
            )
        case .obsidian:
            // Dark Black — Pure Obsidian Zinc + Single Studio Blue Accent
            return GraphStudioPalette(
                isLight: false,
                bgMain: base.canvasBackground,
                bgSurface: base.surface,
                bgElevated: base.surfaceElevated,
                bgCard: Color(hex: "#151519"),
                bgHover: Color(hex: "#202026"),
                border: base.border,
                borderSubtle: Color(hex: "#1D1D22"),
                textPrimary: base.textPrimary,
                textSecondary: base.textSecondary,
                textMuted: base.textMuted,
                textDisabled: Color(hex: "#4E4E58"),
                accent: base.accent,
                accentStrong: Color(hex: "#60A5FA"),
                accentInk: base.accentInk,
                accentSoftBg: accentSoftBg,
                accentSoftBorder: accentSoftBorder,
                accentSoftText: Color(hex: "#93C5FD"),
                actionPrimary: base.accent,
                actionPrimaryBorder: base.accent,
                actionPrimaryText: base.accentInk,
                clearBg: base.surfaceElevated,
                clearBorder: base.border,
                clearText: base.textMuted,
                badgeOkBg: accentSoftBg,
                badgeOkBorder: accentSoftBorder,
                badgeOkText: Color(hex: "#93C5FD"),
                canvasBg: base.canvasBackground,
                gridDot: Color(hex: "#282830"),
                gridOpacity: 0.78,
                nodeDefaultFill: Color(hex: "#17171C"),
                nodeDefaultStroke: Color(hex: "#D4D4DC"),
                nodeColoredStroke: Color(hex: "#09090B"),
                nodeSelectStroke: Color(hex: "#60A5FA"),
                nodeDefaultText: Color(hex: "#F4F4F6"),
                edgeDefault: Color(hex: "#71717D"),
                edgeSelect: Color(hex: "#60A5FA"),
                badgeFill: Color(hex: "#121216"),
                badgeStrokeDefault: Color(hex: "#2E2E36"),
                badgeStrokeSelect: Color(hex: "#60A5FA"),
                badgeTextDefault: Color(hex: "#F4F4F6"),
                badgeTextSelect: Color(hex: "#93C5FD"),
                haloAccent: Color(hex: "#60A5FA"),
                lassoFill: base.accent.opacity(0.14),
                lassoStroke: Color(hex: "#60A5FA")
            )
        case .paperLight:
            // Soft White — Crisp Daylight Studio + Single Cobalt Accent
            return GraphStudioPalette(
                isLight: true,
                bgMain: base.canvasBackground,
                bgSurface: base.surface,
                bgElevated: base.surfaceElevated,
                bgCard: Color(hex: "#FFFFFF"),
                bgHover: Color(hex: "#D8DCE3"),
                border: base.border,
                borderSubtle: Color(hex: "#E2E5EC"),
                textPrimary: base.textPrimary,
                textSecondary: base.textSecondary,
                textMuted: base.textMuted,
                textDisabled: Color(hex: "#9CA3AF"),
                accent: base.accent,
                accentStrong: Color(hex: "#1D4ED8"),
                accentInk: base.accentInk,
                accentSoftBg: accentSoftBg,
                accentSoftBorder: accentSoftBorder,
                accentSoftText: accentSoftText,
                actionPrimary: base.accent,
                actionPrimaryBorder: base.accent,
                actionPrimaryText: base.accentInk,
                clearBg: base.surfaceElevated,
                clearBorder: base.border,
                clearText: base.textSecondary,
                badgeOkBg: accentSoftBg,
                badgeOkBorder: accentSoftBorder,
                badgeOkText: accentSoftText,
                canvasBg: base.canvasBackground,
                gridDot: Color(hex: "#B5BCC7"),
                gridOpacity: 0.72,
                nodeDefaultFill: Color(hex: "#FFFFFF"),
                nodeDefaultStroke: Color(hex: "#1F2937"),
                nodeColoredStroke: Color(hex: "#1F2937"),
                nodeSelectStroke: base.accent,
                nodeDefaultText: Color(hex: "#111827"),
                edgeDefault: Color(hex: "#6B7280"),
                edgeSelect: base.accent,
                badgeFill: Color(hex: "#FFFFFF"),
                badgeStrokeDefault: Color(hex: "#CBD5E1"),
                badgeStrokeSelect: base.accent,
                badgeTextDefault: Color(hex: "#111827"),
                badgeTextSelect: base.accent,
                haloAccent: base.accent,
                lassoFill: base.accent.opacity(0.12),
                lassoStroke: base.accent
            )
        }
    }
}

public enum GraphSaveStatus: String, Sendable {
    case saved, saving
}

public enum GraphTracerDockPosition: String, Sendable {
    case right, bottom
}

// MARK: - Graph Editor Store

@Observable
public final class GraphEditorStore {
    public var tabs: [GraphWorkspaceTab] = []
    public var activeTabIndex: Int = 0
    public var activeCanvasTool: GraphCanvasTool = .select
    public var selectedNodeIDs: Set<String> = []
    public var selectedEdgeID: String?
    public var selectedEdgeIDs: Set<String> = []
    public var isPhysicsActive: Bool = false
    public var selectedAlgorithm: GraphAlgorithmKind = .dijkstra
    public var algorithmStartNodeID: String = "1"
    public var algorithmSteps: [GraphAlgorithmStep] = []
    public var currentStepIndex: Int = 0
    public var isPlayingAlgorithm: Bool = false
    public var playbackInterval: Double = 0.3
    public var saveStatus: GraphSaveStatus = .saved

    public var isLeftPanelCollapsed: Bool = false
    public var isInspectorOpen: Bool = false
    public var tracerPosition: GraphTracerDockPosition = .right
    public var tracerBottomHeight: CGFloat = 252
    public var canvasRenderRevision: Int = 0

    public private(set) var canUndo: Bool = false
    public private(set) var canRedo: Bool = false

    private struct GraphSnapshot {
        let inputText: String
        let settings: GraphSettings
        let data: GraphData
        let notes: [GraphCanvasNote]
        let floatingTexts: [GraphFloatingText]
    }

    private var undoStacks: [UUID: [GraphSnapshot]] = [:]
    private var redoStacks: [UUID: [GraphSnapshot]] = [:]
    private var lastCoalescedUndoTime: [UUID: TimeInterval] = [:]
    private let maxUndoDepth = 40

    private let storeFile = "graph_editor_tabs_v1.json"
    private var playbackTimer: AnyCancellable?
    private var physicsTimer: AnyCancellable?
    private var saveWorkItem: DispatchWorkItem?
    private var velocities: [String: CGVector] = [:]

    public init() {
        if let loaded: [GraphWorkspaceTab] = WorkspaceStore.shared.loadCodable([GraphWorkspaceTab].self, key: storeFile), !loaded.isEmpty {
            tabs = loaded
        } else {
            let sampleInput = """
            1 2 4
            1 3 2
            2 4 5
            3 4 1
            4 5 3
            3 5 8
            """
            let settings = GraphSettings(isDirected: true, isWeighted: true, isZeroIndexed: false, layout: .force)
            let parsed = GraphParsers.parse(rawText: sampleInput, settings: settings)
            let laidOut = GraphLayouts.apply(.force, to: parsed.data, rootId: parsed.settings.treeRootId)
            tabs = [GraphWorkspaceTab(name: "Graph 1", inputText: sampleInput, settings: parsed.settings, data: laidOut)]
        }
        algorithmStartNodeID = currentTab.data.nodes.first?.id ?? "1"
        refreshUndoFlags()
    }

    public var currentTab: GraphWorkspaceTab {
        get {
            guard tabs.indices.contains(activeTabIndex) else {
                return GraphWorkspaceTab(name: "Graph 1", inputText: "")
            }
            return tabs[activeTabIndex]
        }
        set {
            guard tabs.indices.contains(activeTabIndex) else { return }
            tabs[activeTabIndex] = newValue
            canvasRenderRevision &+= 1
            scheduleSave()
        }
    }

    public var currentStats: GraphStats {
        GraphParsers.computeStats(currentTab.data, isDirected: currentTab.settings.isDirected)
    }

    public var currentAlgoStep: GraphAlgorithmStep? {
        guard algorithmSteps.indices.contains(currentStepIndex) else { return nil }
        return algorithmSteps[currentStepIndex]
    }

    public func save() {
        saveWorkItem?.cancel()
        saveStatus = .saving
        let snapshot = tabs
        let file = storeFile
        DispatchQueue.global(qos: .utility).async { [weak self] in
            WorkspaceStore.shared.saveCodable(snapshot, key: file)
            DispatchQueue.main.async {
                self?.saveStatus = .saved
            }
        }
    }

    public func scheduleSave() {
        saveStatus = .saving
        saveWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            self?.save()
        }
        saveWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: item)
    }

    // MARK: - Undo / Redo

    public func pushUndo() {
        let tab = currentTab
        let snap = GraphSnapshot(
            inputText: tab.inputText,
            settings: tab.settings,
            data: tab.data,
            notes: tab.notes,
            floatingTexts: tab.floatingTexts
        )
        var stack = undoStacks[tab.id] ?? []
        stack.append(snap)
        if stack.count > maxUndoDepth { stack.removeFirst() }
        undoStacks[tab.id] = stack
        redoStacks[tab.id] = []
        lastCoalescedUndoTime[tab.id] = nil
        refreshUndoFlags()
    }

    /// Pushes an undo snapshot for continuous typing/color edits, coalescing rapid bursts within 0.8s into one step.
    public func pushUndoCoalesced() {
        let now = Date().timeIntervalSinceReferenceDate
        let id = currentTab.id
        if let last = lastCoalescedUndoTime[id], (now - last) < 0.8 {
            lastCoalescedUndoTime[id] = now
            return
        }
        pushUndo()
        lastCoalescedUndoTime[id] = now
    }

    public func undo() {
        let tab = currentTab
        guard var stack = undoStacks[tab.id], let prev = stack.popLast() else { return }
        let cur = GraphSnapshot(
            inputText: tab.inputText,
            settings: tab.settings,
            data: tab.data,
            notes: tab.notes,
            floatingTexts: tab.floatingTexts
        )
        undoStacks[tab.id] = stack
        redoStacks[tab.id, default: []].append(cur)
        lastCoalescedUndoTime[tab.id] = nil
        var updated = tab
        updated.inputText = prev.inputText
        updated.settings = prev.settings
        updated.data = prev.data
        updated.notes = prev.notes
        updated.floatingTexts = prev.floatingTexts
        tabs[activeTabIndex] = updated
        let validNodeIDs = Set(updated.data.nodes.map(\.id))
        let validEdgeIDs = Set(updated.data.edges.map(\.id))
        selectedNodeIDs = selectedNodeIDs.intersection(validNodeIDs)
        selectedEdgeIDs = selectedEdgeIDs.intersection(validEdgeIDs)
        if let eid = selectedEdgeID, !validEdgeIDs.contains(eid) {
            selectedEdgeID = selectedEdgeIDs.first
        }
        clearAlgorithm()
        refreshUndoFlags()
        save()
    }

    public func redo() {
        let tab = currentTab
        guard var stack = redoStacks[tab.id], let next = stack.popLast() else { return }
        let cur = GraphSnapshot(
            inputText: tab.inputText,
            settings: tab.settings,
            data: tab.data,
            notes: tab.notes,
            floatingTexts: tab.floatingTexts
        )
        redoStacks[tab.id] = stack
        undoStacks[tab.id, default: []].append(cur)
        lastCoalescedUndoTime[tab.id] = nil
        var updated = tab
        updated.inputText = next.inputText
        updated.settings = next.settings
        updated.data = next.data
        updated.notes = next.notes
        updated.floatingTexts = next.floatingTexts
        tabs[activeTabIndex] = updated
        let validNodeIDs = Set(updated.data.nodes.map(\.id))
        let validEdgeIDs = Set(updated.data.edges.map(\.id))
        selectedNodeIDs = selectedNodeIDs.intersection(validNodeIDs)
        selectedEdgeIDs = selectedEdgeIDs.intersection(validEdgeIDs)
        if let eid = selectedEdgeID, !validEdgeIDs.contains(eid) {
            selectedEdgeID = selectedEdgeIDs.first
        }
        clearAlgorithm()
        refreshUndoFlags()
        save()
    }

    public func refreshUndoFlags() {
        let id = currentTab.id
        canUndo = !(undoStacks[id]?.isEmpty ?? true)
        canRedo = !(redoStacks[id]?.isEmpty ?? true)
    }

    // MARK: - Sync & Graph Operations

    public func syncFromText(_ newText: String, recordUndo: Bool = false) {
        if recordUndo { pushUndo() }
        var tab = currentTab
        tab.inputText = newText
        let existingMap = Dictionary(uniqueKeysWithValues: tab.data.nodes.map { ($0.id, $0) })
        let existingEdgeStyles = Dictionary(
            tab.data.edges.map { ("\($0.source)->\($0.target)|\($0.parallelIndex)", ($0.colorHex, $0.style)) },
            uniquingKeysWith: { first, _ in first }
        )
        let parsed = GraphParsers.parse(rawText: newText, settings: tab.settings, existingNodes: existingMap)
        var nextData = parsed.data
        for i in nextData.edges.indices {
            let key = "\(nextData.edges[i].source)->\(nextData.edges[i].target)|\(nextData.edges[i].parallelIndex)"
            if let preserved = existingEdgeStyles[key] {
                nextData.edges[i].colorHex = preserved.0
                nextData.edges[i].style = preserved.1
            }
        }
        tab.data = nextData
        tab.settings = parsed.settings
        if let preserved = tab.settings.nodeCountPreserved, preserved > tab.data.nodes.count {
            tab.data = ensureMinimumNodeCount(tab.data, targetCount: preserved, isZeroIndexed: tab.settings.isZeroIndexed)
        }
        if tab.data.nodes.allSatisfy({ $0.x == 0 && $0.y == 0 }) && !tab.data.nodes.isEmpty {
            tab.data = GraphLayouts.apply(tab.settings.layout, to: tab.data, rootId: tab.settings.treeRootId)
        }
        currentTab = tab
        if !tab.data.nodes.contains(where: { $0.id == algorithmStartNodeID }) {
            algorithmStartNodeID = tab.data.nodes.first?.id ?? "1"
        }
        clearAlgorithm()
    }

    public func syncTextFromCanvas() {
        var tab = currentTab
        tab.inputText = GraphParsers.serializeToCPInput(tab.data, settings: tab.settings)
        currentTab = tab
    }

    public func addSingleNode(rawInput: String) {
        pushUndo()
        var tab = currentTab
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        var label: String
        var weight: String? = nil

        if trimmed.isEmpty {
            var nextNum = (tab.data.nodes.compactMap { Int($0.label) }.max() ?? (tab.settings.isZeroIndexed ? -1 : 0)) + 1
            while tab.data.nodes.contains(where: { $0.id == String(nextNum) }) { nextNum += 1 }
            label = String(nextNum)
        } else if let colonRange = trimmed.range(of: ":") {
            label = String(trimmed[..<colonRange.lowerBound]).trimmingCharacters(in: .whitespaces)
            let w = String(trimmed[colonRange.upperBound...]).trimmingCharacters(in: .whitespaces)
            weight = w.isEmpty ? nil : w
        } else if let openB = trimmed.firstIndex(of: "["), let closeB = trimmed.lastIndex(of: "]"), openB < closeB {
            label = String(trimmed[..<openB]).trimmingCharacters(in: .whitespaces)
            let w = String(trimmed[trimmed.index(after: openB)..<closeB]).trimmingCharacters(in: .whitespaces)
            weight = w.isEmpty ? nil : w
        } else {
            label = trimmed
        }
        if label.isEmpty { return }

        if let idx = tab.data.nodes.firstIndex(where: { $0.id == label }) {
            if let weight { tab.data.nodes[idx].weight = weight }
            selectedNodeIDs = [label]
        } else {
            let angle = Double(tab.data.nodes.count) * 0.9
            let radius = 90.0 + Double(tab.data.nodes.count % 4) * 28.0
            let node = GraphNode(
                id: label,
                label: label,
                nodeType: Int(label) != nil ? .int : .string,
                index: Int(label) ?? tab.data.nodes.count,
                x: cos(angle) * radius,
                y: sin(angle) * radius,
                weight: weight
            )
            tab.data.nodes.append(node)
            selectedNodeIDs = [node.id]
        }
        selectedEdgeID = nil
        currentTab = tab
        syncTextFromCanvas()
        save()
    }

    public func setCustomNodeCount(_ count: Int?) {
        pushUndo()
        var tab = currentTab
        tab.settings.nodeCountPreserved = count
        if let count {
            tab.data = ensureMinimumNodeCount(tab.data, targetCount: count, isZeroIndexed: tab.settings.isZeroIndexed)
        }
        currentTab = tab
        syncTextFromCanvas()
        save()
    }

    private func ensureMinimumNodeCount(_ data: GraphData, targetCount: Int, isZeroIndexed: Bool) -> GraphData {
        var copy = data
        let start = isZeroIndexed ? 0 : 1
        var existingIDs = Set(copy.nodes.map(\.id))
        var nextIdx = start
        while copy.nodes.count < targetCount {
            let id = String(nextIdx)
            nextIdx += 1
            if existingIDs.contains(id) { continue }
            existingIDs.insert(id)
            let angle = Double(copy.nodes.count) * 0.85
            let rad = 110.0 + Double(copy.nodes.count % 3) * 32.0
            copy.nodes.append(GraphNode(id: id, label: id, nodeType: .int, index: copy.nodes.count, x: cos(angle) * rad, y: sin(angle) * rad))
        }
        return copy
    }

    public func applyLayout(_ mode: GraphLayoutMode) {
        pushUndo()
        var tab = currentTab
        tab.settings.layout = mode
        tab.data = GraphLayouts.apply(mode, to: tab.data, rootId: tab.settings.treeRootId)
        currentTab = tab
        save()
    }

    public func toggleIndexing(toZeroIndexed: Bool) {
        pushUndo()
        var tab = currentTab
        let oldIDs = tab.data.nodes.map(\.id)
        tab.settings.isZeroIndexed = toZeroIndexed
        tab.data = GraphParsers.toggleIndexing(tab.data, toZeroIndexed: toZeroIndexed)
        let newIDs = tab.data.nodes.map(\.id)
        if oldIDs != newIDs, let rootId = tab.settings.treeRootId,
           let idx = oldIDs.firstIndex(of: rootId), idx < newIDs.count {
            tab.settings.treeRootId = newIDs[idx]
        }
        tab.inputText = GraphParsers.serializeToCPInput(tab.data, settings: tab.settings)
        currentTab = tab
        selectedNodeIDs.removeAll()
        selectedEdgeID = nil
        selectedEdgeIDs.removeAll()
        algorithmStartNodeID = tab.data.nodes.first?.id ?? (toZeroIndexed ? "0" : "1")
        clearAlgorithm()
        save()
    }

    public func reverseAllEdges() {
        pushUndo()
        var tab = currentTab
        tab.settings.isDirected = true
        for i in tab.data.edges.indices {
            let oldSrc = tab.data.edges[i].source
            tab.data.edges[i].source = tab.data.edges[i].target
            tab.data.edges[i].target = oldSrc
            tab.data.edges[i].directed = true
        }
        tab.data.edges = GraphParsers.annotateParallelEdges(tab.data.edges, directed: true)
        tab.inputText = GraphParsers.serializeToCPInput(tab.data, settings: tab.settings)
        currentTab = tab
        clearAlgorithm()
        save()
    }

    public func clearGraph() {
        pushUndo()
        var tab = currentTab
        tab.inputText = ""
        tab.settings.nodeCountPreserved = nil
        tab.data = GraphData(nodes: [], edges: [])
        tab.notes = []
        tab.floatingTexts = []
        currentTab = tab
        selectedNodeIDs.removeAll()
        selectedEdgeID = nil
        selectedEdgeIDs.removeAll()
        clearAlgorithm()
        save()
    }

    public var allSelectedEdgeIDs: Set<String> {
        var set = selectedEdgeIDs
        if let eid = selectedEdgeID { set.insert(eid) }
        return set
    }

    public func clearSelection() {
        selectedNodeIDs.removeAll()
        selectedEdgeID = nil
        selectedEdgeIDs.removeAll()
    }

    public func toggleNodeInSelection(_ id: String) {
        if selectedNodeIDs.contains(id) {
            selectedNodeIDs.remove(id)
        } else {
            selectedNodeIDs.insert(id)
        }
        // Preserve any already-selected edges so nodes + edges can be multi-selected together!
        if let eid = selectedEdgeID {
            selectedEdgeIDs.insert(eid)
        }
        selectedEdgeID = (selectedNodeIDs.isEmpty && selectedEdgeIDs.count == 1) ? selectedEdgeIDs.first : nil
    }

    public func toggleEdgeInSelection(_ id: String) {
        if let eid = selectedEdgeID {
            selectedEdgeIDs.insert(eid)
        }
        if selectedEdgeIDs.contains(id) {
            selectedEdgeIDs.remove(id)
        } else {
            selectedEdgeIDs.insert(id)
        }
        selectedEdgeID = (selectedNodeIDs.isEmpty && selectedEdgeIDs.count == 1) ? selectedEdgeIDs.first : nil
    }

    @discardableResult
    public func addNode(at worldPoint: CGPoint) -> GraphNode {
        pushUndo()
        var tab = currentTab
        var nextNum = (tab.data.nodes.compactMap { Int($0.label) }.max() ?? (tab.settings.isZeroIndexed ? -1 : 0)) + 1
        while tab.data.nodes.contains(where: { $0.id == String(nextNum) || $0.label == String(nextNum) }) {
            nextNum += 1
        }
        let lbl = String(nextNum)
        let node = GraphNode(
            id: lbl,
            label: lbl,
            nodeType: .int,
            index: nextNum,
            x: Double(worldPoint.x),
            y: Double(worldPoint.y)
        )
        tab.data.nodes.append(node)
        if let preserved = tab.settings.nodeCountPreserved, tab.data.nodes.count > preserved {
            tab.settings.nodeCountPreserved = tab.data.nodes.count
        }
        currentTab = tab
        selectedNodeIDs = [node.id]
        selectedEdgeID = nil
        selectedEdgeIDs.removeAll()
        syncTextFromCanvas()
        save()
        return node
    }

    @discardableResult
    public func addEdge(source: String, target: String) -> GraphEdge? {
        guard currentTab.data.nodes.contains(where: { $0.id == source }),
              currentTab.data.nodes.contains(where: { $0.id == target }) else { return nil }
        if source == target && !currentTab.settings.isDirected { return nil }

        pushUndo()
        var tab = currentTab
        let defaultW = tab.settings.isWeighted ? "1" : nil
        let newEdge = GraphEdge(
            source: source,
            target: target,
            weight: defaultW,
            numericWeight: tab.settings.isWeighted ? 1 : nil,
            directed: tab.settings.isDirected
        )
        tab.data.edges.append(newEdge)
        tab.data.edges = GraphParsers.annotateParallelEdges(tab.data.edges, directed: tab.settings.isDirected)
        currentTab = tab
        selectedEdgeID = newEdge.id
        selectedEdgeIDs = [newEdge.id]
        selectedNodeIDs.removeAll()
        syncTextFromCanvas()
        save()
        return newEdge
    }

    public func updateNode(id: String, label: String? = nil, weight: String?? = nil, colorHex: String? = nil, recordUndo: Bool = true) {
        guard let idx = currentTab.data.nodes.firstIndex(where: { $0.id == id }) else { return }
        if recordUndo { pushUndo() } else { pushUndoCoalesced() }
        var tab = currentTab
        if let label {
            let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                tab.data.nodes[idx].label = trimmed
                tab.data.nodes[idx].nodeType = GraphParsers.detectNodeType(trimmed)
            }
        }
        if let weightBox = weight {
            let cleaned = weightBox?.trimmingCharacters(in: .whitespacesAndNewlines)
            tab.data.nodes[idx].weight = (cleaned?.isEmpty ?? true) ? nil : cleaned
        }
        if let colorHex {
            tab.data.nodes[idx].colorHex = colorHex
        }
        currentTab = tab
        syncTextFromCanvas()
        if recordUndo { save() } else { scheduleSave() }
    }

    public func updateEdge(id: String, weight: String?? = nil, colorHex: String? = nil, style: GraphEdgeStyle? = nil, reverse: Bool = false, recordUndo: Bool = true) {
        guard let idx = currentTab.data.edges.firstIndex(where: { $0.id == id }) else { return }
        if recordUndo { pushUndo() } else { pushUndoCoalesced() }
        var tab = currentTab
        if let weightBox = weight {
            let cleaned = weightBox?.trimmingCharacters(in: .whitespacesAndNewlines)
            let resolved = (cleaned?.isEmpty ?? true) ? nil : cleaned
            tab.data.edges[idx].weight = resolved
            tab.data.edges[idx].numericWeight = resolved.flatMap { Double($0) }
            if resolved != nil { tab.settings.isWeighted = true }
        }
        if let colorHex {
            tab.data.edges[idx].colorHex = colorHex
        }
        if let style {
            tab.data.edges[idx].style = style
        }
        if reverse {
            let oldSrc = tab.data.edges[idx].source
            tab.data.edges[idx].source = tab.data.edges[idx].target
            tab.data.edges[idx].target = oldSrc
            tab.data.edges = GraphParsers.annotateParallelEdges(tab.data.edges, directed: tab.settings.isDirected)
        }
        currentTab = tab
        syncTextFromCanvas()
        if recordUndo { save() } else { scheduleSave() }
    }

    public func setTreeRoot(nodeID: String) {
        guard currentTab.data.nodes.contains(where: { $0.id == nodeID }) else { return }
        pushUndo()
        var tab = currentTab
        tab.settings.treeRootId = nodeID
        if tab.settings.layout == .tree {
            tab.data = GraphLayouts.apply(.tree, to: tab.data, rootId: nodeID)
        }
        currentTab = tab
        algorithmStartNodeID = nodeID
        save()
    }

    public func runQuickAlgorithm(_ algo: GraphAlgorithmKind, startNodeID: String) {
        selectedAlgorithm = algo
        algorithmStartNodeID = startNodeID
        runAlgorithm()
    }

    public func deleteSelection() {
        let edgeRemoveSet = allSelectedEdgeIDs
        guard !selectedNodeIDs.isEmpty || !edgeRemoveSet.isEmpty else { return }
        pushUndo()
        var tab = currentTab
        if !selectedNodeIDs.isEmpty {
            let removeSet = selectedNodeIDs
            tab.data.nodes.removeAll { removeSet.contains($0.id) }
            tab.data.edges.removeAll { removeSet.contains($0.source) || removeSet.contains($0.target) }
        }
        if !edgeRemoveSet.isEmpty {
            tab.data.edges.removeAll { edgeRemoveSet.contains($0.id) }
        }
        selectedNodeIDs.removeAll()
        selectedEdgeID = nil
        selectedEdgeIDs.removeAll()
        tab.data.edges = GraphParsers.annotateParallelEdges(tab.data.edges, directed: tab.settings.isDirected)
        tab.inputText = GraphParsers.serializeToCPInput(tab.data, settings: tab.settings)
        currentTab = tab
        clearAlgorithm()
        save()
    }

    public func recolorSelectedNodes(_ hex: String, coalesced: Bool = false) {
        guard !selectedNodeIDs.isEmpty else { return }
        if coalesced { pushUndoCoalesced() } else { pushUndo() }
        var tab = currentTab
        for i in tab.data.nodes.indices where selectedNodeIDs.contains(tab.data.nodes[i].id) {
            tab.data.nodes[i].colorHex = hex
        }
        currentTab = tab
        if coalesced { scheduleSave() } else { save() }
    }

    public func batchUpdateSelectedNodesWeight(_ weight: String?, coalesced: Bool = false) {
        guard !selectedNodeIDs.isEmpty else { return }
        if coalesced { pushUndoCoalesced() } else { pushUndo() }
        var tab = currentTab
        let cleaned = weight?.trimmingCharacters(in: .whitespacesAndNewlines)
        for i in tab.data.nodes.indices where selectedNodeIDs.contains(tab.data.nodes[i].id) {
            tab.data.nodes[i].weight = (cleaned?.isEmpty ?? true) ? nil : cleaned
        }
        currentTab = tab
        syncTextFromCanvas()
        if coalesced { scheduleSave() } else { save() }
    }

    public func batchRecolorSelectedEdges(_ hex: String, coalesced: Bool = false) {
        let targets = allSelectedEdgeIDs
        guard !targets.isEmpty else { return }
        if coalesced { pushUndoCoalesced() } else { pushUndo() }
        var tab = currentTab
        for i in tab.data.edges.indices where targets.contains(tab.data.edges[i].id) {
            tab.data.edges[i].colorHex = hex
        }
        currentTab = tab
        if coalesced { scheduleSave() } else { save() }
    }

    public func batchUpdateSelectedEdgesWeight(_ weight: String?, coalesced: Bool = false) {
        let targets = allSelectedEdgeIDs
        guard !targets.isEmpty else { return }
        if coalesced { pushUndoCoalesced() } else { pushUndo() }
        var tab = currentTab
        let cleaned = weight?.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolved = (cleaned?.isEmpty ?? true) ? nil : cleaned
        for i in tab.data.edges.indices where targets.contains(tab.data.edges[i].id) {
            tab.data.edges[i].weight = resolved
            tab.data.edges[i].numericWeight = resolved.flatMap { Double($0) }
        }
        if resolved != nil { tab.settings.isWeighted = true }
        currentTab = tab
        syncTextFromCanvas()
        if coalesced { scheduleSave() } else { save() }
    }

    public func batchUpdateSelectedEdgesStyle(_ style: GraphEdgeStyle) {
        let targets = allSelectedEdgeIDs
        guard !targets.isEmpty else { return }
        pushUndo()
        var tab = currentTab
        for i in tab.data.edges.indices where targets.contains(tab.data.edges[i].id) {
            tab.data.edges[i].style = style
        }
        currentTab = tab
        save()
    }

    public func batchReverseSelectedEdges() {
        let targets = allSelectedEdgeIDs
        guard !targets.isEmpty else { return }
        pushUndo()
        var tab = currentTab
        for i in tab.data.edges.indices where targets.contains(tab.data.edges[i].id) {
            let oldSrc = tab.data.edges[i].source
            tab.data.edges[i].source = tab.data.edges[i].target
            tab.data.edges[i].target = oldSrc
        }
        tab.data.edges = GraphParsers.annotateParallelEdges(tab.data.edges, directed: tab.settings.isDirected)
        currentTab = tab
        syncTextFromCanvas()
        save()
    }

    public func addNote(at worldPoint: CGPoint = CGPoint(x: 110, y: -110)) {
        pushUndo()
        var tab = currentTab
        let offset = Double(tab.notes.count % 4) * 22.0
        tab.notes.append(GraphCanvasNote(
            title: "Note \(tab.notes.count + 1)",
            text: "Invariant / observation...",
            x: Double(worldPoint.x) + offset,
            y: Double(worldPoint.y) + offset
        ))
        currentTab = tab
        save()
    }

    public func addFloatingText(at worldPoint: CGPoint = CGPoint(x: 0, y: -155), colorHex: String = "#F0EEE9") {
        pushUndo()
        var tab = currentTab
        let offset = Double(tab.floatingTexts.count % 4) * 24.0
        tab.floatingTexts.append(GraphFloatingText(
            text: "DP[u] = ...",
            x: Double(worldPoint.x) + offset,
            y: Double(worldPoint.y) + offset,
            fontSize: 15,
            colorHex: colorHex
        ))
        currentTab = tab
        save()
    }

    public func addTab(name: String? = nil, text: String = "1 2\n2 3\n3 1") {
        let settings = GraphSettings(isDirected: false, isWeighted: false, isZeroIndexed: false, layout: .force)
        let parsed = GraphParsers.parse(rawText: text, settings: settings)
        let laidOut = GraphLayouts.apply(.force, to: parsed.data, rootId: parsed.settings.treeRootId)
        let tabName = name ?? "Graph \(tabs.count + 1)"
        tabs.append(GraphWorkspaceTab(name: tabName, inputText: text, settings: parsed.settings, data: laidOut))
        activeTabIndex = tabs.count - 1
        selectedNodeIDs.removeAll()
        selectedEdgeID = nil
        algorithmStartNodeID = currentTab.data.nodes.first?.id ?? "1"
        clearAlgorithm()
        refreshUndoFlags()
        save()
    }

    public func renameActiveTab(_ newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, tabs.indices.contains(activeTabIndex) else { return }
        tabs[activeTabIndex].name = trimmed
        save()
    }

    public func closeTab(at index: Int) {
        guard tabs.count > 1, tabs.indices.contains(index) else { return }
        let removedID = tabs[index].id
        undoStacks[removedID] = nil
        redoStacks[removedID] = nil
        tabs.remove(at: index)
        activeTabIndex = min(activeTabIndex, tabs.count - 1)
        selectedNodeIDs.removeAll()
        selectedEdgeID = nil
        clearAlgorithm()
        refreshUndoFlags()
        save()
    }

    public func splitMultiTestcases() {
        guard let cases = GraphParsers.detectMultiTestcases(currentTab.inputText) else { return }
        for tc in cases {
            addTab(name: tc.name, text: tc.text)
        }
    }

    // MARK: - Algorithm Execution

    public func runAlgorithm() {
        stopPlayback()
        let start = currentTab.data.nodes.contains(where: { $0.id == algorithmStartNodeID })
            ? algorithmStartNodeID
            : (currentTab.data.nodes.first?.id ?? "1")
        algorithmStartNodeID = start
        algorithmSteps = GraphAlgorithms.run(
            selectedAlgorithm,
            data: currentTab.data,
            startNodeId: start,
            isDirected: currentTab.settings.isDirected
        )
        currentStepIndex = 0
    }

    public func clearAlgorithm() {
        stopPlayback()
        algorithmSteps = []
        currentStepIndex = 0
    }

    public func togglePlayback() {
        if isPlayingAlgorithm {
            stopPlayback()
        } else {
            startPlayback()
        }
    }

    public func startPlayback() {
        guard !algorithmSteps.isEmpty else { return }
        if currentStepIndex >= algorithmSteps.count - 1 { currentStepIndex = 0 }
        isPlayingAlgorithm = true
        playbackTimer?.cancel()
        playbackTimer = Timer.publish(every: playbackInterval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self else { return }
                if self.currentStepIndex + 1 < self.algorithmSteps.count {
                    self.currentStepIndex += 1
                } else {
                    self.stopPlayback()
                }
            }
    }

    public func stopPlayback() {
        isPlayingAlgorithm = false
        playbackTimer?.cancel()
        playbackTimer = nil
    }

    // MARK: - Live Organic Force Physics (60 FPS Smooth Damping)

    public func moveNodes(_ ids: Set<String>, dx: Double, dy: Double) {
        guard tabs.indices.contains(activeTabIndex) else { return }
        var tab = tabs[activeTabIndex]
        for idx in tab.data.nodes.indices where ids.contains(tab.data.nodes[idx].id) {
            tab.data.nodes[idx].x += dx
            tab.data.nodes[idx].y += dy
        }
        // Direct mutation without triggering scheduleSave() / DispatchWorkItem churn on every pixel of drag!
        tabs[activeTabIndex] = tab
    }

    public func setPhysicsActive(_ active: Bool) {
        isPhysicsActive = active
        physicsTimer?.cancel()
        physicsTimer = nil
        guard active else {
            save()
            return
        }
        physicsTimer = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.stepPhysics()
            }
    }

    private func stepPhysics() {
        guard tabs.indices.contains(activeTabIndex) else { return }
        var tab = tabs[activeTabIndex]
        let n = tab.data.nodes.count
        guard n > 1 else { return }
        let idxMap = Dictionary(uniqueKeysWithValues: tab.data.nodes.enumerated().map { ($1.id, $0) })
        var fx = Array(repeating: 0.0, count: n)
        var fy = Array(repeating: 0.0, count: n)

        let repulsion = 6500.0
        for i in 0..<n {
            for j in (i + 1)..<n {
                let dx = tab.data.nodes[i].x - tab.data.nodes[j].x
                let dy = tab.data.nodes[i].y - tab.data.nodes[j].y
                let d2 = max(120.0, dx * dx + dy * dy)
                let d = sqrt(d2)
                let f = repulsion / d2
                fx[i] += (dx / d) * f
                fy[i] += (dy / d) * f
                fx[j] -= (dx / d) * f
                fy[j] -= (dy / d) * f
            }
        }

        let ideal = 135.0
        for e in tab.data.edges {
            guard let u = idxMap[e.source], let v = idxMap[e.target], u != v else { continue }
            let dx = tab.data.nodes[v].x - tab.data.nodes[u].x
            let dy = tab.data.nodes[v].y - tab.data.nodes[u].y
            let d = max(1.0, hypot(dx, dy))
            let f = (d - ideal) * 0.045
            fx[u] += (dx / d) * f
            fy[u] += (dy / d) * f
            fx[v] -= (dx / d) * f
            fy[v] -= (dy / d) * f
        }

        var maxSpeed = 0.0
        for i in 0..<n {
            fx[i] -= tab.data.nodes[i].x * 0.012
            fy[i] -= tab.data.nodes[i].y * 0.012
            let id = tab.data.nodes[i].id
            var v = velocities[id] ?? .zero
            v.dx = (v.dx + fx[i] * 0.16) * 0.84
            v.dy = (v.dy + fy[i] * 0.16) * 0.84
            let stepX = max(-9.5, min(9.5, v.dx))
            let stepY = max(-9.5, min(9.5, v.dy))
            tab.data.nodes[i].x += stepX
            tab.data.nodes[i].y += stepY
            velocities[id] = v
            maxSpeed = max(maxSpeed, hypot(stepX, stepY))
        }
        tabs[activeTabIndex] = tab
        if maxSpeed < 0.03 {
            // Graph has settled cleanly — pause idle timer until re-enabled.
            setPhysicsActive(false)
        }
    }
}

// MARK: - Graph Editor View (Official graph-editor.github.io Studio Design)

public struct GraphEditorView: View {
    @Bindable public var store: GraphEditorStore
    @Bindable public var ink: InkController
    @Bindable public var workspace: AppWorkspaceState

    @State private var viewportTransform = CanvasViewportTransform(pan: CGSize(width: 420, height: 300), zoom: 1.0)
    @State private var stageSize: CGSize = CGSize(width: 840, height: 600)
    @State private var isZoomLocked = false
    @State private var leftSection: LeftSection = .editor
    @State private var isCompactSidebarSheet = false
    @State private var showExportSheet = false
    @State private var showShortcutsSheet = false

    // Input & Generator states
    @State private var singleNodeInput: String = ""
    @State private var copiedInputToast: Bool = false
    @State private var customNText: String = ""
    @State private var presetN: Int = 7
    @State private var presetM: Int = 10
    @State private var presetWeighted: Bool = false

    // Rename Tab alert
    @State private var isRenamingTab = false
    @State private var renameTabDraft = ""

    // Note & Floating Text editing
    @State private var editingNoteID: UUID?
    @State private var editingTextID: UUID?
    @State private var noteDragTranslation: CGSize = .zero
    @State private var textDragTranslation: CGSize = .zero

    // Canvas drag / interaction state
    @State private var draggingNodeID: String?
    @State private var lastNodeDragWorld: CGPoint?
    @State private var didPushNodeDragUndo = false
    @State private var nodeWasSolelySelectedOnDown = false
    @State private var edgeWasSelectedOnDown = false
    @State private var edgeDraftSourceID: String?
    @State private var edgeDraftTargetScreen: CGPoint?
    @State private var connectSourceNodeID: String?
    @State private var hoverPointerScreen: CGPoint?
    @State private var gestureStartedWithModifier = false
    @State private var lastModifierToggleTime: TimeInterval = 0
    @State private var boxSelectOriginScreen: CGPoint?
    @State private var boxSelectCurrentScreen: CGPoint?
    @State private var lastEmptyCanvasTap: (time: TimeInterval, pt: CGPoint)?
    @State private var lastNodeTap: (time: TimeInterval, nodeID: String)?
    @State private var draftLassoScreen: [CGPoint] = []
    @State private var lastPanDrag: CGSize = .zero
    @State private var basePinchZoom: CGFloat?
    @State private var hasInitializedStage = false

    // Node Tracer state (batch weights + resizable bottom dock + setup popover)
    @State private var batchWeightDraft: String = ""
    @State private var batchEdgeWeightDraft: String = ""
    @State private var bottomDockDragStartHeight: CGFloat?
    @State private var bottomDockDragStartY: CGFloat?
    @State private var isBottomResizeHovered = false
    @State private var isTracerSetupPresented = false
    @State private var autoOpenTracerOnSelect = true

    private enum LeftSection: String, CaseIterable {
        case editor = "Editor"
        case algorithms = "Algorithms"
        case presets = "Presets"

        var icon: String {
            switch self {
            case .editor: return "doc.text"
            case .algorithms: return "cpu"
            case .presets: return "sparkles"
            }
        }
    }

    private var studio: GraphStudioPalette { GraphStudioPalette.forTheme(workspace.themeMode) }
    private var inkScope: String { "graph:\(store.currentTab.id.uuidString)" }
    private var swatchColors: [String] {
        // Distinct from legacy default hexes (#3B82F6 / #64748B) so every single swatch renders live on canvas!
        ["#2F81F7", "#10B981", "#F59E0B", "#EF4444", "#8B5CF6", "#06B6D4", "#EC4899", "#F97316", "#5B6B82", "#F0EEE9"]
    }

    private var isWhiteboardToolActive: Bool {
        ink.activeTool != .none
    }

    public init(store: GraphEditorStore, ink: InkController, workspace: AppWorkspaceState) {
        self.store = store
        self.ink = ink
        self.workspace = workspace
    }

    public var body: some View {
        withSheetsAndShortcuts(withStoreObservers(studioRootContent))
    }

    @ViewBuilder
    private var studioRootContent: some View {
        GeometryReader { rootGeo in
            let isCompact = rootGeo.size.width < 760
            let leftWidth: CGFloat = rootGeo.size.width < 1100 ? 284 : 322
            let tracerSideWidth: CGFloat = rootGeo.size.width < 1100 ? 302 : 328
            let dockTracerBottom = store.isInspectorOpen && (store.tracerPosition == .bottom || rootGeo.size.width < 1060)
            let dockTracerRight = store.isInspectorOpen && store.tracerPosition == .right && rootGeo.size.width >= 1060

            VStack(spacing: 0) {
                // Main 3-Column / Dockable Studio Area (No second topbar — all graph config & tools live cleanly in the Sidebar!)
                HStack(spacing: 0) {
                    if !workspace.isFullDisplayMode && !isCompact {
                        if store.isLeftPanelCollapsed {
                            collapsedLeftRail
                            Rectangle().fill(studio.border).frame(width: 1)
                        } else {
                            officialLeftPanel(isDrawer: false)
                                .frame(width: leftWidth)
                            Rectangle().fill(studio.border).frame(width: 1)
                        }
                    }

                    // Center Canvas + Optional Bottom-Docked Node Tracer
                    VStack(spacing: 0) {
                        graphCanvasStage
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        if !workspace.isFullDisplayMode && dockTracerBottom {
                            Rectangle().fill(studio.border).frame(height: 1)
                            nodeTracerPanel(isBottom: true, maxBottomHeight: max(220, rootGeo.size.height * 0.68))
                                .frame(height: min(store.tracerBottomHeight, max(220, rootGeo.size.height * 0.68)))
                                .clipped()
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    // Optional Right-Docked Node Tracer
                    if !workspace.isFullDisplayMode && dockTracerRight {
                        Rectangle().fill(studio.border).frame(width: 1)
                        nodeTracerPanel(isBottom: false, maxBottomHeight: 460)
                            .frame(width: tracerSideWidth)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .coordinateSpace(name: "graphEditorRoot")
            .background(studio.bgMain)
            .foregroundStyle(studio.textPrimary)
            .sheet(isPresented: $isCompactSidebarSheet) {
                officialLeftPanel(isDrawer: true)
                    .frame(minWidth: 300, idealWidth: 420, minHeight: 460)
                    .background(studio.bgSurface)
            }
            .onChange(of: workspace.isSidebarVisible) { _, visible in
                if isCompact {
                    isCompactSidebarSheet = visible
                } else {
                    withAnimation(.snappy(duration: 0.2)) {
                        store.isLeftPanelCollapsed = !visible
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func withStoreObservers<Content: View>(_ content: Content) -> some View {
        content
            .onAppear {
                presetWeighted = store.currentTab.settings.isWeighted
                syncCustomNField()
            }
            .onChange(of: store.activeTabIndex) { _, _ in
                store.refreshUndoFlags()
                presetWeighted = store.currentTab.settings.isWeighted
                syncCustomNField()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    fitGraphToStage(animated: true)
                }
            }
            .onChange(of: store.currentTab.data.nodes.count) { _, _ in
                syncCustomNField()
            }
            .onChange(of: store.selectedNodeIDs) { _, _ in
                syncBatchDraftsFromSelection()
            }
            .onChange(of: store.selectedEdgeIDs) { _, _ in
                syncBatchDraftsFromSelection()
            }
            .onChange(of: store.selectedEdgeID) { _, _ in
                syncBatchDraftsFromSelection()
            }
            .onChange(of: store.playbackInterval) { _, _ in
                if store.isPlayingAlgorithm { store.startPlayback() }
            }
            .onChange(of: workspace.indexingMode) { _, mode in
                let z = (mode == .zero)
                if store.currentTab.settings.isZeroIndexed != z {
                    store.toggleIndexing(toZeroIndexed: z)
                }
            }
    }

    @ViewBuilder
    private func withSheetsAndShortcuts<Content: View>(_ content: Content) -> some View {
        content
            .sheet(isPresented: $showExportSheet) {
                exportSheet
            }
            .sheet(isPresented: $showShortcutsSheet) {
                graphShortcutsSheet
            }
            .alert("Rename Graph Tab", isPresented: $isRenamingTab) {
                TextField("Graph name", text: $renameTabDraft)
                Button("Save") { store.renameActiveTab(renameTabDraft) }
                Button("Cancel", role: .cancel) {}
            }
            .onKeyPress(.delete) {
                if ink.activeTool == .none && editingNoteID == nil && editingTextID == nil && (!store.selectedNodeIDs.isEmpty || !store.allSelectedEdgeIDs.isEmpty) {
                    store.deleteSelection()
                    return .handled
                }
                return .ignored
            }
            .onKeyPress(.escape) {
                if connectSourceNodeID != nil {
                    connectSourceNodeID = nil
                    return .handled
                }
                if ink.activeTool != .none {
                    ink.activeTool = .none
                    return .handled
                }
                if !store.algorithmSteps.isEmpty {
                    store.clearAlgorithm()
                    return .handled
                }
                if editingNoteID != nil || editingTextID != nil {
                    editingNoteID = nil
                    editingTextID = nil
                    return .handled
                }
                if !store.selectedNodeIDs.isEmpty || !store.allSelectedEdgeIDs.isEmpty {
                    store.clearSelection()
                    store.activeCanvasTool = .select
                    return .handled
                }
                if store.isInspectorOpen {
                    withAnimation(.snappy(duration: 0.2)) { store.isInspectorOpen = false }
                    return .handled
                }
                store.activeCanvasTool = .select
                return .handled
            }
    }

    private func syncBatchDraftsFromSelection() {
        let selNodes = store.currentTab.data.nodes.filter { store.selectedNodeIDs.contains($0.id) }
        if let firstW = selNodes.first?.weight, selNodes.allSatisfy({ $0.weight == firstW }) {
            batchWeightDraft = firstW
        } else {
            batchWeightDraft = ""
        }
        let selEdgesSet = store.allSelectedEdgeIDs
        let selEdges = store.currentTab.data.edges.filter { selEdgesSet.contains($0.id) }
        if let firstEW = selEdges.first?.weight, selEdges.allSatisfy({ $0.weight == firstEW }) {
            batchEdgeWeightDraft = firstEW
        } else {
            batchEdgeWeightDraft = ""
        }
    }

    private func syncCustomNField() {
        let val = store.currentTab.settings.nodeCountPreserved ?? store.currentTab.data.nodes.count
        customNText = String(val)
    }

    // MARK: - 1. Official TopBar (Matching TopBar.tsx)

    private func officialTopBar(isCompact: Bool, availableWidth: CGFloat) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                // Left Cluster: Brand + Undo/Redo
                HStack(spacing: 8) {
                    if isCompact {
                        Button {
                            isCompactSidebarSheet = true
                        } label: {
                            Image(systemName: "sidebar.left")
                                .font(.system(size: 12, weight: .semibold))
                                .frame(width: 30, height: 30)
                                .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .help("Open Editor & Algorithms")
                    }

                    // Official CP Graph Mark + PRO Badge
                    HStack(spacing: 6) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(studio.isLight ? studio.accent : Color(hex: "#161B26"))
                                .frame(width: 28, height: 28)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .stroke(studio.accent.opacity(0.6), lineWidth: 1)
                                )
                            Image(systemName: "point.3.connected.trianglepath.dotted")
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundStyle(studio.isLight ? Color.white : studio.accentStrong)
                        }

                        Text("CP Graph")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(studio.textPrimary)

                        Text("PRO")
                            .font(CPHFont.mono(9, weight: .bold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 4))
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(studio.accentSoftBorder, lineWidth: 1))
                            .foregroundStyle(studio.isLight ? studio.accent : studio.accentStrong)
                    }

                    Rectangle().fill(studio.border).frame(width: 1, height: 16).padding(.horizontal, 2)

                    // Undo / Redo Pill (crisp studio capsule with center hairline)
                    HStack(spacing: 0) {
                        Button {
                            store.undo()
                        } label: {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 11.5, weight: .semibold))
                                .frame(width: 28, height: 28)
                                .contentShape(Rectangle())
                                .foregroundStyle(store.canUndo ? studio.textPrimary : studio.textDisabled)
                        }
                        .buttonStyle(.plain)
                        .disabled(!store.canUndo)
                        .help("Undo Graph Edit (⌘Z)")

                        Rectangle()
                            .fill(studio.border.opacity(0.85))
                            .frame(width: 1, height: 14)

                        Button {
                            store.redo()
                        } label: {
                            Image(systemName: "arrow.uturn.forward")
                                .font(.system(size: 11.5, weight: .semibold))
                                .frame(width: 28, height: 28)
                                .contentShape(Rectangle())
                                .foregroundStyle(store.canRedo ? studio.textPrimary : studio.textDisabled)
                        }
                        .buttonStyle(.plain)
                        .disabled(!store.canRedo)
                        .help("Redo Graph Edit (⇧⌘Z)")
                    }
                    .frame(height: 30)
                    .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 1))
                }

                Spacer(minLength: 16)

                // Right Configuration, Layout, Viewport & Actions Clusters
                HStack(spacing: 6) {
                    // 0-based / 1-based Toggle
                    Button {
                        let next = !store.currentTab.settings.isZeroIndexed
                        store.toggleIndexing(toZeroIndexed: next)
                        workspace.indexingMode = next ? .zero : .one
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "number")
                                .font(.system(size: 10, weight: .bold))
                            Text(store.currentTab.settings.isZeroIndexed ? "0-based" : "1-based")
                                .font(CPHFont.mono(11, weight: .semibold))
                        }
                        .padding(.horizontal, 8)
                        .frame(height: 30)
                        .background(
                            store.currentTab.settings.isZeroIndexed ? studio.accentSoftBg : studio.bgElevated,
                            in: RoundedRectangle(cornerRadius: 7)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 7)
                                .stroke(
                                    store.currentTab.settings.isZeroIndexed ? studio.accentSoftBorder : studio.border,
                                    lineWidth: 1
                                )
                        )
                        .foregroundStyle(
                            store.currentTab.settings.isZeroIndexed ? studio.accentSoftText : studio.textSecondary
                        )
                    }
                    .buttonStyle(.plain)
                    .help("Toggle 0-indexed / 1-indexed")

                    // Directed / Undirected Toggle
                    Button {
                        store.pushUndo()
                        var t = store.currentTab
                        t.settings.isDirected.toggle()
                        for i in t.data.edges.indices { t.data.edges[i].directed = t.settings.isDirected }
                        t.data.edges = GraphParsers.annotateParallelEdges(t.data.edges, directed: t.settings.isDirected)
                        store.currentTab = t
                        store.save()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: store.currentTab.settings.isDirected ? "arrow.right" : "minus")
                                .font(.system(size: 10, weight: .bold))
                            Text(store.currentTab.settings.isDirected ? "Directed" : "Undirected")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .padding(.horizontal, 8)
                        .frame(height: 30)
                        .background(
                            store.currentTab.settings.isDirected ? studio.accentSoftBg : studio.bgElevated,
                            in: RoundedRectangle(cornerRadius: 7)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 7)
                                .stroke(
                                    store.currentTab.settings.isDirected ? studio.accentSoftBorder : studio.border,
                                    lineWidth: 1
                                )
                        )
                        .foregroundStyle(
                            store.currentTab.settings.isDirected ? studio.accentSoftText : studio.textSecondary
                        )
                    }
                    .buttonStyle(.plain)
                    .help("Toggle Directed / Undirected")

                    // Weighted / Unweighted Toggle
                    Button {
                        store.pushUndo()
                        var t = store.currentTab
                        t.settings.isWeighted.toggle()
                        store.currentTab = t
                        store.syncTextFromCanvas()
                        store.save()
                    } label: {
                        HStack(spacing: 4) {
                            Text("W")
                                .font(CPHFont.mono(11, weight: .bold))
                            Text(store.currentTab.settings.isWeighted ? "Weighted" : "Unw")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .padding(.horizontal, 8)
                        .frame(height: 30)
                        .background(
                            store.currentTab.settings.isWeighted ? studio.badgeOkBg : studio.bgElevated,
                            in: RoundedRectangle(cornerRadius: 7)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 7)
                                .stroke(
                                    store.currentTab.settings.isWeighted ? studio.badgeOkBorder : studio.border,
                                    lineWidth: 1
                                )
                        )
                        .foregroundStyle(
                            store.currentTab.settings.isWeighted ? studio.badgeOkText : studio.textSecondary
                        )
                    }
                    .buttonStyle(.plain)
                    .help("Toggle Edge Weights")

                    // Sleek Layout Dropdown Menu (Official 6 Layouts — properly boxed on macOS & iPadOS!)
                    Menu {
                        Section("Graph Layouts · Auto-arrange") {
                            ForEach(GraphLayoutMode.allCases) { mode in
                                Button {
                                    store.applyLayout(mode)
                                    fitGraphToStage(animated: true)
                                } label: {
                                    Label("\(mode.displayName) — \(mode.subtitle)", systemImage: mode.symbolName)
                                }
                            }
                        }
                        Divider()
                        Button {
                            store.reverseAllEdges()
                            workspace.showToast("Reversed all edges (Gᵀ)")
                        } label: {
                            Label("Reverse All Edges (Gᵀ)", systemImage: "arrow.left.arrow.right")
                        }
                    } label: {
                        let cur = store.currentTab.settings.layout
                        HStack(spacing: 5) {
                            Image(systemName: cur.symbolName)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(studio.accent)
                            Text(cur.displayName)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(studio.textPrimary)
                                .lineLimit(1)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(studio.textMuted)
                        }
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .fixedSize()
                    .padding(.horizontal, 9)
                    .frame(height: 30)
                    .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 1))
                    .help("Auto-organize graph layout")

                    Rectangle().fill(studio.border).frame(width: 1, height: 16).padding(.horizontal, 3)

                    // Zoom, Lock, Fit & Physics (kept in TopBar with no bottom footer)
                    HStack(spacing: 3) {
                        Button {
                            withAnimation(.snappy(duration: 0.16)) {
                                applyAnchoredZoom(delta: -0.18, anchor: CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5))
                            }
                        } label: {
                            Image(systemName: "minus")
                                .font(.system(size: 10, weight: .bold))
                                .frame(width: 20, height: 22)
                        }
                        .buttonStyle(.plain)
                        .disabled(isZoomLocked)
                        .foregroundStyle(isZoomLocked ? studio.textDisabled : studio.textSecondary)

                        Button {
                            fitGraphToStage(animated: true)
                        } label: {
                            Text("\(Int((viewportTransform.zoom * 100).rounded()))%")
                                .font(CPHFont.mono(10.5, weight: .semibold))
                                .foregroundStyle(isZoomLocked ? studio.accentStrong : studio.textPrimary)
                                .frame(minWidth: 34)
                        }
                        .buttonStyle(.plain)
                        .help("Fit Graph to View")

                        Button {
                            withAnimation(.snappy(duration: 0.16)) {
                                applyAnchoredZoom(delta: 0.18, anchor: CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5))
                            }
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 10, weight: .bold))
                                .frame(width: 20, height: 22)
                        }
                        .buttonStyle(.plain)
                        .disabled(isZoomLocked)
                        .foregroundStyle(isZoomLocked ? studio.textDisabled : studio.textSecondary)

                        Button {
                            withAnimation(.snappy(duration: 0.16)) { isZoomLocked.toggle() }
                            let pct = Int((viewportTransform.zoom * 100).rounded())
                            workspace.showToast(isZoomLocked ? "Graph zoom locked at \(pct)%" : "Graph zoom unlocked")
                        } label: {
                            Image(systemName: isZoomLocked ? "lock.fill" : "lock.open")
                                .font(.system(size: 10, weight: .bold))
                                .frame(width: 22, height: 22)
                                .foregroundStyle(isZoomLocked ? studio.accentStrong : studio.textMuted)
                        }
                        .buttonStyle(.plain)
                        .help(isZoomLocked ? "Unlock Zoom" : "Lock Zoom")
                    }
                    .padding(.horizontal, 5)
                    .frame(height: 30)
                    .background(isZoomLocked ? studio.accentSoftBg : studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(isZoomLocked ? studio.accentSoftBorder : studio.border, lineWidth: 1))

                    Button {
                        store.setPhysicsActive(!store.isPhysicsActive)
                    } label: {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(store.isPhysicsActive ? studio.accent : studio.textDisabled)
                                .frame(width: 6, height: 6)
                            Text("Physics")
                                .font(.system(size: 11, weight: store.isPhysicsActive ? .semibold : .medium))
                        }
                        .padding(.horizontal, 8)
                        .frame(height: 30)
                        .background(store.isPhysicsActive ? studio.accentSoftBg : studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(store.isPhysicsActive ? studio.accentSoftBorder : studio.border, lineWidth: 1))
                        .foregroundStyle(store.isPhysicsActive ? studio.accentSoftText : studio.textSecondary)
                    }
                    .buttonStyle(.plain)
                    .help("Toggle Organic Physics Simulation")

                    Rectangle().fill(studio.border).frame(width: 1, height: 16).padding(.horizontal, 3)

                    // Export Button (Official Forest-Emerald / Cobalt Primary Action)
                    Button {
                        showExportSheet = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 11, weight: .semibold))
                            Text("Export")
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .padding(.horizontal, 10)
                        .frame(height: 30)
                        .background(studio.actionPrimary, in: RoundedRectangle(cornerRadius: 7))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.actionPrimaryBorder, lineWidth: 1))
                        .foregroundStyle(studio.actionPrimaryText)
                    }
                    .buttonStyle(.plain)
                    .help("Export C++, Python, Edge List & PNG")

                    // Clear Graph Button
                    Button {
                        store.clearGraph()
                        workspace.showToast("Cleared graph")
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 12, weight: .medium))
                            .frame(width: 30, height: 30)
                            .background(studio.clearBg, in: RoundedRectangle(cornerRadius: 7))
                            .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.clearBorder, lineWidth: 1))
                            .foregroundStyle(studio.clearText)
                    }
                    .buttonStyle(.plain)
                    .help("Clear Graph")

                    // Node Tracer Toggle + Dock Switcher (Side / Bottom)
                    HStack(spacing: 2) {
                        Button {
                            withAnimation(.snappy(duration: 0.2)) {
                                store.isInspectorOpen.toggle()
                            }
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: 12, weight: .semibold))
                                .frame(width: 26, height: 24)
                                .background(
                                    store.isInspectorOpen ? studio.accentSoftBg : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 5)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 5)
                                        .stroke(store.isInspectorOpen ? studio.accentSoftBorder : Color.clear, lineWidth: 1)
                                )
                                .foregroundStyle(store.isInspectorOpen ? studio.accentSoftText : studio.textMuted)
                        }
                        .buttonStyle(.plain)
                        .help("Toggle Node Tracer (\(store.tracerPosition == .bottom ? "Bottom Dock" : "Side Dock"))")

                        Button {
                            withAnimation(.snappy(duration: 0.2)) {
                                store.tracerPosition = (store.tracerPosition == .right) ? .bottom : .right
                                store.isInspectorOpen = true
                            }
                        } label: {
                            Image(systemName: store.tracerPosition == .bottom ? "rectangle.bottomthird.inset.filled" : "rectangle.rightthird.inset.filled")
                                .font(.system(size: 12, weight: .medium))
                                .frame(width: 26, height: 24)
                                .foregroundStyle(studio.accent)
                        }
                        .buttonStyle(.plain)
                        .help("Switch Node Tracer to \(store.tracerPosition == .bottom ? "Side Dock" : "Bottom Dock")")
                    }
                    .padding(.horizontal, 3)
                    .frame(height: 30)
                    .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 1))

                    // Shortcuts Help Button
                    Button {
                        showShortcutsSheet = true
                    } label: {
                        Image(systemName: "questionmark.circle")
                            .font(.system(size: 13))
                            .frame(width: 30, height: 30)
                            .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                            .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 1))
                            .foregroundStyle(studio.textMuted)
                    }
                    .buttonStyle(.plain)
                    .help("Graph Editor Shortcuts")
                }
            }
            .padding(.horizontal, 12)
            .frame(minWidth: max(0, availableWidth), minHeight: 46)
        }
        .background(studio.bgSurface)
    }

    private func topBarToolSegment(
        title: String,
        icon: String,
        isActive: Bool,
        isLaser: Bool,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        let activeBg: Color = isLaser
            ? (studio.isLight ? studio.accentSoftBg : Color(hex: "#E11D48"))
            : (studio.isLight ? studio.accentSoftBg : studio.accent)
        let activeFg: Color = isLaser
            ? (studio.isLight ? studio.accent : Color.white)
            : (studio.isLight ? studio.accent : studio.accentInk)

        return Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .semibold))
                Text(title)
                    .font(.system(size: 11, weight: isActive ? .semibold : .medium))
            }
            .padding(.horizontal, 8)
            .frame(height: 24)
            .background(isActive ? activeBg : Color.clear, in: RoundedRectangle(cornerRadius: 5))
            .overlay(
                RoundedRectangle(cornerRadius: 5)
                    .stroke(isActive && studio.isLight ? studio.accent : Color.clear, lineWidth: 1)
            )
            .foregroundStyle(isActive ? activeFg : studio.textSecondary)
        }
        .buttonStyle(.plain)
        .help(help)
    }

    // MARK: - 2. Collapsed Left Icon Rail (Exact LeftPanel.tsx Collapsed State)

    private var collapsedLeftRail: some View {
        VStack(spacing: 8) {
            Button {
                withAnimation(.snappy(duration: 0.2)) { store.isLeftPanelCollapsed = false }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 32, height: 32)
                    .foregroundStyle(studio.textMuted)
            }
            .buttonStyle(.plain)
            .help("Expand Sidebar")

            Rectangle().fill(studio.border).frame(width: 22, height: 1)

            ForEach(LeftSection.allCases, id: \.self) { sec in
                let active = leftSection == sec
                Button {
                    leftSection = sec
                    withAnimation(.snappy(duration: 0.2)) { store.isLeftPanelCollapsed = false }
                } label: {
                    Image(systemName: sec.icon)
                        .font(.system(size: 15, weight: .medium))
                        .frame(width: 34, height: 34)
                        .background(
                            active ? studio.accent.opacity(studio.isLight ? 0.22 : 0.18) : Color.clear,
                            in: RoundedRectangle(cornerRadius: 8)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(active && studio.isLight ? studio.accent : Color.clear, lineWidth: 1)
                        )
                        .foregroundStyle(active ? studio.accent : studio.textSecondary)
                }
                .buttonStyle(.plain)
                .help("Open \(sec.rawValue)")
            }

            Rectangle().fill(studio.border).frame(width: 22, height: 1)

            Button {
                store.addNote()
            } label: {
                Image(systemName: "note.text.badge.plus")
                    .font(.system(size: 15))
                    .frame(width: 34, height: 34)
                    .foregroundStyle(studio.textSecondary)
            }
            .buttonStyle(.plain)
            .help("Add Note Card on Canvas")

            Button {
                store.addFloatingText(colorHex: studio.isLight ? "#111318" : "#F0EEE9")
            } label: {
                Image(systemName: "textformat")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 34, height: 34)
                    .foregroundStyle(studio.textSecondary)
            }
            .buttonStyle(.plain)
            .help("Add Floating Text on Canvas")

            Spacer()

            Rectangle().fill(studio.border).frame(width: 22, height: 1)

            Button {
                fitGraphToStage(animated: true)
            } label: {
                Image(systemName: "viewfinder")
                    .font(.system(size: 14, weight: .medium))
                    .frame(width: 34, height: 34)
                    .foregroundStyle(studio.textSecondary)
            }
            .buttonStyle(.plain)
            .help("Fit Graph to Canvas")

            Button {
                withAnimation(.snappy(duration: 0.2)) { store.isInspectorOpen.toggle() }
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 34, height: 34)
                    .background(
                        store.isInspectorOpen ? studio.accentSoftBg : Color.clear,
                        in: RoundedRectangle(cornerRadius: 8)
                    )
                    .foregroundStyle(store.isInspectorOpen ? studio.accent : studio.textSecondary)
            }
            .buttonStyle(.plain)
            .help("Toggle Node Tracer")

            Button {
                showExportSheet = true
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 14, weight: .medium))
                    .frame(width: 34, height: 34)
                    .foregroundStyle(studio.textSecondary)
            }
            .buttonStyle(.plain)
            .help("Export Graph & Code")

            Button {
                showShortcutsSheet = true
            } label: {
                Image(systemName: "questionmark.circle")
                    .font(.system(size: 14, weight: .medium))
                    .frame(width: 34, height: 34)
                    .foregroundStyle(studio.textMuted)
            }
            .buttonStyle(.plain)
            .help("Shortcuts & Gestures")
        }
        .padding(.vertical, 10)
        .frame(width: 46)
        .background(studio.bgSurface)
    }

    // MARK: - 3. Expanded Official LeftPanel (Editor | Algorithms | Presets)

    private func officialLeftPanel(isDrawer: Bool) -> some View {
        VStack(spacing: 0) {
            // Classic 3-Tab Header
            HStack(spacing: 4) {
                ForEach(LeftSection.allCases, id: \.self) { sec in
                    let active = leftSection == sec
                    Button {
                        leftSection = sec
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: sec.icon)
                                .font(.system(size: 11, weight: .semibold))
                            Text(sec.rawValue)
                                .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(
                            active
                                ? (studio.isLight ? studio.accentSoftBg : studio.accent)
                                : Color.clear,
                            in: RoundedRectangle(cornerRadius: 6)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(active && studio.isLight ? studio.accent : Color.clear, lineWidth: 1)
                        )
                        .foregroundStyle(
                            active
                                ? (studio.isLight ? studio.accent : studio.accentInk)
                                : studio.textMuted
                        )
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                Button {
                    if isDrawer {
                        isCompactSidebarSheet = false
                    } else {
                        withAnimation(.snappy(duration: 0.2)) { store.isLeftPanelCollapsed = true }
                    }
                } label: {
                    Image(systemName: isDrawer ? "xmark" : "chevron.left")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 26, height: 26)
                        .foregroundStyle(studio.textMuted)
                }
                .buttonStyle(.plain)
                .help(isDrawer ? "Close Panel" : "Collapse Sidebar")
            }
            .padding(.horizontal, 8)
            .frame(height: 44)
            .background(studio.isLight ? studio.bgSurface : studio.bgMain)

            Rectangle().fill(studio.border).frame(height: 1)

            // Active Tab Body
            switch leftSection {
            case .editor:
                leftEditorTab
            case .algorithms:
                leftAlgorithmsTab
            case .presets:
                leftPresetsTab
            }

            Rectangle().fill(studio.border).frame(height: 1)

            // Compact Sidebar Utility Footer (Zoom/Lock, Export, Clear, Tracer, Shortcuts)
            sidebarUtilityFooter
        }
        .background(studio.bgSurface)
    }

    private var sidebarGraphConfigSection: some View {
        let isZero = store.currentTab.settings.isZeroIndexed
        let isDir = store.currentTab.settings.isDirected
        let isW = store.currentTab.settings.isWeighted

        return VStack(spacing: 6) {
            // Row 1: [# 1-based / 0-based]   [Directed / Undirected]
            HStack(spacing: 6) {
                Button {
                    let next = !isZero
                    store.toggleIndexing(toZeroIndexed: next)
                    workspace.indexingMode = next ? .zero : .one
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "number")
                            .font(.system(size: 10, weight: .bold))
                        Text(isZero ? "0-based" : "1-based")
                            .font(CPHFont.mono(11, weight: .semibold))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 28)
                    .background(isZero ? studio.accentSoftBg : studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(isZero ? studio.accentSoftBorder : studio.border, lineWidth: 0.9))
                    .foregroundStyle(isZero ? studio.accentSoftText : studio.textSecondary)
                }
                .buttonStyle(.plain)
                .help("Toggle 0-indexed / 1-indexed")

                Button {
                    store.pushUndo()
                    var t = store.currentTab
                    t.settings.isDirected.toggle()
                    for i in t.data.edges.indices { t.data.edges[i].directed = t.settings.isDirected }
                    t.data.edges = GraphParsers.annotateParallelEdges(t.data.edges, directed: t.settings.isDirected)
                    store.currentTab = t
                    store.save()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: isDir ? "arrow.right" : "minus")
                            .font(.system(size: 10, weight: .bold))
                        Text(isDir ? "Directed" : "Undirected")
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 28)
                    .background(isDir ? studio.accentSoftBg : studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(isDir ? studio.accentSoftBorder : studio.border, lineWidth: 0.9))
                    .foregroundStyle(isDir ? studio.accentSoftText : studio.textSecondary)
                }
                .buttonStyle(.plain)
                .help("Toggle Directed / Undirected")
            }

            // Row 2: [Weighted / Unweighted]   [Layout Selector Dropdown]
            HStack(spacing: 6) {
                Button {
                    store.pushUndo()
                    var t = store.currentTab
                    t.settings.isWeighted.toggle()
                    if t.settings.isWeighted {
                        for i in t.data.edges.indices where (t.data.edges[i].weight ?? "").isEmpty {
                            t.data.edges[i].weight = "1"
                            t.data.edges[i].numericWeight = 1
                        }
                    }
                    store.currentTab = t
                    store.syncTextFromCanvas()
                    store.save()
                } label: {
                    HStack(spacing: 4) {
                        Text("W")
                            .font(CPHFont.mono(10.5, weight: .bold))
                        Text(isW ? "Weighted" : "Unweighted")
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 28)
                    .background(isW ? studio.accentSoftBg : studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(isW ? studio.accentSoftBorder : studio.border, lineWidth: 0.9))
                    .foregroundStyle(isW ? studio.accentSoftText : studio.textSecondary)
                }
                .buttonStyle(.plain)
                .help("Toggle Edge Weights")

                Menu {
                    Section("Graph Layouts") {
                        ForEach(GraphLayoutMode.allCases) { mode in
                            Button {
                                store.applyLayout(mode)
                                fitGraphToStage(animated: true)
                            } label: {
                                Label(
                                    mode.displayName,
                                    systemImage: store.currentTab.settings.layout == mode ? "checkmark" : mode.symbolName
                                )
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: store.currentTab.settings.layout.symbolName)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(studio.accent)
                        Text(store.currentTab.settings.layout.displayName)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(studio.textPrimary)
                            .lineLimit(1)
                        Spacer(minLength: 2)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(studio.textMuted)
                    }
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity)
                    .frame(height: 28)
                    .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 0.9))
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .frame(maxWidth: .infinity)
                .help("Select Graph Layout")
            }
        }
    }

    private var sidebarUtilityFooter: some View {
        HStack(spacing: 5) {
            // Compact Zoom & Lock Control
            HStack(spacing: 1) {
                Button {
                    applyAnchoredZoom(delta: -0.15, anchor: CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5))
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 9.5, weight: .bold))
                        .frame(width: 20, height: 24)
                }
                .buttonStyle(.plain)
                .disabled(isZoomLocked)
                .foregroundStyle(isZoomLocked ? studio.textDisabled : studio.textSecondary)

                Menu {
                    Button("Fit Graph to Canvas") { fitGraphToStage(animated: true) }
                    Divider()
                    Button(isZoomLocked ? "Unlock Zoom" : "Lock Zoom") {
                        isZoomLocked.toggle()
                        workspace.showToast(isZoomLocked ? "Zoom locked" : "Zoom unlocked")
                    }
                    Divider()
                    ForEach([0.5, 0.75, 1.0, 1.25, 1.5, 2.0], id: \.self) { level in
                        Button("\(Int(level * 100))%") {
                            let c = CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5)
                            applyAnchoredZoom(to: CGFloat(level), anchor: c)
                        }
                    }
                } label: {
                    Text(verbatim: "\(Int((viewportTransform.zoom * 100).rounded()))%")
                        .font(CPHFont.mono(10, weight: .semibold))
                        .foregroundStyle(isZoomLocked ? studio.accent : studio.textPrimary)
                        .frame(minWidth: 34)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Zoom Presets & Fit")

                Button {
                    applyAnchoredZoom(delta: 0.15, anchor: CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5))
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 9.5, weight: .bold))
                        .frame(width: 20, height: 24)
                }
                .buttonStyle(.plain)
                .disabled(isZoomLocked)
                .foregroundStyle(isZoomLocked ? studio.textDisabled : studio.textSecondary)

                Button {
                    isZoomLocked.toggle()
                    workspace.showToast(isZoomLocked ? "Zoom locked" : "Zoom unlocked")
                } label: {
                    Image(systemName: isZoomLocked ? "lock.fill" : "lock.open")
                        .font(.system(size: 9.5, weight: .semibold))
                        .frame(width: 20, height: 24)
                        .foregroundStyle(isZoomLocked ? studio.accent : studio.textMuted)
                }
                .buttonStyle(.plain)
                .help(isZoomLocked ? "Unlock Zoom" : "Lock Zoom")
            }
            .padding(.horizontal, 4)
            .frame(height: 26)
            .background(isZoomLocked ? studio.accentSoftBg : studio.bgElevated, in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(isZoomLocked ? studio.accentSoftBorder : studio.border, lineWidth: 0.85))

            Spacer(minLength: 2)

            Button {
                showExportSheet = true
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(width: 26, height: 26)
                    .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(studio.border, lineWidth: 0.85))
                    .foregroundStyle(studio.textPrimary)
            }
            .buttonStyle(.plain)
            .help("Export C++, Python & Edge List")

            Button {
                store.clearGraph()
                workspace.showToast("Cleared graph")
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(width: 26, height: 26)
                    .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(studio.border, lineWidth: 0.85))
                    .foregroundStyle(studio.textMuted)
            }
            .buttonStyle(.plain)
            .help("Clear Graph")

            Button {
                withAnimation(.snappy(duration: 0.2)) { store.isInspectorOpen.toggle() }
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(width: 26, height: 26)
                    .background(store.isInspectorOpen ? studio.accentSoftBg : studio.bgElevated, in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(store.isInspectorOpen ? studio.accentSoftBorder : studio.border, lineWidth: 0.85))
                    .foregroundStyle(store.isInspectorOpen ? studio.accent : studio.textSecondary)
            }
            .buttonStyle(.plain)
            .help("Toggle Node / Edge Tracer")

            Button {
                showShortcutsSheet = true
            } label: {
                Image(systemName: "questionmark.circle")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(width: 26, height: 26)
                    .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(studio.border, lineWidth: 0.85))
                    .foregroundStyle(studio.textMuted)
            }
            .buttonStyle(.plain)
            .help("Graph Shortcuts & Gestures")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .background(studio.isLight ? studio.bgSurface : studio.bgMain)
    }

    // MARK: Left Tab 1 — Editor

    private var leftEditorTab: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Multi-Graph / Test Cases Tabs
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(Array(store.tabs.enumerated()), id: \.element.id) { idx, tab in
                        let active = idx == store.activeTabIndex
                        HStack(spacing: 4) {
                            Button {
                                store.activeTabIndex = idx
                            } label: {
                                Text(tab.name)
                                    .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                                    .lineLimit(1)
                            }
                            .buttonStyle(.plain)
                            .simultaneousGesture(TapGesture(count: 2).onEnded {
                                store.activeTabIndex = idx
                                renameTabDraft = tab.name
                                isRenamingTab = true
                            })

                            if store.tabs.count > 1 {
                                Button {
                                    store.closeTab(at: idx)
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 8.5, weight: .bold))
                                        .opacity(0.75)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            active
                                ? (studio.isLight ? studio.accentSoftBg : studio.accent)
                                : studio.bgElevated,
                            in: RoundedRectangle(cornerRadius: 6)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(
                                    active
                                        ? (studio.isLight ? studio.accent : studio.accentStrong)
                                        : studio.border,
                                    lineWidth: 1
                                )
                        )
                        .foregroundStyle(
                            active
                                ? (studio.isLight ? studio.accent : studio.accentInk)
                                : studio.textSecondary
                        )
                    }

                    Button {
                        store.addTab()
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "plus")
                                .font(.system(size: 10, weight: .bold))
                            Text("New")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(studio.border, lineWidth: 1))
                        .foregroundStyle(studio.textSecondary)
                    }
                    .buttonStyle(.plain)
                    .help("Add New Graph / Test Case")
                }
            }

            // Graph Configuration Toggles & Layout (1-based/0-based, Directed, Weighted, Layout & Physics)
            sidebarGraphConfigSection

            // GRAPH INPUT & COUNTS Header + Copy Button
            HStack {
                Text("GRAPH INPUT & COUNTS")
                    .font(.system(size: 10.5, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(studio.isLight ? studio.textMuted : studio.accent)
                Spacer()
                Button {
                    PlatformClipboard.copy(store.currentTab.inputText)
                    copiedInputToast = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { copiedInputToast = false }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: copiedInputToast ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 10))
                            .foregroundStyle(copiedInputToast ? studio.badgeOkText : studio.textSecondary)
                        Text(copiedInputToast ? "Copied" : "Copy")
                            .font(.system(size: 10.5, weight: .medium))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(studio.border, lineWidth: 1))
                    .foregroundStyle(studio.textSecondary)
                }
                .buttonStyle(.plain)
            }

            // 2-Column Nodes (N) & Edges (M) Auto/Custom Cards
            HStack(spacing: 8) {
                // Nodes (N)
                let isCustomN = store.currentTab.settings.nodeCountPreserved != nil
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        HStack(spacing: 3) {
                            Image(systemName: "number")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(studio.accent)
                            Text("NODES (N)")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(studio.textSecondary)
                        }
                        Spacer()
                        Button {
                            if isCustomN { store.setCustomNodeCount(nil) }
                        } label: {
                            Text(isCustomN ? "Custom ✕" : "Auto")
                                .font(CPHFont.mono(9.5, weight: .semibold))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(
                                    isCustomN ? studio.accentSoftBg : studio.badgeOkBg,
                                    in: RoundedRectangle(cornerRadius: 4)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4)
                                        .stroke(isCustomN ? studio.accentSoftBorder : studio.badgeOkBorder, lineWidth: 1)
                                )
                                .foregroundStyle(isCustomN ? studio.accentSoftText : studio.badgeOkText)
                        }
                        .buttonStyle(.plain)
                    }

                    TextField("0", text: $customNText)
                        .textFieldStyle(.plain)
                        .font(CPHFont.mono(15, weight: .bold))
                        .foregroundStyle(isCustomN ? studio.accentStrong : studio.textPrimary)
                        .onSubmit {
                            let trimmed = customNText.trimmingCharacters(in: .whitespaces)
                            if trimmed.isEmpty {
                                store.setCustomNodeCount(nil)
                            } else if let num = Int(trimmed), num >= 0 {
                                store.setCustomNodeCount(num)
                            }
                        }
                }
                .padding(9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(studio.border, lineWidth: 1))

                // Edges (M)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        HStack(spacing: 3) {
                            Image(systemName: "point.topleft.down.curvedto.point.bottomright.up")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(studio.accent)
                            Text("EDGES (M)")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(studio.textSecondary)
                        }
                        Spacer()
                        Text("Auto")
                            .font(CPHFont.mono(9.5, weight: .semibold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(studio.badgeOkBg, in: RoundedRectangle(cornerRadius: 4))
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(studio.badgeOkBorder, lineWidth: 1))
                            .foregroundStyle(studio.badgeOkText)
                    }

                    Text("\(store.currentTab.data.edges.count)")
                        .font(CPHFont.mono(15, weight: .bold))
                        .foregroundStyle(studio.textPrimary)
                }
                .padding(9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(studio.border, lineWidth: 1))
            }

            // Note & Floating Text 2-Button Row
            HStack(spacing: 6) {
                Button {
                    let center = viewportTransform.screenToWorld(CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.3))
                    store.addNote(at: center)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "note.text")
                            .font(.system(size: 11.5))
                            .foregroundStyle(studio.accent)
                        Text("Note")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(studio.textPrimary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(studio.border, lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button {
                    let center = viewportTransform.screenToWorld(CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.22))
                    store.addFloatingText(at: center, colorHex: studio.isLight ? "#111318" : "#F0EEE9")
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "textformat")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(studio.accent)
                        Text("Text")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(studio.textPrimary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(studio.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            // Edges List Header + u v [w] pill + Clear
            HStack {
                HStack(spacing: 6) {
                    Text("Edges List")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(studio.isLight ? studio.textPrimary : studio.accent)
                    Text("u v [w]")
                        .font(CPHFont.mono(10))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 4))
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(studio.border, lineWidth: 1))
                        .foregroundStyle(studio.textSecondary)
                }
                Spacer()
                Button {
                    store.syncFromText("", recordUndo: true)
                } label: {
                    Text("Clear")
                        .font(.system(size: 10.5, weight: .medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(studio.clearBg, in: RoundedRectangle(cornerRadius: 5))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(studio.clearBorder, lineWidth: 1))
                        .foregroundStyle(studio.clearText)
                }
                .buttonStyle(.plain)
            }

            // Multi-Testcase Auto-Detection Banner
            if let multi = GraphParsers.detectMultiTestcases(store.currentTab.inputText) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11))
                        .foregroundStyle(studio.accent)
                    Text("Detected \(multi.count) Test Cases (T=\(multi.count))")
                        .font(.system(size: 10.5, weight: .medium))
                        .lineLimit(1)
                    Spacer()
                    Button("Split into Tabs") {
                        store.splitMultiTestcases()
                    }
                    .font(.system(size: 10.5, weight: .semibold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(studio.accent, in: RoundedRectangle(cornerRadius: 5))
                    .foregroundStyle(studio.accentInk)
                    .buttonStyle(.plain)
                }
                .padding(8)
                .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(studio.accentSoftBorder, lineWidth: 1))
            }

            // Monospace Edge List Code Editor
            TextEditor(text: Binding(
                get: { store.currentTab.inputText },
                set: { newVal in
                    store.pushUndoCoalesced()
                    store.syncFromText(newVal, recordUndo: false)
                }
            ))
            .font(CPHFont.mono(12))
            .scrollContentBackground(.hidden)
            .padding(8)
            .frame(minHeight: 150, maxHeight: .infinity)
            .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(studio.border, lineWidth: 1))
        }
        .padding(11)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Left Tab 2 — Algorithms

    private var leftAlgorithmsTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("ALGORITHM TO RUN")
                        .font(.system(size: 10.5, weight: .bold))
                        .tracking(0.6)
                        .foregroundStyle(studio.isLight ? studio.textMuted : studio.accent)

                    Picker("Algorithm", selection: $store.selectedAlgorithm) {
                        ForEach(GraphAlgorithmKind.allCases) { kind in
                            Text("\(kind.displayName)").tag(kind)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(studio.border, lineWidth: 1))
                }

                if store.selectedAlgorithm.needsStartNode {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(store.selectedAlgorithm.isTreeRooted ? "ROOT NODE" : "STARTING VERTEX")
                            .font(.system(size: 10.5, weight: .bold))
                            .tracking(0.6)
                            .foregroundStyle(studio.isLight ? studio.textMuted : studio.accent)

                        Picker("Start Node", selection: $store.algorithmStartNodeID) {
                            ForEach(store.currentTab.data.nodes) { node in
                                Text("Node \(node.label)").tag(node.id)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(studio.border, lineWidth: 1))
                    }
                }

                // Official Algorithm Details Card
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Algorithm Details:")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(studio.isLight ? studio.textPrimary : studio.accent)
                        Spacer()
                        Text(store.selectedAlgorithm.category)
                            .font(CPHFont.mono(9.5, weight: .medium))
                            .foregroundStyle(studio.textMuted)
                    }
                    Text(store.selectedAlgorithm.detailDescription)
                        .font(.system(size: 11.5))
                        .foregroundStyle(studio.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineSpacing(2)
                }
                .padding(11)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(studio.border, lineWidth: 1))

                // Launch Algorithm Tracer Button (Official Emerald / Cobalt Primary Action)
                Button {
                    store.runAlgorithm()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 11))
                        Text("Launch Algorithm Tracer")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(studio.actionPrimary, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(studio.actionPrimaryBorder, lineWidth: 1))
                    .foregroundStyle(studio.actionPrimaryText)
                }
                .buttonStyle(.plain)
                .disabled(store.currentTab.data.nodes.isEmpty)
                .opacity(store.currentTab.data.nodes.isEmpty ? 0.5 : 1.0)

                if !store.algorithmSteps.isEmpty {
                    Button {
                        store.clearAlgorithm()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "xmark.circle")
                            Text("Clear Active Trace")
                        }
                        .font(.system(size: 11, weight: .medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 1))
                        .foregroundStyle(studio.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
        }
    }

    // MARK: Left Tab 3 — Presets & Generators

    private var leftPresetsTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                // Parameter Sliders Card
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text("Vertices (N)")
                                .font(.system(size: 11.5))
                                .foregroundStyle(studio.textSecondary)
                            Spacer()
                            Text("\(presetN)")
                                .font(CPHFont.mono(12, weight: .bold))
                                .foregroundStyle(studio.accent)
                        }
                        Slider(
                            value: Binding(get: { Double(presetN) }, set: { presetN = Int($0.rounded()) }),
                            in: 3...25,
                            step: 1
                        )
                        .tint(studio.accent)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text("Edges (M, for DAG)")
                                .font(.system(size: 11.5))
                                .foregroundStyle(studio.textSecondary)
                            Spacer()
                            Text("\(presetM)")
                                .font(CPHFont.mono(12, weight: .bold))
                                .foregroundStyle(studio.accent)
                        }
                        Slider(
                            value: Binding(get: { Double(presetM) }, set: { presetM = Int($0.rounded()) }),
                            in: 2...35,
                            step: 1
                        )
                        .tint(studio.accent)
                    }

                    Toggle(isOn: $presetWeighted) {
                        Text("Generate Random Weights [1..10]")
                            .font(.system(size: 11.5))
                            .foregroundStyle(studio.textSecondary)
                    }
                    #if os(macOS)
                    .toggleStyle(.checkbox)
                    #endif
                    .tint(studio.accent)
                }
                .padding(11)
                .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(studio.border, lineWidth: 1))

                // Official 7 Generator Preset Cards
                VStack(spacing: 7) {
                    presetCard(title: "Bamboo / Line Graph", desc: "Tests linear chains & recursion limit", kind: .bamboo)
                    presetCard(title: "Star Graph", desc: "Central hub connected to all leaves", kind: .star)
                    presetCard(title: "Random Tree", desc: "Connected acyclic graph", kind: .randomTree)
                    presetCard(title: "Random DAG", desc: "Directed Acyclic Graph for topological sorting", kind: .randomDAG)
                    presetCard(title: "Complete Clique (K_n)", desc: "Every vertex connected to every other vertex", kind: .complete)
                    presetCard(title: "Grid Lattice", desc: "2D matrix / coordinate grid graph", kind: .grid)
                    presetCard(title: "Cycle Graph (C_n)", desc: "Single closed cycle / ring", kind: .cycle)
                }
            }
            .padding(12)
        }
    }

    private func presetCard(title: String, desc: String, kind: GraphGeneratorKind) -> some View {
        Button {
            store.pushUndo()
            let res = GraphGenerators.generate(
                kind,
                options: GraphGenerators.Options(
                    nodeCount: presetN,
                    rows: 3,
                    cols: 4,
                    isZeroIndexed: store.currentTab.settings.isZeroIndexed,
                    isWeighted: presetWeighted,
                    minWeight: 1,
                    maxWeight: 10
                )
            )
            var t = store.currentTab
            t.data = res.data
            t.settings = res.settings
            t.inputText = GraphParsers.serializeToCPInput(res.data, settings: res.settings)
            store.currentTab = t
            store.selectedNodeIDs.removeAll()
            store.selectedEdgeID = nil
            store.clearAlgorithm()
            store.save()
            fitGraphToStage(animated: true)
            workspace.showToast("Generated \(title)")
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(studio.textPrimary)
                Text(desc)
                    .font(.system(size: 10.5))
                    .foregroundStyle(studio.textMuted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 11)
            .padding(.vertical, 9)
            .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(studio.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: - 4. Center Canvas Stage (Matching Canvas.tsx)

    private var graphCanvasStage: some View {
        GeometryReader { geo in
            ZStack {
                #if os(macOS)
                MacCanvasScrollMonitorView(
                    onScrollPan: { delta in
                        viewportTransform.pan.width += delta.width
                        viewportTransform.pan.height += delta.height
                    },
                    onScrollZoom: { delta, anchor in
                        applyAnchoredZoom(delta: delta, anchor: anchor)
                    },
                    onModifierClick: { pt in
                        handleModifierMultiSelectClick(at: pt)
                    }
                )
                .frame(width: geo.size.width, height: geo.size.height)
                .allowsHitTesting(false)
                #endif

                // Dot-Grid Background + Edges + Nodes + Lasso + Live Connect Preview
                Canvas { context, size in
                    let _ = store.canvasRenderRevision
                    let _ = hoverPointerScreen
                    let _ = connectSourceNodeID
                    drawStudioDotGrid(context: &context, size: size)
                    drawEdges(context: &context)
                    drawNodes(context: &context)
                    drawDraftEdgeAndLasso(context: &context)
                }
                .contentShape(Rectangle())
                .onContinuousHover { phase in
                    switch phase {
                    case .active(let pt):
                        hoverPointerScreen = pt
                    case .ended:
                        hoverPointerScreen = nil
                    }
                }
                .gesture(canvasInteractionGesture)
                #if os(iOS)
                .simultaneousGesture(
                    MagnificationGesture()
                        .onChanged { mag in
                            guard !isZoomLocked else { return }
                            if basePinchZoom == nil { basePinchZoom = viewportTransform.zoom }
                            let target = min(3.5, max(0.3, (basePinchZoom ?? 1.0) * mag))
                            let center = CGPoint(x: geo.size.width * 0.5, y: geo.size.height * 0.5)
                            applyAnchoredZoom(to: target, anchor: center)
                        }
                        .onEnded { _ in basePinchZoom = nil }
                )
                #endif

                // Draggable & Editable Floating Borderless Texts
                ForEach(store.currentTab.floatingTexts) { item in
                    graphFloatingTextItem(item)
                }

                // Draggable & Editable Sticky Notes
                ForEach(store.currentTab.notes) { note in
                    graphNoteCard(note)
                }

                // Unified Whiteboard Pen / Pencil / Highlighter / Eraser / Lasso / Tape / Laser Ink Layer
                WorldInkOverlayView(
                    ink: ink,
                    scope: inkScope,
                    theme: workspace.themeMode,
                    transform: viewportTransform,
                    onScrollPan: { delta in
                        viewportTransform.pan.width += delta.width
                        viewportTransform.pan.height += delta.height
                    },
                    onScrollZoom: { delta, anchor in
                        applyAnchoredZoom(delta: delta, anchor: anchor)
                    },
                    onLassoLoopCompleted: { worldPoly in
                        selectGraphElementsInPolygon(worldPoly)
                        ink.activeTool = .none
                    }
                )
                .allowsHitTesting(ink.activeTool != .none)

                // Official Centered Floating WhiteboardToolbar, Connect Mode Banner, or Quick Selection Pill
                if isWhiteboardToolActive {
                    VStack {
                        officialWhiteboardToolbar
                            .padding(.top, 10)
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                } else if let srcID = connectSourceNodeID {
                    let srcLbl = store.currentTab.data.nodes.first(where: { $0.id == srcID })?.label ?? srcID
                    VStack {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.up.right.circle.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(studio.accent)
                            Text("Connecting from Node \(srcLbl) — click target node")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(studio.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Button("Cancel") {
                                connectSourceNodeID = nil
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(studio.bgElevated, in: Capsule())
                            .overlay(Capsule().stroke(studio.border, lineWidth: 0.85))
                            .foregroundStyle(studio.textSecondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(studio.bgSurface.opacity(0.96), in: Capsule())
                        .overlay(Capsule().stroke(studio.accent.opacity(0.65), lineWidth: 1.1))
                        .shadow(color: .black.opacity(studio.isLight ? 0.1 : 0.35), radius: 10, y: 4)
                        .padding(.horizontal, 12)
                        .padding(.top, 10)
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                } else if !store.isInspectorOpen && (!store.selectedNodeIDs.isEmpty || !store.allSelectedEdgeIDs.isEmpty) {
                    // Contextual Quick Selection Pill (only shown when Node/Edge Tracer is closed)
                    VStack {
                        selectionActionPill
                            .padding(.top, 10)
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                if !workspace.isFullDisplayMode && geo.size.width < 760 {
                    VStack {
                        HStack {
                            Button {
                                isCompactSidebarSheet = true
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "sidebar.left")
                                        .font(.system(size: 11, weight: .semibold))
                                    Text("Editor")
                                        .font(.system(size: 11, weight: .semibold))
                                        .lineLimit(1)
                                        .fixedSize(horizontal: true, vertical: false)
                                }
                                .padding(.horizontal, 10)
                                .frame(height: 28)
                                .background(studio.bgSurface.opacity(0.94), in: Capsule())
                                .overlay(Capsule().stroke(studio.border, lineWidth: 1))
                                .foregroundStyle(studio.textPrimary)
                            }
                            .buttonStyle(.plain)
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .padding(.top, isWhiteboardToolActive || connectSourceNodeID != nil || (!store.isInspectorOpen && (!store.selectedNodeIDs.isEmpty || !store.allSelectedEdgeIDs.isEmpty)) ? 54 : 12)
                        Spacer()
                    }
                }

                // Official Floating AlgorithmControls Card (Bottom-Center)
                if !store.algorithmSteps.isEmpty {
                    VStack {
                        Spacer()
                        officialAlgorithmPlayerCard
                            .frame(maxWidth: min(640, max(320, geo.size.width - 28)))
                            .padding(.horizontal, 14)
                            .padding(.bottom, 12)
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .coordinateSpace(name: "graphStage")
            .background(studio.canvasBg)
            .clipped()
            .onAppear {
                stageSize = geo.size
                if !hasInitializedStage {
                    hasInitializedStage = true
                    fitGraphToStage(animated: false)
                }
            }
            .onChange(of: geo.size) { _, newSize in
                let oldSize = stageSize
                stageSize = newSize
                if oldSize.width > 10 && oldSize.height > 10 {
                    viewportTransform.pan.width += (newSize.width - oldSize.width) * 0.5
                    viewportTransform.pan.height += (newSize.height - oldSize.height) * 0.5
                }
            }
        }
    }

    // MARK: - Official Floating WhiteboardToolbar (Matching WhiteboardToolbar.tsx)

    private var officialWhiteboardToolbar: some View {
        let isLaser = ink.activeTool == .laser
        let strokeCount = ink.strokes(for: inkScope).count + ink.tapes(for: inkScope).count
        let barRow = HStack(spacing: 6) {
            if isLaser {
                HStack(spacing: 6) {
                    ForEach(LaserColorPreset.allCases) { lc in
                        let selected = ink.laserColor == lc
                        Button {
                            ink.laserColor = lc
                        } label: {
                            Circle()
                                .fill(lc.swatchColor)
                                .frame(width: 16, height: 16)
                                .shadow(color: lc.haloColor.opacity(0.8), radius: 4)
                                .padding(3)
                                .overlay(
                                    Circle().stroke(selected ? (studio.isLight ? studio.accent : Color.white) : Color.clear, lineWidth: 2)
                                )
                        }
                        .buttonStyle(.plain)
                        .help(lc.label)
                    }
                }

                Rectangle().fill(studio.border).frame(width: 1, height: 16)

                Text("Draw like a pen · fades gradually on release")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(studio.textSecondary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)

                Button {
                    ink.activeTool = .none
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                        Text("Done")
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(studio.isLight ? studio.accent : Color(hex: "#F0EEE9"), in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(studio.isLight ? Color.white : Color(hex: "#111318"))
                }
                .buttonStyle(.plain)
            } else {
                // Instruments: Pen | Highlight | Pencil | Eraser | Tape | Lasso (Unified Single-Accent Chrome)
                HStack(spacing: 3) {
                    wbToolChip("Pen", icon: "pencil.tip", tool: .fountainPen, activeBg: studio.accent, activeFg: studio.accentInk)
                    wbToolChip("Highlight", icon: "highlighter", tool: .highlighter, activeBg: studio.accent, activeFg: studio.accentInk)
                    wbToolChip("Pencil", icon: "pencil", tool: .pencil, activeBg: studio.accent, activeFg: studio.accentInk)
                    wbToolChip("Eraser", icon: "eraser", tool: .eraser, activeBg: studio.accent, activeFg: studio.accentInk)
                    wbToolChip("Tape", icon: "rectangle.dashed", tool: .tape, activeBg: studio.accent, activeFg: studio.accentInk)
                    wbToolChip("Lasso", icon: "lasso", tool: .lasso, activeBg: studio.accent, activeFg: studio.accentInk)
                }

                Rectangle().fill(studio.border).frame(width: 1, height: 16)

                // Ink Color Swatches
                HStack(spacing: 4) {
                    ForEach(InkColorPreset.allCases) { preset in
                        let selected = ink.inkColor == preset
                        Button {
                            ink.inkColor = preset
                            if ink.activeTool == .eraser || ink.activeTool == .lasso {
                                ink.activeTool = .fountainPen
                            }
                        } label: {
                            Circle()
                                .fill(preset.color(for: workspace.themeMode))
                                .frame(width: 15, height: 15)
                                .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 1))
                                .padding(2.5)
                                .overlay(
                                    Circle().stroke(selected ? (studio.isLight ? studio.accent : Color.white) : Color.clear, lineWidth: 1.8)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Rectangle().fill(studio.border).frame(width: 1, height: 16)

                // 3 Stroke Thickness Dots (Thin / Medium / Thick)
                HStack(spacing: 3) {
                    ForEach(InkSizePreset.allCases) { sz in
                        let dot: CGFloat = sz == .fine ? 4.5 : (sz == .medium ? 7.5 : 11.0)
                        let selected = ink.inkSize == sz
                        Button {
                            ink.inkSize = sz
                        } label: {
                            Circle()
                                .fill(selected ? studio.textPrimary : studio.textMuted)
                                .frame(width: dot, height: dot)
                                .frame(width: 24, height: 24)
                                .background(selected ? studio.bgHover : Color.clear, in: RoundedRectangle(cornerRadius: 5))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 5)
                                        .stroke(selected ? studio.border : Color.clear, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .help("\(sz.label) stroke")
                    }
                }

                Rectangle().fill(studio.border).frame(width: 1, height: 16)

                // Clear Ink
                Button {
                    ink.clearScope(inkScope)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "trash")
                            .font(.system(size: 11))
                        Text("Clear Ink")
                            .font(.system(size: 11, weight: .medium))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 5)
                    .foregroundStyle(strokeCount > 0 ? Color(hex: "#F43F5E") : studio.textDisabled)
                }
                .buttonStyle(.plain)
                .disabled(strokeCount == 0)

                // Done
                Button {
                    ink.activeTool = .none
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                        Text("Done")
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(studio.isLight ? studio.accent : Color(hex: "#F0EEE9"), in: RoundedRectangle(cornerRadius: 6))
                    .foregroundStyle(studio.isLight ? Color.white : Color(hex: "#111318"))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)

        return ViewThatFits(in: .horizontal) {
            barRow
                .fixedSize(horizontal: true, vertical: false)
                .background(studio.bgSurface.opacity(0.96), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(studio.border, lineWidth: 1))
                .shadow(color: .black.opacity(studio.isLight ? 0.12 : 0.45), radius: 14, y: 6)

            ScrollView(.horizontal, showsIndicators: false) {
                barRow
            }
            .frame(maxWidth: max(220, stageSize.width - 28))
            .background(studio.bgSurface.opacity(0.96), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(studio.border, lineWidth: 1))
            .shadow(color: .black.opacity(studio.isLight ? 0.12 : 0.45), radius: 14, y: 6)
        }
    }

    private func wbToolChip(_ title: String, icon: String, tool: InkToolKind, activeBg: Color, activeFg: Color) -> some View {
        let active = ink.activeTool == tool
        return Button {
            ink.activeTool = tool
        } label: {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .semibold))
                Text(title)
                    .font(.system(size: 11, weight: active ? .semibold : .medium))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 5)
            .background(active ? (studio.isLight ? studio.accentSoftBg : activeBg) : Color.clear, in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(active && studio.isLight ? studio.accent : Color.clear, lineWidth: 1))
            .foregroundStyle(active ? (studio.isLight ? studio.accent : activeFg) : studio.textSecondary)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Contextual Selection Pill

    private var selectionActionPill: some View {
        let edgeCount = store.allSelectedEdgeIDs.count
        let nodeCount = store.selectedNodeIDs.count
        let pillRow = HStack(spacing: 8) {
            if nodeCount > 0 && edgeCount > 0 {
                Text("\(nodeCount)N · \(edgeCount)E")
                    .font(CPHFont.mono(11, weight: .bold))
                    .foregroundStyle(studio.accentStrong)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            } else if nodeCount > 0 {
                let singleLabel = store.currentTab.data.nodes.first(where: { $0.id == store.selectedNodeIDs.first })?.label ?? store.selectedNodeIDs.first ?? ""
                Text(nodeCount == 1 ? "Node \(singleLabel)" : "\(nodeCount) nodes")
                    .font(CPHFont.mono(11, weight: .bold))
                    .foregroundStyle(studio.accentStrong)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)

                HStack(spacing: 4) {
                    ForEach(swatchColors.prefix(6), id: \.self) { hex in
                        Button {
                            store.recolorSelectedNodes(hex)
                        } label: {
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 14, height: 14)
                                .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Rectangle().fill(studio.border).frame(width: 1, height: 14)

                if nodeCount == 1, let nid = store.selectedNodeIDs.first {
                    Button {
                        connectSourceNodeID = nid
                        workspace.showToast("Click another node to connect from \(singleLabel)")
                    } label: {
                        Label("Connect", systemImage: "arrow.up.right")
                            .font(.system(size: 11, weight: .medium))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(studio.textPrimary)
                    .help("Connect Edge from Node (or double-click node)")

                    Button {
                        store.setTreeRoot(nodeID: nid)
                        workspace.showToast("Set \(singleLabel) as tree root / start")
                    } label: {
                        Label("Root", systemImage: "crown")
                            .font(.system(size: 11, weight: .medium))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(studio.accentStrong)
                }
            } else if edgeCount > 1 {
                Text("\(edgeCount) edges")
                    .font(CPHFont.mono(11, weight: .bold))
                    .foregroundStyle(studio.accentStrong)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            } else if let eid = store.selectedEdgeID ?? store.selectedEdgeIDs.first,
                      let edge = store.currentTab.data.edges.first(where: { $0.id == eid }) {
                Text("Edge \(edge.source)\(edge.directed ? "→" : "—")\(edge.target)")
                    .font(CPHFont.mono(11, weight: .bold))
                    .foregroundStyle(studio.accentStrong)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }

            Button {
                withAnimation(.snappy(duration: 0.2)) { store.isInspectorOpen.toggle() }
            } label: {
                Label("Tracer", systemImage: "slider.horizontal.3")
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .foregroundStyle(store.isInspectorOpen ? studio.accent : studio.textPrimary)
            }
            .buttonStyle(.plain)
            .help("Open / Close Node Tracer")

            Button {
                store.deleteSelection()
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Color(hex: "#F43F5E"))
            }
            .buttonStyle(.plain)
            .help("Delete Selection (Del)")

            Button {
                store.clearSelection()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(studio.textMuted)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)

        return ViewThatFits(in: .horizontal) {
            pillRow
                .fixedSize(horizontal: true, vertical: false)
                .background(studio.bgSurface.opacity(0.95), in: Capsule())
                .overlay(Capsule().stroke(studio.border, lineWidth: 1))
                .shadow(color: .black.opacity(studio.isLight ? 0.1 : 0.35), radius: 10, y: 4)

            ScrollView(.horizontal, showsIndicators: false) {
                pillRow
            }
            .frame(maxWidth: max(220, stageSize.width - 28))
            .background(studio.bgSurface.opacity(0.95), in: Capsule())
            .overlay(Capsule().stroke(studio.border, lineWidth: 1))
            .shadow(color: .black.opacity(studio.isLight ? 0.1 : 0.35), radius: 10, y: 4)
        }
    }

    // MARK: - 5. Official AlgorithmControls Card (Matching AlgorithmControls.tsx)

    private var officialAlgorithmPlayerCard: some View {
        let step = store.currentAlgoStep
        return VStack(alignment: .leading, spacing: 8) {
            // Top Row: Emerald/Blue Dot + Title + Step Pill | Speed Pill + Close
            HStack(spacing: 8) {
                Circle()
                    .fill(studio.isLight ? studio.accent : Color(hex: "#10B981"))
                    .frame(width: 9, height: 9)

                Text(step?.title ?? "")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(studio.textPrimary)
                    .lineLimit(1)

                Text("Step \(store.currentStepIndex + 1) / \(store.algorithmSteps.count)")
                    .font(CPHFont.mono(11, weight: .semibold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(studio.bgElevated, in: Capsule())
                    .overlay(Capsule().stroke(studio.border, lineWidth: 1))
                    .foregroundStyle(studio.textSecondary)

                Spacer()

                // Speed Selector Pill
                HStack(spacing: 4) {
                    Image(systemName: "gauge.medium")
                        .font(.system(size: 11))
                        .foregroundStyle(studio.accent)
                    Picker("Speed", selection: $store.playbackInterval) {
                        Text("Fast (0.3s)").tag(0.3)
                        Text("Normal (0.8s)").tag(0.8)
                        Text("Slow (1.5s)").tag(1.5)
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(width: 104)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 1))

                Button {
                    store.clearAlgorithm()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 26, height: 26)
                        .foregroundStyle(studio.textMuted)
                }
                .buttonStyle(.plain)
                .help("Close Tracer (Esc)")
            }

            Rectangle().fill(studio.border).frame(height: 1)

            // Description + Data Structure Pill
            HStack(alignment: .center, spacing: 8) {
                if let desc = step?.description {
                    Text(desc)
                        .font(.system(size: 11.5))
                        .foregroundStyle(studio.textSecondary)
                        .lineLimit(2)
                }
                Spacer(minLength: 4)
                if let ds = step?.dataStructureView, !ds.items.isEmpty {
                    Text("\(ds.name): [\(ds.items.prefix(6).joined(separator: ", "))]")
                        .font(CPHFont.mono(10.5, weight: .semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(studio.isLight ? studio.accentSoftBg : studio.bgElevated, in: RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(studio.isLight ? studio.accentSoftBorder : studio.border, lineWidth: 1))
                        .foregroundStyle(studio.isLight ? studio.accent : studio.accentSoftText)
                        .lineLimit(1)
                }
            }

            // Progress Slider
            Slider(
                value: Binding(
                    get: { Double(store.currentStepIndex) },
                    set: {
                        store.stopPlayback()
                        store.currentStepIndex = Int($0.rounded())
                    }
                ),
                in: 0...Double(max(1, store.algorithmSteps.count - 1)),
                step: 1
            )
            .tint(studio.accent)

            // Centered Playback Controls: Reset | Prev | Play/Pause | Next
            HStack(spacing: 14) {
                Spacer()

                Button {
                    store.stopPlayback()
                    store.currentStepIndex = 0
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 34, height: 34)
                        .foregroundStyle(studio.textMuted)
                }
                .buttonStyle(.plain)
                .help("Reset to Step 1")

                Button {
                    store.stopPlayback()
                    store.currentStepIndex = max(0, store.currentStepIndex - 1)
                } label: {
                    Image(systemName: "backward.end.fill")
                        .font(.system(size: 15))
                        .frame(width: 34, height: 34)
                        .foregroundStyle(store.currentStepIndex > 0 ? studio.textPrimary : studio.textDisabled)
                }
                .buttonStyle(.plain)
                .disabled(store.currentStepIndex == 0)

                Button {
                    store.togglePlayback()
                } label: {
                    Image(systemName: store.isPlayingAlgorithm ? "pause.fill" : "play.fill")
                        .font(.system(size: 16, weight: .bold))
                        .frame(width: 40, height: 40)
                        .background(
                            studio.isLight ? studio.accentSoftBg : studio.accent,
                            in: RoundedRectangle(cornerRadius: 11)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 11)
                                .stroke(studio.isLight ? studio.accent : Color.clear, lineWidth: 1)
                        )
                        .foregroundStyle(studio.isLight ? studio.accent : studio.accentInk)
                }
                .buttonStyle(.plain)
                .help(store.isPlayingAlgorithm ? "Pause" : "Play")

                Button {
                    store.stopPlayback()
                    store.currentStepIndex = min(store.algorithmSteps.count - 1, store.currentStepIndex + 1)
                } label: {
                    Image(systemName: "forward.end.fill")
                        .font(.system(size: 15))
                        .frame(width: 34, height: 34)
                        .foregroundStyle(store.currentStepIndex < store.algorithmSteps.count - 1 ? studio.textPrimary : studio.textDisabled)
                }
                .buttonStyle(.plain)
                .disabled(store.currentStepIndex >= store.algorithmSteps.count - 1)

                Spacer()
            }
        }
        .padding(14)
        .background(studio.bgSurface.opacity(0.96), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(studio.border, lineWidth: 1))
        .shadow(color: .black.opacity(studio.isLight ? 0.12 : 0.5), radius: 18, y: 8)
    }

    // MARK: - 6. Full-Parity Dockable Node Tracer (Matching PropertiesInspector.tsx — Right & Resizable Bottom)

    private func weightTypeLabel(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }
        if Int(t) != nil { return "INT" }
        if Double(t) != nil { return "FLOAT" }
        let lower = t.lowercased()
        if lower == "true" || lower == "false" { return "BOOL" }
        if t.count == 1 || (t.count == 3 && ((t.hasPrefix("'") && t.hasSuffix("'")) || (t.hasPrefix("\"") && t.hasSuffix("\"")))) {
            return "CHAR"
        }
        return "STRING"
    }

    private func nodeTracerPanel(isBottom: Bool, maxBottomHeight: CGFloat = 460) -> some View {
        let selNodes = store.selectedNodeIDs
        let selEdges = store.allSelectedEdgeIDs
        let isMultiMode = (selNodes.count + selEdges.count) > 1
        let singleNode: GraphNode? = (!isMultiMode && selNodes.count == 1)
            ? store.currentTab.data.nodes.first(where: { $0.id == selNodes.first })
            : nil
        let singleEdge: GraphEdge? = (!isMultiMode && selEdges.count == 1)
            ? store.currentTab.data.edges.first(where: { $0.id == selEdges.first })
            : nil

        return VStack(spacing: 0) {
            // Draggable Bottom Dock Resize Handle
            if isBottom {
                ZStack {
                    Rectangle()
                        .fill(isBottomResizeHovered ? studio.accent.opacity(0.16) : studio.bgElevated.opacity(0.85))
                    Capsule()
                        .fill(isBottomResizeHovered ? studio.accent : studio.textMuted.opacity(0.45))
                        .frame(width: 44, height: 3.5)
                }
                .frame(height: 11)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                .onHover { hovering in
                    withAnimation(.easeOut(duration: 0.12)) { isBottomResizeHovered = hovering }
                    #if os(macOS)
                    if hovering {
                        NSCursor.resizeUpDown.push()
                    } else {
                        NSCursor.pop()
                    }
                    #endif
                }
                .gesture(
                    DragGesture(minimumDistance: 1, coordinateSpace: .named("graphEditorRoot"))
                        .onChanged { val in
                            if bottomDockDragStartHeight == nil {
                                bottomDockDragStartHeight = store.tracerBottomHeight
                                bottomDockDragStartY = val.startLocation.y
                            }
                            let startH = bottomDockDragStartHeight ?? store.tracerBottomHeight
                            let startY = bottomDockDragStartY ?? val.startLocation.y
                            let deltaY = val.location.y - startY
                            let proposed = startH - deltaY
                            store.tracerBottomHeight = max(56, min(maxBottomHeight, proposed))
                        }
                        .onEnded { _ in
                            let finalH = store.tracerBottomHeight
                            bottomDockDragStartHeight = nil
                            bottomDockDragStartY = nil
                            if finalH < 72 {
                                withAnimation(.snappy(duration: 0.18)) {
                                    store.isInspectorOpen = false
                                    store.tracerBottomHeight = 252
                                }
                            }
                        }
                )
                .help("Drag up or down to resize Tracer (drag all the way down to close)")
            }

            // Clean, Unclipped Tracer Header
            tracerHeaderBar(
                isBottom: isBottom,
                isMultiMode: isMultiMode,
                singleNode: singleNode,
                singleEdge: singleEdge,
                nodeCount: selNodes.count,
                edgeCount: selEdges.count
            )

            Rectangle().fill(studio.border).frame(height: 1)

            // Responsive Tray Body: Equal-Height Studio Columns on Bottom, Vertical Stack on Side
            GeometryReader { trayGeo in
                ScrollView(.vertical) {
                    Group {
                        if isMultiMode {
                            batchTracerContent(isBottom: isBottom, availableWidth: trayGeo.size.width)
                        } else if let node = singleNode {
                            singleNodeTracerContent(node, isBottom: isBottom, availableWidth: trayGeo.size.width)
                        } else if let edge = singleEdge {
                            singleEdgeTracerContent(edge, isBottom: isBottom, availableWidth: trayGeo.size.width)
                        } else {
                            emptyTracerSummary(isBottom: isBottom, availableWidth: trayGeo.size.width)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }
            }
            .frame(minHeight: 0, maxHeight: .infinity)
        }
        .background(studio.bgSurface)
    }

    private func tracerHeaderBar(
        isBottom: Bool,
        isMultiMode: Bool,
        singleNode: GraphNode?,
        singleEdge: GraphEdge?,
        nodeCount: Int,
        edgeCount: Int
    ) -> some View {
        let batchSummary: String = {
            var parts: [String] = []
            if nodeCount > 0 { parts.append("\(nodeCount) \(nodeCount == 1 ? "Node" : "Nodes")") }
            if edgeCount > 0 { parts.append("\(edgeCount) \(edgeCount == 1 ? "Edge" : "Edges")") }
            return parts.joined(separator: ", ")
        }()

        let sideSrcLbl = singleEdge.flatMap { e in
            store.currentTab.data.nodes.first(where: { $0.id == e.source })?.label ?? e.source
        }
        let sideDstLbl = singleEdge.flatMap { e in
            store.currentTab.data.nodes.first(where: { $0.id == e.target })?.label ?? e.target
        }

        return HStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(studio.accent)
                    .frame(width: 22, height: 22)
                    .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(studio.accentSoftBorder, lineWidth: 0.75))

                if isMultiMode {
                    Text(isBottom ? "Batch Tracer • \(batchSummary)" : batchSummary)
                        .font(.system(size: 12, weight: .bold))
                        .minimumScaleFactor(0.82)
                        .lineLimit(1)
                } else if let n = singleNode {
                    Text(isBottom ? "Node Tracer • \(n.label)" : "Node \(n.label)")
                        .font(.system(size: 12, weight: .bold))
                        .minimumScaleFactor(0.82)
                        .lineLimit(1)
                    if isBottom {
                        Text(n.nodeType.rawValue.uppercased())
                            .font(CPHFont.mono(9, weight: .bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 4))
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(studio.accentSoftBorder, lineWidth: 0.75))
                            .foregroundStyle(studio.accentSoftText)
                            .fixedSize()
                    }
                } else if let e = singleEdge {
                    let s = sideSrcLbl ?? e.source
                    let d = sideDstLbl ?? e.target
                    Text(isBottom ? "Edge Tracer • \(s) \(e.directed ? "→" : "—") \(d)" : "Edge \(s) \(e.directed ? "→" : "—") \(d)")
                        .font(.system(size: 12, weight: .bold))
                        .minimumScaleFactor(0.82)
                        .lineLimit(1)
                } else {
                    Text(isBottom ? "Node Tracer" : "Tracer")
                        .font(.system(size: 12, weight: .bold))
                        .lineLimit(1)
                }
            }
            .layoutPriority(1)

            Spacer(minLength: 4)

            // Dock Position Segmented Pill
            HStack(spacing: 2) {
                Button {
                    withAnimation(.snappy(duration: 0.2)) { store.tracerPosition = .bottom }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "rectangle.bottomthird.inset.filled")
                            .font(.system(size: 10.5, weight: .semibold))
                        if isBottom {
                            Text("Bottom")
                                .font(.system(size: 10.5, weight: .semibold))
                                .lineLimit(1)
                        }
                    }
                    .fixedSize()
                    .padding(.horizontal, isBottom ? 8 : 6)
                    .frame(height: 22)
                    .background(RoundedRectangle(cornerRadius: 5).fill(isBottom ? studio.accent : Color.clear))
                    .foregroundStyle(isBottom ? studio.accentInk : studio.textMuted)
                }
                .buttonStyle(.plain)
                .help("Dock Tracer to Bottom")

                Button {
                    withAnimation(.snappy(duration: 0.2)) { store.tracerPosition = .right }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "rectangle.rightthird.inset.filled")
                            .font(.system(size: 10.5, weight: .semibold))
                        if !isBottom {
                            Text("Side")
                                .font(.system(size: 10.5, weight: .semibold))
                                .lineLimit(1)
                        }
                    }
                    .fixedSize()
                    .padding(.horizontal, !isBottom ? 7 : 6)
                    .frame(height: 22)
                    .background(RoundedRectangle(cornerRadius: 5).fill(!isBottom ? studio.accent : Color.clear))
                    .foregroundStyle(!isBottom ? studio.accentInk : studio.textMuted)
                }
                .buttonStyle(.plain)
                .help("Dock Tracer to Right Side")
            }
            .fixedSize()
            .padding(2)
            .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 0.85))

            Button {
                isTracerSetupPresented.toggle()
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(isTracerSetupPresented ? studio.accent : studio.textMuted)
                    .frame(width: 22, height: 22)
                    .background(isTracerSetupPresented ? studio.accentSoftBg : Color.clear, in: RoundedRectangle(cornerRadius: 5))
            }
            .buttonStyle(.plain)
            .help("Tracer Position Preferences")
            .popover(isPresented: $isTracerSetupPresented) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("TRACER SETUP")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(studio.textSecondary)
                        Spacer()
                        Button { isTracerSetupPresented = false } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(studio.textMuted)
                        }
                        .buttonStyle(.plain)
                    }
                    Divider()
                    Text("Default Dock Position:")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(studio.textMuted)
                    HStack(spacing: 6) {
                        Button {
                            withAnimation(.snappy(duration: 0.2)) { store.tracerPosition = .bottom }
                            isTracerSetupPresented = false
                        } label: {
                            Label("Bottom", systemImage: "rectangle.bottomthird.inset.filled")
                                .font(.system(size: 11, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 7).fill(isBottom ? studio.accentSoftBg : studio.bgElevated))
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(isBottom ? studio.accent : studio.border, lineWidth: 1))
                                .foregroundStyle(isBottom ? studio.accent : studio.textSecondary)
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.snappy(duration: 0.2)) { store.tracerPosition = .right }
                            isTracerSetupPresented = false
                        } label: {
                            Label("Right Side", systemImage: "rectangle.rightthird.inset.filled")
                                .font(.system(size: 11, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 7).fill(!isBottom ? studio.accentSoftBg : studio.bgElevated))
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(!isBottom ? studio.accent : studio.border, lineWidth: 1))
                                .foregroundStyle(!isBottom ? studio.accent : studio.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                    Toggle("Auto-open Tracer on node/edge click", isOn: $autoOpenTracerOnSelect)
                        .font(.system(size: 11))
                        .tint(studio.accent)
                }
                .padding(12)
                .frame(width: 248)
                .background(studio.bgSurface)
            }

            Button {
                withAnimation(.snappy(duration: 0.2)) { store.isInspectorOpen = false }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(studio.textMuted)
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
            .help("Close Tracer (Esc)")
        }
        .padding(.horizontal, 12)
        .frame(height: 38)
        .background(studio.bgMain)
    }

    // MARK: - Unified Studio Tracer Cards & Grid Helpers

    private func tracerCardHeader(_ title: String, icon: String, badge: String? = nil) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(studio.accent)
                .frame(width: 20, height: 20)
                .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            Text(title)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(studio.textPrimary)
                .lineLimit(1)
            Spacer(minLength: 4)
            if let badge {
                Text(verbatim: badge)
                    .font(CPHFont.mono(9, weight: .bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2.5)
                    .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 4))
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(studio.accentSoftBorder, lineWidth: 0.7))
                    .foregroundStyle(studio.accentSoftText)
                    .fixedSize()
            }
        }
    }

    private func tracerColorSwatchButton(hex: String, isActive: Bool, action: @escaping () -> Void) -> some View {
        let isLightSwatch = hex.uppercased() == "#F8FAFC" || hex.uppercased() == "#F59E0B"
        return Button(action: action) {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(Color(hex: hex))
                .frame(height: 24)
                .overlay {
                    if isActive {
                        Image(systemName: "checkmark")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(isLightSwatch ? Color.black.opacity(0.8) : Color.white)
                    }
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(isActive ? Color.white : studio.border.opacity(0.65), lineWidth: isActive ? 2 : 0.8)
                )
        }
        .buttonStyle(.plain)
    }

    private func tracerStyledCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            content()
        }
        .padding(12)
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(studio.bgCard, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(studio.border, lineWidth: 1))
    }

    private func singleNodeTracerContent(_ node: GraphNode, isBottom: Bool, availableWidth: CGFloat) -> some View {
        let useRow = isBottom && availableWidth >= 820
        let useTwoCol = isBottom && !useRow && availableWidth >= 500
        return Group {
            if useRow {
                HStack(alignment: .top, spacing: 10) {
                    nodeIdentifierCard(node)
                    nodeWeightAndRootCard(node)
                    nodeConnectionsAndTraceCard(node)
                    nodeColorAndDeleteCard(node)
                }
                .fixedSize(horizontal: false, vertical: true)
            } else if useTwoCol {
                VStack(spacing: 10) {
                    HStack(alignment: .top, spacing: 10) {
                        nodeIdentifierCard(node)
                        nodeWeightAndRootCard(node)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    HStack(alignment: .top, spacing: 10) {
                        nodeConnectionsAndTraceCard(node)
                        nodeColorAndDeleteCard(node)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    nodeIdentifierCard(node)
                    nodeWeightAndRootCard(node)
                    nodeConnectionsAndTraceCard(node)
                    nodeColorAndDeleteCard(node)
                }
            }
        }
    }

    private func nodeIdentifierCard(_ node: GraphNode) -> some View {
        let labelBinding = Binding<String>(
            get: { node.label },
            set: { newVal in
                store.updateNode(id: node.id, label: newVal, recordUndo: false)
            }
        )

        return tracerStyledCard {
            tracerCardHeader("Node Identifier", icon: "tag", badge: node.nodeType.rawValue.uppercased())

            TextField("e.g. 1, A, true, Root", text: labelBinding)
                .textFieldStyle(.plain)
                .font(CPHFont.mono(12, weight: .bold))
                .padding(.horizontal, 9)
                .padding(.vertical, 7)
                .background(studio.bgMain, in: RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 1))

            HStack(spacing: 5) {
                Text("Presets")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(studio.textMuted)
                Spacer(minLength: 2)
                tracerPresetChip("1") { store.updateNode(id: node.id, label: "1") }
                tracerPresetChip("'A'") { store.updateNode(id: node.id, label: "A") }
                tracerPresetChip("Bool") {
                    store.updateNode(id: node.id, label: node.label.lowercased() == "true" ? "false" : "true")
                }
                tracerPresetChip("Str") { store.updateNode(id: node.id, label: "Node") }
            }

            Spacer(minLength: 4)

            HStack(spacing: 6) {
                Text(verbatim: "Pos (\(Int(node.x)), \(Int(node.y)))")
                    .font(CPHFont.mono(9.5))
                    .foregroundStyle(studio.textMuted)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                        viewportTransform.pan = CGSize(
                            width: stageSize.width * 0.5 - CGFloat(node.x) * viewportTransform.zoom,
                            height: stageSize.height * 0.5 - CGFloat(node.y) * viewportTransform.zoom
                        )
                    }
                } label: {
                    Label("Focus", systemImage: "scope")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(studio.border, lineWidth: 0.9))
                        .foregroundStyle(studio.textPrimary)
                }
                .buttonStyle(.plain)
                .help("Center viewport on Node \(node.label)")
            }
        }
    }

    private func nodeWeightAndRootCard(_ node: GraphNode) -> some View {
        let weightBinding = Binding<String>(
            get: { node.weight ?? "" },
            set: { newVal in
                store.updateNode(id: node.id, weight: .some(newVal.isEmpty ? nil : newVal), recordUndo: false)
            }
        )
        let wType = weightTypeLabel(node.weight)

        return tracerStyledCard {
            tracerCardHeader("Weight / Value", icon: "scalemass", badge: wType)

            TextField("e.g. 12, 'A', score, true", text: weightBinding)
                .textFieldStyle(.plain)
                .font(CPHFont.mono(12))
                .padding(.horizontal, 9)
                .padding(.vertical, 7)
                .background(studio.bgMain, in: RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 1))

            HStack(spacing: 5) {
                Text("Quick")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(studio.textMuted)
                Spacer(minLength: 2)
                tracerPresetChip("10") { store.updateNode(id: node.id, weight: .some("10")) }
                tracerPresetChip("'A'") { store.updateNode(id: node.id, weight: .some("A")) }
                tracerPresetChip("val") { store.updateNode(id: node.id, weight: .some("val")) }
                if node.weight != nil {
                    tracerPresetChip("Clear", isDestructive: true) {
                        store.updateNode(id: node.id, weight: .some(nil))
                    }
                }
            }

            Spacer(minLength: 4)

            Button {
                store.setTreeRoot(nodeID: node.id)
                workspace.showToast("Set \(node.label) as tree root / start", kind: .success)
            } label: {
                Label("Set as Tree Root", systemImage: "arrow.triangle.branch")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 0.9))
                    .foregroundStyle(studio.textPrimary)
            }
            .buttonStyle(.plain)
        }
    }

    private struct TracerNeighborEntry: Identifiable {
        let id: String
        let targetNodeID: String
        let label: String
        let direction: String // "outgoing", "incoming", "undirected"
        let weight: String?
    }

    private func nodeConnectionsAndTraceCard(_ node: GraphNode) -> some View {
        let edges = store.currentTab.data.edges
        let directed = store.currentTab.settings.isDirected
        let labelByID = Dictionary(uniqueKeysWithValues: store.currentTab.data.nodes.map { ($0.id, $0.label) })

        var entries: [TracerNeighborEntry] = []
        var inDeg = 0
        var outDeg = 0
        for (i, e) in edges.enumerated() {
            if directed {
                if e.source == node.id {
                    outDeg += 1
                    entries.append(TracerNeighborEntry(
                        id: "\(e.id)-out-\(i)",
                        targetNodeID: e.target,
                        label: labelByID[e.target] ?? e.target,
                        direction: "outgoing",
                        weight: e.weight
                    ))
                }
                if e.target == node.id && e.source != node.id {
                    inDeg += 1
                    entries.append(TracerNeighborEntry(
                        id: "\(e.id)-in-\(i)",
                        targetNodeID: e.source,
                        label: labelByID[e.source] ?? e.source,
                        direction: "incoming",
                        weight: e.weight
                    ))
                } else if e.target == node.id && e.source == node.id {
                    inDeg += 1
                }
            } else {
                if e.source == node.id {
                    outDeg += 1
                    entries.append(TracerNeighborEntry(
                        id: "\(e.id)-u1-\(i)",
                        targetNodeID: e.target,
                        label: labelByID[e.target] ?? e.target,
                        direction: "undirected",
                        weight: e.weight
                    ))
                } else if e.target == node.id {
                    outDeg += 1
                    entries.append(TracerNeighborEntry(
                        id: "\(e.id)-u2-\(i)",
                        targetNodeID: e.source,
                        label: labelByID[e.source] ?? e.source,
                        direction: "undirected",
                        weight: e.weight
                    ))
                }
            }
        }
        let degreeBadge = directed ? "In:\(inDeg) Out:\(outDeg)" : "Deg: \(outDeg)"

        return tracerStyledCard {
            HStack(spacing: 6) {
                Image(systemName: "network")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(studio.accent)
                    .frame(width: 20, height: 20)
                    .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                Text("Connections")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(studio.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(verbatim: degreeBadge)
                    .font(CPHFont.mono(9.5, weight: .semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2.5)
                    .background(studio.bgMain, in: RoundedRectangle(cornerRadius: 4))
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(studio.border, lineWidth: 0.75))
                    .foregroundStyle(studio.textSecondary)
                    .fixedSize()
            }

            if entries.isEmpty {
                Text("Isolated vertex (0 edges)")
                    .font(CPHFont.mono(10.5))
                    .foregroundStyle(studio.textMuted)
                    .padding(.vertical, 3)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: 5)], spacing: 5) {
                    ForEach(entries) { nb in
                        Button {
                            store.selectedNodeIDs = [nb.targetNodeID]
                            store.selectedEdgeID = nil
                            store.selectedEdgeIDs.removeAll()
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: nb.direction == "outgoing" ? "arrow.right" : (nb.direction == "incoming" ? "arrow.left" : "circle.fill"))
                                    .font(.system(size: nb.direction == "undirected" ? 5 : 8.5, weight: .bold))
                                    .foregroundStyle(nb.direction == "incoming" ? studio.textMuted : studio.accent)
                                Text(verbatim: nb.label)
                                    .font(CPHFont.mono(10.5, weight: .semibold))
                                    .foregroundStyle(studio.textPrimary)
                                if let w = nb.weight, !w.isEmpty {
                                    Text(verbatim: "w:\(w)")
                                        .font(CPHFont.mono(9))
                                        .foregroundStyle(studio.textMuted)
                                }
                            }
                            .lineLimit(1)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 4)
                            .frame(maxWidth: .infinity)
                            .background(studio.bgMain, in: RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(studio.border, lineWidth: 0.85))
                        }
                        .buttonStyle(.plain)
                        .help("Click to trace Node \(nb.label)")
                    }
                }
            }

            Spacer(minLength: 4)

            VStack(spacing: 6) {
                Button {
                    connectSourceNodeID = node.id
                    workspace.showToast("Connecting from Node \(node.label)… Click target node")
                } label: {
                    Label("Connect Edge from \(node.label)", systemImage: "arrow.up.right")
                        .font(.system(size: 10.5, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5.5)
                        .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 0.85))
                        .foregroundStyle(studio.textPrimary)
                }
                .buttonStyle(.plain)

                HStack(spacing: 5) {
                    Button {
                        store.runQuickAlgorithm(.bfs, startNodeID: node.id)
                        workspace.showToast("Tracing BFS from \(node.label)")
                    } label: {
                        Label("BFS", systemImage: "play.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 7))
                            .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.accentSoftBorder, lineWidth: 0.9))
                            .foregroundStyle(studio.accentSoftText)
                    }
                    .buttonStyle(.plain)
                    .help("Run BFS starting from \(node.label)")

                    Button {
                        store.runQuickAlgorithm(.dfs, startNodeID: node.id)
                        workspace.showToast("Tracing DFS from \(node.label)")
                    } label: {
                        Label("DFS", systemImage: "play.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 7))
                            .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.accentSoftBorder, lineWidth: 0.9))
                            .foregroundStyle(studio.accentSoftText)
                    }
                    .buttonStyle(.plain)
                    .help("Run DFS starting from \(node.label)")

                    if store.currentTab.settings.isWeighted {
                        Button {
                            store.runQuickAlgorithm(.dijkstra, startNodeID: node.id)
                            workspace.showToast("Tracing Dijkstra from \(node.label)")
                        } label: {
                            Label("Dijk", systemImage: "play.fill")
                                .font(.system(size: 10.5, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 7))
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.accentSoftBorder, lineWidth: 0.9))
                                .foregroundStyle(studio.accentSoftText)
                        }
                        .buttonStyle(.plain)
                        .help("Run Dijkstra starting from \(node.label)")
                    }
                }
            }
        }
    }

    private func nodeColorAndDeleteCard(_ node: GraphNode) -> some View {
        let customColorBinding = Binding<Color>(
            get: { Color(hex: node.colorHex) },
            set: { newColor in
                store.updateNode(id: node.id, colorHex: newColor.hexString, recordUndo: false)
            }
        )

        return tracerStyledCard {
            HStack(spacing: 6) {
                Image(systemName: "paintpalette")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(studio.accent)
                    .frame(width: 20, height: 20)
                    .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                Text("Node Color")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(studio.textPrimary)
                Spacer(minLength: 4)
                if node.colorHex.uppercased() != "#3B82F6" {
                    tracerPresetChip("Reset") {
                        store.updateNode(id: node.id, colorHex: "#3B82F6")
                    }
                }
                CPHCompactColorPicker(selection: customColorBinding, helpText: "Pick custom live color")
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
                ForEach(swatchColors, id: \.self) { hex in
                    tracerColorSwatchButton(hex: hex, isActive: node.colorHex.uppercased() == hex.uppercased()) {
                        store.recolorSelectedNodes(hex)
                    }
                }
            }

            Spacer(minLength: 4)

            Button(role: .destructive) {
                store.deleteSelection()
            } label: {
                Label("Delete Vertex (Del)", systemImage: "trash")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(Color.red.opacity(0.14), in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.red.opacity(0.4), lineWidth: 0.9))
                    .foregroundStyle(Color.red.opacity(0.92))
            }
            .buttonStyle(.plain)
        }
    }

    private func singleEdgeTracerContent(_ edge: GraphEdge, isBottom: Bool, availableWidth: CGFloat) -> some View {
        let useRow = isBottom && availableWidth >= 700
        return Group {
            if useRow {
                HStack(alignment: .top, spacing: 10) {
                    edgeConnectionCard(edge)
                    edgeWeightCard(edge)
                    edgeColorAndDeleteCard(edge)
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    edgeConnectionCard(edge)
                    edgeWeightCard(edge)
                    edgeColorAndDeleteCard(edge)
                }
            }
        }
    }

    private func edgeConnectionCard(_ edge: GraphEdge) -> some View {
        let srcNode = store.currentTab.data.nodes.first(where: { $0.id == edge.source })
        let dstNode = store.currentTab.data.nodes.first(where: { $0.id == edge.target })
        let srcLbl = srcNode?.label ?? edge.source
        let dstLbl = dstNode?.label ?? edge.target

        return tracerStyledCard {
            tracerCardHeader("Edge Connection", icon: "arrow.left.arrow.right", badge: edge.directed ? "DIRECTED" : "UNDIRECTED")

            HStack {
                Button {
                    store.selectedNodeIDs = [edge.source]
                    store.selectedEdgeID = nil
                    store.selectedEdgeIDs.removeAll()
                } label: {
                    HStack(spacing: 5) {
                        Circle().fill(Color(hex: srcNode?.colorHex ?? "#3B82F6")).frame(width: 7, height: 7)
                        Text(verbatim: srcLbl)
                            .font(CPHFont.mono(12, weight: .bold))
                            .foregroundStyle(studio.textPrimary)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(studio.bgMain, in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(studio.border, lineWidth: 0.8))
                }
                .buttonStyle(.plain)
                .help("Trace Node \(srcLbl)")

                Spacer()
                Text(edge.directed ? "→" : "—")
                    .font(CPHFont.mono(14, weight: .bold))
                    .foregroundStyle(studio.accent)
                Spacer()

                Button {
                    store.selectedNodeIDs = [edge.target]
                    store.selectedEdgeID = nil
                    store.selectedEdgeIDs.removeAll()
                } label: {
                    HStack(spacing: 5) {
                        Circle().fill(Color(hex: dstNode?.colorHex ?? "#3B82F6")).frame(width: 7, height: 7)
                        Text(verbatim: dstLbl)
                            .font(CPHFont.mono(12, weight: .bold))
                            .foregroundStyle(studio.textPrimary)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(studio.bgMain, in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(studio.border, lineWidth: 0.8))
                }
                .buttonStyle(.plain)
                .help("Trace Node \(dstLbl)")
            }
            .padding(6)
            .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(studio.border, lineWidth: 0.85))

            HStack(spacing: 5) {
                ForEach(GraphEdgeStyle.allCases, id: \.self) { st in
                    let active = edge.style == st
                    Button {
                        store.updateEdge(id: edge.id, style: st)
                    } label: {
                        Text(st.rawValue.capitalized)
                            .font(.system(size: 10.5, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 6).fill(active ? studio.accent : studio.bgElevated))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(active ? studio.accent : studio.border, lineWidth: 0.8))
                            .foregroundStyle(active ? studio.accentInk : studio.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer(minLength: 4)

            if store.currentTab.settings.isDirected {
                Button {
                    store.updateEdge(id: edge.id, reverse: true)
                } label: {
                    Label("Reverse Direction", systemImage: "arrow.left.arrow.right")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 7))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.accentSoftBorder, lineWidth: 0.9))
                        .foregroundStyle(studio.accentSoftText)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func edgeWeightCard(_ edge: GraphEdge) -> some View {
        let weightBinding = Binding<String>(
            get: { edge.weight ?? "" },
            set: { newW in
                store.updateEdge(id: edge.id, weight: .some(newW.isEmpty ? nil : newW), recordUndo: false)
            }
        )

        return tracerStyledCard {
            tracerCardHeader("Edge Weight", icon: "scalemass", badge: weightTypeLabel(edge.weight))

            TextField("e.g. 5, cost, inf", text: weightBinding)
                .textFieldStyle(.plain)
                .font(CPHFont.mono(12))
                .padding(.horizontal, 9)
                .padding(.vertical, 7)
                .background(studio.bgMain, in: RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 1))

            HStack(spacing: 5) {
                Text("Quick")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(studio.textMuted)
                Spacer(minLength: 2)
                ForEach(["1", "5", "10"], id: \.self) { w in
                    tracerPresetChip(w) { store.updateEdge(id: edge.id, weight: .some(w)) }
                }
                if edge.weight != nil {
                    tracerPresetChip("Clear", isDestructive: true) {
                        store.updateEdge(id: edge.id, weight: .some(nil))
                    }
                }
            }

            Spacer(minLength: 4)
        }
    }

    private func edgeColorAndDeleteCard(_ edge: GraphEdge) -> some View {
        let customColorBinding = Binding<Color>(
            get: { Color(hex: edge.colorHex) },
            set: { newColor in
                store.updateEdge(id: edge.id, colorHex: newColor.hexString, recordUndo: false)
            }
        )

        return tracerStyledCard {
            HStack(spacing: 6) {
                Image(systemName: "paintpalette")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(studio.accent)
                    .frame(width: 20, height: 20)
                    .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                Text("Edge Color")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(studio.textPrimary)
                Spacer(minLength: 4)
                if edge.colorHex.uppercased() != "#64748B" {
                    tracerPresetChip("Reset") {
                        store.updateEdge(id: edge.id, colorHex: "#64748B")
                    }
                }
                CPHCompactColorPicker(selection: customColorBinding, helpText: "Pick custom edge color")
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
                ForEach(swatchColors, id: \.self) { hex in
                    tracerColorSwatchButton(hex: hex, isActive: edge.colorHex.uppercased() == hex.uppercased()) {
                        store.updateEdge(id: edge.id, colorHex: hex)
                    }
                }
            }

            Spacer(minLength: 4)

            Button(role: .destructive) {
                store.deleteSelection()
            } label: {
                Label("Delete Edge (Del)", systemImage: "trash")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(Color.red.opacity(0.14), in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.red.opacity(0.4), lineWidth: 0.9))
                    .foregroundStyle(Color.red.opacity(0.92))
            }
            .buttonStyle(.plain)
        }
    }

    private func batchTracerContent(isBottom: Bool, availableWidth: CGFloat) -> some View {
        let nodeCount = store.selectedNodeIDs.count
        let edgeCount = store.allSelectedEdgeIDs.count
        let summaryParts: [String] = [
            nodeCount > 0 ? "\(nodeCount) \(nodeCount == 1 ? "Node" : "Nodes")" : nil,
            edgeCount > 0 ? "\(edgeCount) \(edgeCount == 1 ? "Edge" : "Edges")" : nil
        ].compactMap { $0 }
        let summaryText = summaryParts.joined(separator: ", ")
        let cardCount = (nodeCount > 0 ? 2 : 0) + (edgeCount > 0 ? 2 : 0) + 1
        let useSingleRow = isBottom && ((cardCount <= 3 && availableWidth >= 700) || (cardCount == 5 && availableWidth >= 1080))

        return Group {
            if useSingleRow {
                HStack(alignment: .top, spacing: 10) {
                    if nodeCount > 0 {
                        batchNodesWeightCard(nodeCount: nodeCount)
                        batchNodesColorCard(nodeCount: nodeCount)
                    }
                    if edgeCount > 0 {
                        batchEdgesWeightCard(edgeCount: edgeCount)
                        batchEdgesColorAndStyleCard(edgeCount: edgeCount)
                    }
                    batchSummaryCard(summaryText: summaryText)
                }
                .fixedSize(horizontal: false, vertical: true)
            } else if isBottom && availableWidth >= 560 {
                VStack(spacing: 10) {
                    if nodeCount > 0 {
                        HStack(alignment: .top, spacing: 10) {
                            batchNodesWeightCard(nodeCount: nodeCount)
                            batchNodesColorCard(nodeCount: nodeCount)
                            if edgeCount == 0 {
                                batchSummaryCard(summaryText: summaryText)
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    if edgeCount > 0 {
                        HStack(alignment: .top, spacing: 10) {
                            batchEdgesWeightCard(edgeCount: edgeCount)
                            batchEdgesColorAndStyleCard(edgeCount: edgeCount)
                            batchSummaryCard(summaryText: summaryText)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    if nodeCount > 0 {
                        batchNodesWeightCard(nodeCount: nodeCount)
                        batchNodesColorCard(nodeCount: nodeCount)
                    }
                    if edgeCount > 0 {
                        batchEdgesWeightCard(edgeCount: edgeCount)
                        batchEdgesColorAndStyleCard(edgeCount: edgeCount)
                    }
                    batchSummaryCard(summaryText: summaryText)
                }
            }
        }
    }

    private func batchSummaryCard(summaryText: String) -> some View {
        tracerStyledCard {
            tracerCardHeader("Selection Batch", icon: "checkmark.circle.badge.plus")

            Text(summaryText)
                .font(CPHFont.mono(12.5, weight: .bold))
                .foregroundStyle(studio.textPrimary)

            Text("Hold Ctrl, ⌘, or Shift + Click/Drag, or use topbar Lasso.")
                .font(.system(size: 10.5))
                .foregroundStyle(studio.textMuted)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 4)

            HStack(spacing: 6) {
                Button {
                    store.clearSelection()
                } label: {
                    Label("Clear", systemImage: "xmark.circle")
                        .font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 0.9))
                        .foregroundStyle(studio.textSecondary)
                }
                .buttonStyle(.plain)

                Button(role: .destructive) {
                    store.deleteSelection()
                } label: {
                    Label("Delete (Del)", systemImage: "trash")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Color.red.opacity(0.14), in: RoundedRectangle(cornerRadius: 7))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.red.opacity(0.4), lineWidth: 0.9))
                        .foregroundStyle(Color.red.opacity(0.92))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func batchNodesWeightCard(nodeCount: Int) -> some View {
        let liveNodeWeightBinding = Binding<String>(
            get: { batchWeightDraft },
            set: { newValue in
                batchWeightDraft = newValue
                store.batchUpdateSelectedNodesWeight(newValue, coalesced: true)
            }
        )

        return tracerStyledCard {
            tracerCardHeader("Nodes Value / Weight", icon: "scalemass", badge: "\(nodeCount)")

            HStack(spacing: 5) {
                TextField("Type to update all…", text: liveNodeWeightBinding)
                    .textFieldStyle(.plain)
                    .font(CPHFont.mono(11.5))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(studio.bgMain, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 1))
                    .onSubmit { store.batchUpdateSelectedNodesWeight(batchWeightDraft) }

                Button("Set") { store.batchUpdateSelectedNodesWeight(batchWeightDraft) }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(studio.accent, in: RoundedRectangle(cornerRadius: 7))
                    .foregroundStyle(studio.accentInk)
            }

            HStack(spacing: 5) {
                Text("Quick")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(studio.textMuted)
                Spacer(minLength: 2)
                tracerPresetChip("10") { batchWeightDraft = "10"; store.batchUpdateSelectedNodesWeight("10") }
                tracerPresetChip("'A'") { batchWeightDraft = "A"; store.batchUpdateSelectedNodesWeight("A") }
                tracerPresetChip("val") { batchWeightDraft = "val"; store.batchUpdateSelectedNodesWeight("val") }
                tracerPresetChip("Clear", isDestructive: true) { batchWeightDraft = ""; store.batchUpdateSelectedNodesWeight(nil) }
            }

            Spacer(minLength: 4)
        }
    }

    private func batchNodesColorCard(nodeCount: Int) -> some View {
        let selectedNodes = store.currentTab.data.nodes.filter { store.selectedNodeIDs.contains($0.id) }
        let uniqueNodeColors = Set(selectedNodes.map { $0.colorHex.uppercased() })
        let activeNodeHex: String? = uniqueNodeColors.count == 1 ? uniqueNodeColors.first : nil

        let batchNodeColorBinding = Binding<Color>(
            get: {
                let hex = selectedNodes.first?.colorHex ?? "#3B82F6"
                return Color(hex: hex)
            },
            set: { store.recolorSelectedNodes($0.hexString, coalesced: true) }
        )

        return tracerStyledCard {
            HStack(spacing: 6) {
                Image(systemName: "paintpalette")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(studio.accent)
                    .frame(width: 20, height: 20)
                    .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                Text("Nodes Color (\(nodeCount))")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(studio.textPrimary)
                Spacer(minLength: 4)
                tracerPresetChip("Reset") { store.recolorSelectedNodes("#3B82F6") }
                CPHCompactColorPicker(selection: batchNodeColorBinding, helpText: "Pick custom color for selected nodes")
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
                ForEach(swatchColors, id: \.self) { hex in
                    tracerColorSwatchButton(hex: hex, isActive: activeNodeHex == hex.uppercased()) {
                        store.recolorSelectedNodes(hex)
                    }
                }
            }

            Spacer(minLength: 4)
        }
    }

    private func batchEdgesWeightCard(edgeCount: Int) -> some View {
        let liveEdgeWeightBinding = Binding<String>(
            get: { batchEdgeWeightDraft },
            set: { newValue in
                batchEdgeWeightDraft = newValue
                store.batchUpdateSelectedEdgesWeight(newValue, coalesced: true)
            }
        )

        return tracerStyledCard {
            tracerCardHeader("Edges Weight", icon: "scalemass", badge: "\(edgeCount)")

            HStack(spacing: 5) {
                TextField("Type to update all…", text: liveEdgeWeightBinding)
                    .textFieldStyle(.plain)
                    .font(CPHFont.mono(11.5))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(studio.bgMain, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 1))
                    .onSubmit { store.batchUpdateSelectedEdgesWeight(batchEdgeWeightDraft) }

                Button("Set") { store.batchUpdateSelectedEdgesWeight(batchEdgeWeightDraft) }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5, weight: .semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(studio.accent, in: RoundedRectangle(cornerRadius: 7))
                    .foregroundStyle(studio.accentInk)
            }

            HStack(spacing: 5) {
                Text("Quick")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(studio.textMuted)
                Spacer(minLength: 2)
                ForEach(["1", "5", "10"], id: \.self) { w in
                    tracerPresetChip(w) { batchEdgeWeightDraft = w; store.batchUpdateSelectedEdgesWeight(w) }
                }
                tracerPresetChip("Clear", isDestructive: true) { batchEdgeWeightDraft = ""; store.batchUpdateSelectedEdgesWeight(nil) }
            }

            Spacer(minLength: 4)
        }
    }

    private func batchEdgesColorAndStyleCard(edgeCount: Int) -> some View {
        let selectedEdges = store.currentTab.data.edges.filter { store.allSelectedEdgeIDs.contains($0.id) }
        let uniqueEdgeColors = Set(selectedEdges.map { $0.colorHex.uppercased() })
        let activeEdgeHex: String? = uniqueEdgeColors.count == 1 ? uniqueEdgeColors.first : nil
        let uniqueStyles = Set(selectedEdges.map(\.style))
        let activeStyle: GraphEdgeStyle? = uniqueStyles.count == 1 ? uniqueStyles.first : nil

        let batchEdgeColorBinding = Binding<Color>(
            get: {
                let hex = selectedEdges.first?.colorHex ?? "#64748B"
                return Color(hex: hex)
            },
            set: { store.batchRecolorSelectedEdges($0.hexString, coalesced: true) }
        )

        return tracerStyledCard {
            HStack(spacing: 6) {
                Image(systemName: "paintpalette")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(studio.accent)
                    .frame(width: 20, height: 20)
                    .background(studio.accentSoftBg, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                Text("Edges Color & Style (\(edgeCount))")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(studio.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                tracerPresetChip("Reset") { store.batchRecolorSelectedEdges("#64748B") }
                CPHCompactColorPicker(selection: batchEdgeColorBinding, helpText: "Pick custom color for selected edges")
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
                ForEach(swatchColors, id: \.self) { hex in
                    tracerColorSwatchButton(hex: hex, isActive: activeEdgeHex == hex.uppercased()) {
                        store.batchRecolorSelectedEdges(hex)
                    }
                }
            }

            Spacer(minLength: 4)

            HStack(spacing: 5) {
                ForEach(GraphEdgeStyle.allCases, id: \.self) { st in
                    let isActive = activeStyle == st
                    Button {
                        store.batchUpdateSelectedEdgesStyle(st)
                    } label: {
                        Text(st.rawValue.capitalized)
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 5)
                            .frame(maxWidth: .infinity)
                            .background(isActive ? studio.accent : studio.bgElevated, in: RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(isActive ? studio.accent : studio.border, lineWidth: 0.8))
                            .foregroundStyle(isActive ? studio.accentInk : studio.textSecondary)
                    }
                    .buttonStyle(.plain)
                }

                if selectedEdges.contains(where: \.directed) {
                    Button {
                        store.batchReverseSelectedEdges()
                    } label: {
                        Label("Flip", systemImage: "arrow.left.arrow.right")
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(studio.border, lineWidth: 0.8))
                            .foregroundStyle(studio.textPrimary)
                    }
                    .buttonStyle(.plain)
                    .help("Reverse direction of selected directed edges")
                }
            }
        }
    }

    private func tracerPresetChip(_ title: String, isDestructive: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(CPHFont.mono(9.5, weight: .semibold))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 6.5)
                .padding(.vertical, 3.5)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(isDestructive ? Color.red.opacity(0.12) : studio.bgElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(isDestructive ? Color.red.opacity(0.4) : studio.border, lineWidth: 0.75)
                )
                .foregroundStyle(isDestructive ? Color.red.opacity(0.9) : studio.textSecondary)
        }
        .buttonStyle(.plain)
    }

    private func emptyTracerSummary(isBottom: Bool, availableWidth: CGFloat) -> some View {
        let st = store.currentStats
        let metricsCard = tracerStyledCard {
            tracerCardHeader("Graph Metrics", icon: "chart.bar.xaxis", badge: store.currentTab.settings.isDirected ? "DIRECTED" : "UNDIRECTED")

            HStack(spacing: 6) {
                degreePill("V", value: "\(st.nodeCount)")
                degreePill("E", value: "\(st.edgeCount)")
                degreePill("Max°", value: "\(st.maxDegree)")
                degreePill("Avg°", value: String(format: "%.1f", st.avgDegree))
            }

            Spacer(minLength: 4)

            Button {
                store.reverseAllEdges()
                workspace.showToast("Reversed all edges (Gᵀ)")
            } label: {
                Label("Transpose Graph (Gᵀ)", systemImage: "arrow.left.arrow.right")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(studio.border, lineWidth: 0.9))
                    .foregroundStyle(studio.accentStrong)
            }
            .buttonStyle(.plain)
        }

        let tipsCard = tracerStyledCard {
            tracerCardHeader("Quick Interactions", icon: "hand.tap")

            VStack(alignment: .leading, spacing: 5) {
                Text("• Double-click empty canvas → Add new node")
                Text("• Double-click node → Connect edge to target")
                Text("• Click node/edge → Edit label, weight, color & trace")
                Text("• Ctrl/⌘/Shift + Click or Drag → Multi-select batch")
            }
            .font(.system(size: 10.5))
            .foregroundStyle(studio.textSecondary)

            Spacer(minLength: 4)
        }

        return Group {
            if isBottom && availableWidth >= 560 {
                HStack(alignment: .top, spacing: 10) {
                    metricsCard
                    tipsCard
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    metricsCard
                    tipsCard
                }
            }
        }
    }

    private func degreePill(_ title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.system(size: 9.5))
                .foregroundStyle(studio.textMuted)
            Text(value)
                .font(CPHFont.mono(13, weight: .bold))
                .foregroundStyle(studio.textPrimary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(studio.border, lineWidth: 1))
    }

    // MARK: - 7. Official BottomStatusBar (Matching BottomStatusBar.tsx)

    private func officialBottomStatusBar(isCompact: Bool) -> some View {
        let st = store.currentStats
        return HStack(spacing: 10) {
            // Left: Live Graph Statistics + Characteristic Badges
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    HStack(spacing: 2) {
                        Text("V:")
                            .foregroundStyle(studio.textMuted)
                        Text("\(st.nodeCount)")
                            .fontWeight(.semibold)
                            .foregroundStyle(studio.isLight ? studio.textPrimary : Color(hex: "#60A5FA"))
                    }
                    Text("|").foregroundStyle(studio.border)
                    HStack(spacing: 2) {
                        Text("E:")
                            .foregroundStyle(studio.textMuted)
                        Text("\(st.edgeCount)")
                            .fontWeight(.semibold)
                            .foregroundStyle(studio.isLight ? studio.textPrimary : Color(hex: "#818CF8"))
                    }
                    Text("|").foregroundStyle(studio.border)
                    HStack(spacing: 2) {
                        Text("Comp:")
                            .foregroundStyle(studio.textMuted)
                        Text("\(st.componentCount)")
                            .fontWeight(.semibold)
                            .foregroundStyle(studio.isLight ? studio.textPrimary : Color(hex: "#34D399"))
                    }
                }
                .font(CPHFont.mono(11))

                if !isCompact {
                    HStack(spacing: 5) {
                        if st.isTree {
                            statusTag("Tree", bg: Color(hex: "#064E3B").opacity(0.55), border: Color(hex: "#10B981").opacity(0.4), fg: Color(hex: "#34D399"))
                        }
                        if st.isDAG && !st.isTree {
                            statusTag("DAG", bg: Color(hex: "#1E3A8A").opacity(0.45), border: Color(hex: "#3B82F6").opacity(0.4), fg: Color(hex: "#60A5FA"))
                        }
                        if st.isBipartite && !st.isTree {
                            statusTag("Bipartite", bg: Color(hex: "#4C1D95").opacity(0.45), border: Color(hex: "#A855F7").opacity(0.4), fg: Color(hex: "#C084FC"))
                        }
                        if st.hasSelfLoops {
                            statusTag("⚠ Self-Loop", bg: Color(hex: "#78350F").opacity(0.55), border: Color(hex: "#F59E0B").opacity(0.45), fg: Color(hex: "#FCD34D"))
                        }
                        if st.hasMultiEdges {
                            statusTag("⚠ Multi-Edge", bg: Color(hex: "#78350F").opacity(0.55), border: Color(hex: "#F59E0B").opacity(0.45), fg: Color(hex: "#FCD34D"))
                        }
                    }
                }
            }

            Spacer(minLength: 8)

            // Center: Active Tool Mode Hint
            if !isCompact {
                HStack(spacing: 5) {
                    Image(systemName: activeModeDescriptor.icon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(activeModeDescriptor.tint)
                    Text(activeModeDescriptor.title)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(studio.textPrimary)
                    Text("•")
                        .foregroundStyle(studio.textDisabled)
                    Text(activeModeDescriptor.hint)
                        .font(.system(size: 10.5))
                        .foregroundStyle(studio.textMuted)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            // Right: Auto-Save Badge + Zoom Controls + Zoom Lock + Fit + Physics
            HStack(spacing: 7) {
                // Saved / Saving pill
                HStack(spacing: 5) {
                    Circle()
                        .fill(store.saveStatus == .saved ? Color(hex: "#10B981") : studio.accentStrong)
                        .frame(width: 6, height: 6)
                    Text(store.saveStatus == .saved ? "Saved" : "Saving...")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(store.saveStatus == .saved ? (studio.isLight ? studio.textPrimary : Color(hex: "#34D399")) : studio.accentStrong)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 5))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(studio.border, lineWidth: 1))

                // Zoom Controls (- | 100% | + | Lock)
                HStack(spacing: 2) {
                    Button {
                        withAnimation(.snappy(duration: 0.16)) {
                            applyAnchoredZoom(delta: -0.18, anchor: CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5))
                        }
                    } label: {
                        Image(systemName: "minus.magnifyingglass")
                            .font(.system(size: 10.5))
                            .frame(width: 22, height: 20)
                    }
                    .buttonStyle(.plain)
                    .disabled(isZoomLocked)
                    .foregroundStyle(isZoomLocked ? studio.textDisabled : studio.textSecondary)

                    Button {
                        guard !isZoomLocked else { return }
                        withAnimation(.snappy(duration: 0.18)) {
                            applyAnchoredZoom(to: 1.0, anchor: CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5))
                        }
                    } label: {
                        Text("\(Int((viewportTransform.zoom * 100).rounded()))%")
                            .font(CPHFont.mono(10.5, weight: .semibold))
                            .foregroundStyle(isZoomLocked ? Color(hex: "#F59E0B") : studio.textPrimary)
                            .frame(width: 36)
                    }
                    .buttonStyle(.plain)
                    .help("Reset Zoom to 100%")

                    Button {
                        withAnimation(.snappy(duration: 0.16)) {
                            applyAnchoredZoom(delta: 0.18, anchor: CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5))
                        }
                    } label: {
                        Image(systemName: "plus.magnifyingglass")
                            .font(.system(size: 10.5))
                            .frame(width: 22, height: 20)
                    }
                    .buttonStyle(.plain)
                    .disabled(isZoomLocked)
                    .foregroundStyle(isZoomLocked ? studio.textDisabled : studio.textSecondary)

                    Rectangle().fill(studio.border).frame(width: 1, height: 12)

                    Button {
                        withAnimation(.snappy(duration: 0.16)) { isZoomLocked.toggle() }
                        let pct = Int((viewportTransform.zoom * 100).rounded())
                        workspace.showToast(isZoomLocked ? "Graph zoom locked at \(pct)%" : "Graph zoom unlocked")
                    } label: {
                        Image(systemName: isZoomLocked ? "lock.fill" : "lock.open")
                            .font(.system(size: 10, weight: .bold))
                            .frame(width: 22, height: 20)
                            .foregroundStyle(isZoomLocked ? Color(hex: "#F59E0B") : studio.textMuted)
                    }
                    .buttonStyle(.plain)
                    .help(isZoomLocked ? "Unlock Zoom" : "Lock Zoom")
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 6))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(isZoomLocked ? Color(hex: "#F59E0B").opacity(0.75) : studio.border, lineWidth: 1)
                )

                // Fit View Button
                Button {
                    fitGraphToStage(animated: true)
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 26, height: 24)
                        .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(studio.border, lineWidth: 1))
                        .foregroundStyle(studio.textSecondary)
                }
                .buttonStyle(.plain)
                .help("Fit Graph to View (without moving nodes)")

                Rectangle().fill(studio.border).frame(width: 1, height: 14)

                // Physics Simulation Toggle Pill
                Button {
                    store.setPhysicsActive(!store.isPhysicsActive)
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(store.isPhysicsActive ? studio.accent : studio.textDisabled)
                            .frame(width: 6, height: 6)
                        Text("Physics")
                            .font(.system(size: 11, weight: store.isPhysicsActive ? .semibold : .medium))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        store.isPhysicsActive ? studio.accentSoftBg : Color.clear,
                        in: RoundedRectangle(cornerRadius: 6)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(store.isPhysicsActive ? studio.accentSoftBorder : studio.border.opacity(0.6), lineWidth: 1)
                    )
                    .foregroundStyle(store.isPhysicsActive ? studio.accentSoftText : studio.textMuted)
                }
                .buttonStyle(.plain)
                .help("Toggle Organic Physics Simulation")
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 34)
        .background(studio.bgSurface)
    }

    private var activeModeDescriptor: (icon: String, title: String, hint: String, tint: Color) {
        if ink.activeTool == .laser {
            return ("laser.burst", "Laser Pointer", "Hold & point temporarily · Esc to exit", Color(hex: "#F43F5E"))
        } else if ink.activeTool == .eraser {
            return ("eraser", "Eraser Mode", "Drag across ink strokes to erase · Esc to exit", Color(hex: "#F43F5E"))
        } else if ink.activeTool != .none {
            return ("pencil.tip", "Pen Mode", "Draw freehand ink on graph · Esc to exit", studio.accent)
        }
        switch store.activeCanvasTool {
        case .select:
            return ("cursorarrow", "Move Mode", "Drag nodes freely · click to inspect", studio.accent)
        case .lasso:
            return ("lasso", "Lasso Mode", "Draw freehand loop to multi-select", studio.accent)
        case .addNode:
            return ("plus.circle", "Add Node Mode", "Click canvas to drop node · Esc to cancel", studio.accent)
        case .addEdge:
            return ("arrow.up.right", "Connect Mode", "Drag from source node to target", studio.accent)
        }
    }

    private func statusTag(_ text: String, bg: Color, border: Color, fg: Color) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(studio.isLight ? studio.accentSoftBg : bg, in: RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(studio.isLight ? studio.accentSoftBorder : border, lineWidth: 1))
            .foregroundStyle(studio.isLight ? studio.accent : fg)
    }

    // MARK: - Viewport & Zoom Helpers

    private func applyAnchoredZoom(delta: CGFloat, anchor: CGPoint) {
        guard !isZoomLocked else { return }
        let target = min(3.5, max(0.3, viewportTransform.zoom * (1.0 + delta)))
        applyAnchoredZoom(to: target, anchor: anchor)
    }

    private func applyAnchoredZoom(to targetZoom: CGFloat, anchor: CGPoint) {
        guard !isZoomLocked else { return }
        let clamped = min(3.5, max(0.3, targetZoom))
        let worldAtAnchor = viewportTransform.screenToWorld(anchor)
        viewportTransform.zoom = clamped
        viewportTransform.pan = CGSize(
            width: anchor.x - worldAtAnchor.x * clamped,
            height: anchor.y - worldAtAnchor.y * clamped
        )
    }

    private func fitGraphToStage(animated: Bool) {
        let nodes = store.currentTab.data.nodes
        let apply = {
            guard !nodes.isEmpty, stageSize.width > 80, stageSize.height > 80 else {
                viewportTransform.pan = CGSize(width: stageSize.width * 0.5, height: stageSize.height * 0.5)
                if !isZoomLocked { viewportTransform.zoom = 1.0 }
                return
            }
            let minX = nodes.map(\.x).min() ?? 0
            let maxX = nodes.map(\.x).max() ?? 0
            let minY = nodes.map(\.y).min() ?? 0
            let maxY = nodes.map(\.y).max() ?? 0
            let spanW = max(120.0, maxX - minX + 120.0)
            let spanH = max(120.0, maxY - minY + 140.0)
            let padW = max(120.0, Double(stageSize.width) - 120.0)
            let padH = max(120.0, Double(stageSize.height) - 180.0)
            let targetZoom: CGFloat = isZoomLocked
                ? viewportTransform.zoom
                : min(1.45, max(0.35, CGFloat(min(padW / spanW, padH / spanH))))
            let midX = (minX + maxX) * 0.5
            let midY = (minY + maxY) * 0.5
            viewportTransform.zoom = targetZoom
            viewportTransform.pan = CGSize(
                width: stageSize.width * 0.5 - CGFloat(midX) * targetZoom,
                height: stageSize.height * 0.5 - CGFloat(midY) * targetZoom
            )
        }
        if animated {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) { apply() }
        } else {
            apply()
        }
    }

    // MARK: - Canvas Rendering (Official Studio Aesthetics)

    private func drawStudioDotGrid(context: inout GraphicsContext, size: CGSize) {
        let spacing = max(16.0, 26.0 * viewportTransform.zoom)
        var startX = viewportTransform.pan.width.truncatingRemainder(dividingBy: spacing)
        var startY = viewportTransform.pan.height.truncatingRemainder(dividingBy: spacing)
        if startX < 0 { startX += spacing }
        if startY < 0 { startY += spacing }
        let dotColor = studio.gridDot.opacity(studio.gridOpacity)
        let dotR: CGFloat = max(0.9, min(1.5, viewportTransform.zoom))
        let dotD = dotR * 2

        // Batch ALL grid dots into ONE single GPU Path draw call (100x faster than filling per dot!)
        var gridPath = Path()
        var x = startX
        while x < size.width {
            var y = startY
            while y < size.height {
                gridPath.addRect(CGRect(x: x - dotR, y: y - dotR, width: dotD, height: dotD))
                y += spacing
            }
            x += spacing
        }
        context.fill(gridPath, with: .color(dotColor))
    }

    private struct NodeVisualMetrics {
        let lines: [String]
        let fontSize: CGFloat
        let lineHeight: CGFloat
        let radius: CGFloat
    }

    private func wrapTextLines(_ raw: String, maxCharsPerLine: Int, maxLines: Int) -> [String] {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [""] }
        let words = trimmed.split(whereSeparator: \.isWhitespace).map(String.init)
        var lines: [String] = []
        var current = ""

        func flushCurrent() {
            if !current.isEmpty {
                lines.append(current)
                current = ""
            }
        }

        for word in words {
            if word.count > maxCharsPerLine {
                flushCurrent()
                var idx = word.startIndex
                while idx < word.endIndex {
                    let end = word.index(idx, offsetBy: maxCharsPerLine, limitedBy: word.endIndex) ?? word.endIndex
                    lines.append(String(word[idx..<end]))
                    idx = end
                }
            } else if current.isEmpty {
                current = word
            } else if current.count + 1 + word.count <= maxCharsPerLine {
                current += " " + word
            } else {
                flushCurrent()
                current = word
            }
        }
        flushCurrent()

        if lines.count > maxLines {
            var truncated = Array(lines.prefix(maxLines))
            let last = truncated[maxLines - 1]
            truncated[maxLines - 1] = String(last.prefix(max(1, maxCharsPerLine - 1))) + "…"
            return truncated
        }
        return lines.isEmpty ? [trimmed] : lines
    }

    private func nodeVisualMetrics(for node: GraphNode) -> NodeVisualMetrics {
        let zoom = viewportTransform.zoom
        let baseR = max(14.0, 20.0 * zoom)
        let label = node.label
        let maxChars = label.count <= 4 ? 4 : (label.count <= 14 ? 7 : 9)
        let lines = wrapTextLines(label, maxCharsPerLine: maxChars, maxLines: 4)
        let longestLine = lines.map(\.count).max() ?? 1

        let baseFont: CGFloat = lines.count == 1 && longestLine <= 3 ? 12.5 : (lines.count <= 2 && longestLine <= 6 ? 11.0 : 9.6)
        let fontSize = max(8.5, min(14.0, baseFont * zoom))
        let charW = fontSize * 0.62
        let lineH = fontSize * 1.24
        let textW = CGFloat(longestLine) * charW
        let textH = CGFloat(lines.count) * lineH
        // Circle circumscribing the wrapped text box with clean interior padding
        let neededR = hypot(textW * 0.5, textH * 0.5) + max(5.5, 6.5 * zoom)
        let radius = min(max(baseR, neededR), max(36.0, 56.0 * zoom))
        return NodeVisualMetrics(lines: lines, fontSize: fontSize, lineHeight: lineH, radius: radius)
    }

    private func drawEdges(context: inout GraphicsContext) {
        let tab = store.currentTab
        let nodeDict = Dictionary(uniqueKeysWithValues: tab.data.nodes.map { ($0.id, $0) })
        let step = store.currentAlgoStep

        for edge in tab.data.edges {
            guard let u = nodeDict[edge.source], let v = nodeDict[edge.target] else { continue }
            let p1 = viewportTransform.worldToScreen(CGPoint(x: u.x, y: u.y))
            let p2 = viewportTransform.worldToScreen(CGPoint(x: v.x, y: v.y))
            let uR = nodeVisualMetrics(for: u).radius
            let vR = nodeVisualMetrics(for: v).radius

            let isSelectedEdge = store.allSelectedEdgeIDs.contains(edge.id)
            let highlighted = step?.highlightedEdges.first(where: { $0.edgeId == edge.id })
            let stepColor = step?.edgeColors[edge.id] ?? highlighted?.colorHex
            let hasCustomEdgeColor = !edge.colorHex.isEmpty && edge.colorHex.uppercased() != "#64748B"

            let strokeColor: Color
            if let hex = stepColor {
                strokeColor = Color(hex: hex)
            } else if hasCustomEdgeColor {
                // Always display custom edge color live even while selected!
                strokeColor = Color(hex: edge.colorHex)
            } else if isSelectedEdge {
                strokeColor = studio.edgeSelect
            } else {
                strokeColor = studio.edgeDefault
            }

            let lineWidth: CGFloat = (highlighted != nil || isSelectedEdge) ? 3.2 : (hasCustomEdgeColor ? 2.4 : 1.9)
            let dash: [CGFloat]
            if highlighted?.isDashed == true || edge.style == .dashed {
                dash = [7, 5]
            } else if edge.style == .dotted {
                dash = [2.5, 4.5]
            } else {
                dash = []
            }

            var path = Path()
            let labelPoint: CGPoint
            let arrowTip: CGPoint
            let arrowAngle: CGFloat

            if u.id == v.id {
                let loopR = uR * 0.92
                let loopCenter = CGPoint(x: p1.x, y: p1.y - uR - loopR * 0.55)
                path.addEllipse(in: CGRect(x: loopCenter.x - loopR, y: loopCenter.y - loopR, width: loopR * 2, height: loopR * 2))
                labelPoint = CGPoint(x: loopCenter.x, y: loopCenter.y - loopR - 12)
                arrowTip = CGPoint(x: p1.x + uR * 0.52, y: p1.y - uR * 0.85)
                arrowAngle = .pi * 0.65
            } else {
                let dx = p2.x - p1.x
                let dy = p2.y - p1.y
                let dist = max(1, hypot(dx, dy))
                let ux = dx / dist
                let uy = dy / dist
                let nx = -uy
                let ny = ux
                let curveOffset = parallelCurveOffset(for: edge) * viewportTransform.zoom

                let start = CGPoint(x: p1.x + ux * uR, y: p1.y + uy * uR)
                let end = CGPoint(x: p2.x - ux * vR, y: p2.y - uy * vR)

                if abs(curveOffset) < 0.5 {
                    path.move(to: start)
                    path.addLine(to: end)
                    labelPoint = CGPoint(x: (start.x + end.x) * 0.5, y: (start.y + end.y) * 0.5 - 12)
                    arrowTip = end
                    arrowAngle = atan2(end.y - start.y, end.x - start.x)
                } else {
                    let mid = CGPoint(x: (p1.x + p2.x) * 0.5 + nx * curveOffset, y: (p1.y + p2.y) * 0.5 + ny * curveOffset)
                    let sAng = atan2(mid.y - p1.y, mid.x - p1.x)
                    let eAng = atan2(p2.y - mid.y, p2.x - mid.x)
                    let cStart = CGPoint(x: p1.x + cos(sAng) * uR, y: p1.y + sin(sAng) * uR)
                    let cEnd = CGPoint(x: p2.x - cos(eAng) * vR, y: p2.y - sin(eAng) * vR)
                    path.move(to: cStart)
                    path.addQuadCurve(to: cEnd, control: mid)
                    labelPoint = CGPoint(
                        x: 0.25 * cStart.x + 0.5 * mid.x + 0.25 * cEnd.x,
                        y: 0.25 * cStart.y + 0.5 * mid.y + 0.25 * cEnd.y
                    )
                    arrowTip = cEnd
                    arrowAngle = eAng
                }
            }

            if isSelectedEdge {
                let haloCol = hasCustomEdgeColor ? strokeColor.opacity(0.32) : studio.edgeSelect.opacity(0.28)
                context.stroke(path, with: .color(haloCol), style: StrokeStyle(lineWidth: 9, lineCap: .round))
            }
            context.stroke(path, with: .color(strokeColor), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, dash: dash))

            if edge.directed || tab.settings.isDirected {
                let headLen: CGFloat = 10
                var head = Path()
                head.move(to: arrowTip)
                head.addLine(to: CGPoint(x: arrowTip.x - headLen * cos(arrowAngle - 0.42), y: arrowTip.y - headLen * sin(arrowAngle - 0.42)))
                head.addLine(to: CGPoint(x: arrowTip.x - headLen * cos(arrowAngle + 0.42), y: arrowTip.y - headLen * sin(arrowAngle + 0.42)))
                head.closeSubpath()
                context.fill(head, with: .color(strokeColor))
            }

            if let w = edge.weight, !w.isEmpty {
                let badgeW = max(24.0, CGFloat(w.count) * 7.2 + 12.0)
                let rect = CGRect(x: labelPoint.x - badgeW * 0.5, y: labelPoint.y - 9.5, width: badgeW, height: 19)
                let rounded = Path(roundedRect: rect, cornerRadius: 5)
                context.fill(rounded, with: .color(studio.badgeFill))
                context.stroke(rounded, with: .color(isSelectedEdge ? studio.badgeStrokeSelect : studio.badgeStrokeDefault), lineWidth: isSelectedEdge ? 1.5 : 1)
                context.draw(
                    Text(verbatim: w)
                        .font(CPHFont.mono(10.5, weight: .bold))
                        .foregroundStyle(isSelectedEdge ? studio.badgeTextSelect : studio.badgeTextDefault),
                    at: labelPoint
                )
            }
        }
    }

    private func parallelCurveOffset(for edge: GraphEdge) -> CGFloat {
        guard edge.parallelTotal > 1 else { return 0 }
        let centered = Double(edge.parallelIndex) - Double(edge.parallelTotal - 1) / 2.0
        return CGFloat(centered * 42.0)
    }

    private func isBrightHex(_ hex: String) -> Bool {
        let c = Color(hex: hex).cgColorValue
        let srgb = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        let conv = c.converted(to: srgb, intent: .defaultIntent, options: nil) ?? c
        let comps = conv.components ?? [0, 0, 0, 1]
        let r = comps.count > 0 ? comps[0] : 0
        let g = comps.count > 1 ? comps[1] : 0
        let b = comps.count > 2 ? comps[2] : 0
        return (0.299 * r + 0.587 * g + 0.114 * b) > 0.64
    }

    private func drawNodes(context: inout GraphicsContext) {
        let tab = store.currentTab
        let step = store.currentAlgoStep

        for node in tab.data.nodes {
            let metrics = nodeVisualMetrics(for: node)
            let r = metrics.radius
            let center = viewportTransform.worldToScreen(CGPoint(x: node.x, y: node.y))
            let isSelected = store.selectedNodeIDs.contains(node.id)
            let isActive = step?.activeNodes.contains(node.id) ?? false
            let isVisited = step?.visitedNodes.contains(node.id) ?? false
            let isFrontier = step?.frontierNodes.contains(node.id) ?? false
            let isCustomColor = !node.colorHex.isEmpty && node.colorHex.uppercased() != "#3B82F6"

            let fillColor: Color
            let textColor: Color
            let strokeColor: Color

            if let customHex = step?.nodeColors[node.id] {
                fillColor = Color(hex: customHex)
                textColor = isBrightHex(customHex) ? Color(hex: "#111318") : .white
                strokeColor = isSelected ? studio.nodeSelectStroke : studio.nodeColoredStroke
            } else if isActive {
                fillColor = Color(hex: "#F59E0B")
                textColor = Color(hex: "#1C1A16")
                strokeColor = Color(hex: "#FDE68A")
            } else if isVisited {
                fillColor = Color(hex: "#10B981")
                textColor = .white
                strokeColor = isSelected ? studio.nodeSelectStroke : Color(hex: "#065F46")
            } else if isFrontier {
                fillColor = Color(hex: "#3B82F6")
                textColor = .white
                strokeColor = isSelected ? studio.nodeSelectStroke : Color(hex: "#93C5FD")
            } else if isCustomColor {
                fillColor = Color(hex: node.colorHex)
                textColor = isBrightHex(node.colorHex) ? Color(hex: "#111318") : .white
                strokeColor = isSelected ? studio.nodeSelectStroke : studio.nodeColoredStroke
            } else {
                fillColor = studio.nodeDefaultFill
                textColor = studio.nodeDefaultText
                strokeColor = isSelected ? studio.nodeSelectStroke : studio.nodeDefaultStroke
            }

            // Active / Selected / Connect-Source Dashed Halo Ring
            let isConnectSrc = (connectSourceNodeID == node.id)
            if isActive || isSelected || isConnectSrc {
                let haloR = r + (isConnectSrc ? 8 : 6)
                let haloRect = CGRect(x: center.x - haloR, y: center.y - haloR, width: haloR * 2, height: haloR * 2)
                context.stroke(
                    Path(ellipseIn: haloRect),
                    with: .color((isActive ? Color(hex: "#F59E0B") : studio.haloAccent).opacity(isConnectSrc ? 0.98 : 0.85)),
                    style: StrokeStyle(lineWidth: isConnectSrc ? 2.6 : 2, dash: [5, 4])
                )
            }

            let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
            let circle = Path(ellipseIn: rect)
            context.fill(circle, with: .color(fillColor))
            context.stroke(circle, with: .color(strokeColor), lineWidth: isSelected ? 2.8 : 2.0)

            // Word-Wrapped Multi-Line Node Label (never overflows outside node circle!)
            let totalH = CGFloat(metrics.lines.count) * metrics.lineHeight
            let startY = center.y - totalH * 0.5 + metrics.lineHeight * 0.5
            for (lineIdx, lineText) in metrics.lines.enumerated() {
                let y = startY + CGFloat(lineIdx) * metrics.lineHeight
                context.draw(
                    Text(verbatim: lineText)
                        .font(CPHFont.mono(metrics.fontSize, weight: .bold))
                        .foregroundStyle(textColor),
                    at: CGPoint(x: center.x, y: y)
                )
            }

            // Node Weight Pill (above node — wraps cleanly for long weights!)
            if let nw = node.weight, !nw.isEmpty {
                let wLines = wrapTextLines("w:\(nw)", maxCharsPerLine: 14, maxLines: 3)
                let maxChars = wLines.map(\.count).max() ?? 3
                let pillW = max(34.0, CGFloat(maxChars) * 6.6 + 12.0)
                let wLineH: CGFloat = 12.5
                let pillH = max(18.0, CGFloat(wLines.count) * wLineH + 6.0)
                let pillCenter = CGPoint(x: center.x, y: center.y - r - pillH * 0.5 - 5.0)
                let pillRect = CGRect(x: pillCenter.x - pillW * 0.5, y: pillCenter.y - pillH * 0.5, width: pillW, height: pillH)
                let pillPath = Path(roundedRect: pillRect, cornerRadius: 8)
                context.fill(pillPath, with: .color(studio.badgeFill))
                context.stroke(
                    pillPath,
                    with: .color(isSelected ? studio.badgeStrokeSelect : studio.badgeStrokeDefault),
                    lineWidth: isSelected ? 1.6 : 1.1
                )
                let wStartY = pillCenter.y - (CGFloat(wLines.count) * wLineH) * 0.5 + wLineH * 0.5
                for (li, lt) in wLines.enumerated() {
                    context.draw(
                        Text(verbatim: lt)
                            .font(CPHFont.mono(10, weight: .bold))
                            .foregroundStyle(isSelected ? studio.badgeTextSelect : studio.badgeTextDefault),
                        at: CGPoint(x: pillCenter.x, y: wStartY + CGFloat(li) * wLineH)
                    )
                }
            }

            // Algorithm Annotation Pill (below node, e.g. d:2)
            if let ann = step?.nodeAnnotations[node.id], !ann.isEmpty {
                let pillW = max(34.0, CGFloat(ann.count) * 6.5 + 12.0)
                let pillCenter = CGPoint(x: center.x, y: center.y + r + 13)
                let pillRect = CGRect(x: pillCenter.x - pillW * 0.5, y: pillCenter.y - 9, width: pillW, height: 18)
                let pillPath = Path(roundedRect: pillRect, cornerRadius: 5)
                context.fill(pillPath, with: .color(studio.badgeFill))
                context.stroke(pillPath, with: .color(studio.haloAccent.opacity(0.85)), lineWidth: 1.2)
                context.draw(
                    Text(verbatim: ann)
                        .font(CPHFont.mono(9.5, weight: .bold))
                        .foregroundStyle(studio.textPrimary),
                    at: pillCenter
                )
            }
        }
    }

    private func drawDraftEdgeAndLasso(context: inout GraphicsContext) {
        // Live rubber-band preview line for BOTH drag-edge tool AND double-click / button Connect Mode!
        let activeSrcId = edgeDraftSourceID ?? connectSourceNodeID
        let rawTargetScreen = edgeDraftTargetScreen ?? hoverPointerScreen

        if let srcId = activeSrcId,
           let src = store.currentTab.data.nodes.first(where: { $0.id == srcId }),
           let rawTarget = rawTargetScreen {
            let p1 = viewportTransform.worldToScreen(CGPoint(x: src.x, y: src.y))
            let srcR = nodeVisualMetrics(for: src).radius
            let hoveredTargetNode: GraphNode? = hitTestNode(at: rawTarget).flatMap { tid in
                guard tid != srcId || store.currentTab.settings.isDirected else { return nil }
                return store.currentTab.data.nodes.first(where: { $0.id == tid })
            }

            let targetCenter = hoveredTargetNode.map { viewportTransform.worldToScreen(CGPoint(x: $0.x, y: $0.y)) } ?? rawTarget
            let targetR = hoveredTargetNode.map { nodeVisualMetrics(for: $0).radius } ?? 0

            if let targetNode = hoveredTargetNode {
                let snapR = targetR + 6
                let snapRect = CGRect(x: targetCenter.x - snapR, y: targetCenter.y - snapR, width: snapR * 2, height: snapR * 2)
                context.stroke(
                    Path(ellipseIn: snapRect),
                    with: .color(studio.accent.opacity(0.95)),
                    style: StrokeStyle(lineWidth: 2.4)
                )
                _ = targetNode
            }

            let dx = targetCenter.x - p1.x
            let dy = targetCenter.y - p1.y
            let dist = max(1, hypot(dx, dy))
            if dist > srcR + 2 {
                let ux = dx / dist
                let uy = dy / dist
                let startPt = CGPoint(x: p1.x + ux * srcR, y: p1.y + uy * srcR)
                let endPt = CGPoint(x: targetCenter.x - ux * targetR, y: targetCenter.y - uy * targetR)

                var p = Path()
                p.move(to: startPt)
                p.addLine(to: endPt)
                context.stroke(p, with: .color(studio.accent.opacity(0.28)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                context.stroke(p, with: .color(studio.accent), style: StrokeStyle(lineWidth: 2.4, lineCap: .round, dash: [7, 5]))

                if store.currentTab.settings.isDirected {
                    let angle = atan2(endPt.y - startPt.y, endPt.x - startPt.x)
                    let headLen: CGFloat = 11
                    var head = Path()
                    head.move(to: endPt)
                    head.addLine(to: CGPoint(x: endPt.x - headLen * cos(angle - 0.42), y: endPt.y - headLen * sin(angle - 0.42)))
                    head.addLine(to: CGPoint(x: endPt.x - headLen * cos(angle + 0.42), y: endPt.y - headLen * sin(angle + 0.42)))
                    head.closeSubpath()
                    context.fill(head, with: .color(studio.accent))
                }
            }
        }

        if draftLassoScreen.count > 1 {
            var p = Path()
            p.move(to: draftLassoScreen[0])
            for pt in draftLassoScreen.dropFirst() { p.addLine(to: pt) }
            p.closeSubpath()
            context.fill(p, with: .color(studio.lassoFill))
            context.stroke(p, with: .color(studio.lassoStroke), style: StrokeStyle(lineWidth: 1.8, dash: [5, 4]))
        }

        if let o = boxSelectOriginScreen, let c = boxSelectCurrentScreen {
            let rect = CGRect(
                x: min(o.x, c.x),
                y: min(o.y, c.y),
                width: abs(c.x - o.x),
                height: abs(c.y - o.y)
            )
            let p = Path(rect)
            context.fill(p, with: .color(studio.lassoFill))
            context.stroke(p, with: .color(studio.lassoStroke), style: StrokeStyle(lineWidth: 1.6, dash: [5, 4]))
        }
    }

    // MARK: - Canvas Gesture & Hit-Testing

    private var hasCurrentMultiSelectModifier: Bool {
        #if os(macOS)
        return !NSEvent.modifierFlags.intersection([.control, .command, .shift]).isEmpty
        #else
        return false
        #endif
    }

    private func handleModifierMultiSelectClick(at screenPt: CGPoint) -> Bool {
        guard ink.activeTool == .none, store.activeCanvasTool == .select else { return false }
        let now = Date().timeIntervalSinceReferenceDate
        guard (now - lastModifierToggleTime) > 0.06 else { return true }
        if connectSourceNodeID != nil {
            connectSourceNodeID = nil
        }
        if let nid = hitTestNode(at: screenPt) {
            lastModifierToggleTime = now
            store.toggleNodeInSelection(nid)
            let total = store.selectedNodeIDs.count + store.allSelectedEdgeIDs.count
            if autoOpenTracerOnSelect && total > 0 {
                withAnimation(.snappy(duration: 0.18)) { store.isInspectorOpen = true }
            }
            return true
        }
        if let eid = hitTestEdge(at: screenPt) {
            lastModifierToggleTime = now
            store.toggleEdgeInSelection(eid)
            let total = store.selectedNodeIDs.count + store.allSelectedEdgeIDs.count
            if autoOpenTracerOnSelect && total > 0 {
                withAnimation(.snappy(duration: 0.18)) { store.isInspectorOpen = true }
            }
            return true
        }
        return false
    }

    private func edgeIntersectsPolygon(
        _ e: GraphEdge,
        nodeMap: [String: GraphNode],
        pickedNodes: Set<String>,
        worldPoly: [CGPoint]
    ) -> Bool {
        guard let u = nodeMap[e.source], let v = nodeMap[e.target] else { return false }
        if pickedNodes.contains(u.id) && pickedNodes.contains(v.id) { return true }
        if u.id == v.id {
            let loopCenter = CGPoint(x: u.x, y: u.y - 20.0 - 18.4 * 0.55)
            return InkGeometry.pointInPolygon(loopCenter, polygon: worldPoly)
        }
        let curveOffset = parallelCurveOffset(for: e)
        let p1 = CGPoint(x: u.x, y: u.y)
        let p2 = CGPoint(x: v.x, y: v.y)
        let dx = p2.x - p1.x
        let dy = p2.y - p1.y
        let dist = max(1.0, hypot(dx, dy))
        let nx = -dy / dist
        let ny = dx / dist
        let ctrl = CGPoint(x: (p1.x + p2.x) * 0.5 + nx * curveOffset, y: (p1.y + p2.y) * 0.5 + ny * curveOffset)
        for t in [CGFloat(0.25), CGFloat(0.5), CGFloat(0.75)] {
            let mt = 1.0 - t
            let pt = CGPoint(
                x: mt * mt * p1.x + 2 * mt * t * ctrl.x + t * t * p2.x,
                y: mt * mt * p1.y + 2 * mt * t * ctrl.y + t * t * p2.y
            )
            if InkGeometry.pointInPolygon(pt, polygon: worldPoly) {
                return true
            }
        }
        return false
    }

    private func selectGraphElementsInPolygon(_ worldPoly: [CGPoint], additive: Bool = false) {
        guard worldPoly.count >= 3 else { return }
        var pickedNodes = Set<String>()
        var nodeMap: [String: GraphNode] = [:]
        for node in store.currentTab.data.nodes {
            nodeMap[node.id] = node
            if InkGeometry.pointInPolygon(CGPoint(x: node.x, y: node.y), polygon: worldPoly) {
                pickedNodes.insert(node.id)
            }
        }

        var pickedEdges = Set<String>()
        for edge in store.currentTab.data.edges {
            if edgeIntersectsPolygon(edge, nodeMap: nodeMap, pickedNodes: pickedNodes, worldPoly: worldPoly) {
                pickedEdges.insert(edge.id)
            }
        }

        if additive {
            store.selectedNodeIDs.formUnion(pickedNodes)
            store.selectedEdgeIDs.formUnion(pickedEdges)
            if let eid = store.selectedEdgeID {
                store.selectedEdgeIDs.insert(eid)
            }
        } else {
            store.selectedNodeIDs = pickedNodes
            store.selectedEdgeIDs = pickedEdges
        }
        store.selectedEdgeID = store.selectedEdgeIDs.count == 1 ? store.selectedEdgeIDs.first : nil

        let nc = store.selectedNodeIDs.count
        let ec = store.allSelectedEdgeIDs.count
        if nc > 0 || ec > 0 {
            if autoOpenTracerOnSelect {
                withAnimation(.snappy(duration: 0.18)) { store.isInspectorOpen = true }
            }
            workspace.showToast("Selected \(nc) nodes, \(ec) edges")
        }
    }

    private var canvasInteractionGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("graphStage"))
            .onChanged { val in
                guard ink.activeTool == .none else { return }
                let start = val.startLocation
                let loc = val.location
                let modMulti = hasCurrentMultiSelectModifier

                switch store.activeCanvasTool {
                case .select:
                    if connectSourceNodeID != nil {
                        hoverPointerScreen = loc
                        return
                    }
                    if draggingNodeID == nil && lastPanDrag == .zero && boxSelectOriginScreen == nil {
                        if modMulti {
                            gestureStartedWithModifier = true
                            if let nid = hitTestNode(at: start) {
                                draggingNodeID = nid
                                lastNodeDragWorld = viewportTransform.screenToWorld(start)
                            } else if hitTestEdge(at: start) != nil {
                                // Hold pan until release so edge Ctrl/Cmd/Shift-click toggles cleanly.
                                lastPanDrag = CGSize(width: 0.001, height: 0.001)
                            } else {
                                boxSelectOriginScreen = start
                                boxSelectCurrentScreen = loc
                            }
                        } else if let nid = hitTestNode(at: start) {
                            nodeWasSolelySelectedOnDown = (store.selectedNodeIDs == [nid] && store.allSelectedEdgeIDs.isEmpty)
                            edgeWasSelectedOnDown = false
                            draggingNodeID = nid
                            lastNodeDragWorld = viewportTransform.screenToWorld(start)
                            if !store.selectedNodeIDs.contains(nid) {
                                store.selectedNodeIDs = [nid]
                                store.selectedEdgeID = nil
                                store.selectedEdgeIDs.removeAll()
                            }
                        } else if let eid = hitTestEdge(at: start) {
                            edgeWasSelectedOnDown = (store.allSelectedEdgeIDs == [eid] && store.selectedNodeIDs.isEmpty)
                            nodeWasSolelySelectedOnDown = false
                            if !store.allSelectedEdgeIDs.contains(eid) {
                                store.selectedNodeIDs.removeAll()
                                store.selectedEdgeID = eid
                                store.selectedEdgeIDs = [eid]
                            }
                            lastPanDrag = val.translation
                        } else {
                            nodeWasSolelySelectedOnDown = false
                            edgeWasSelectedOnDown = false
                            lastPanDrag = val.translation
                        }
                    }

                    if boxSelectOriginScreen != nil {
                        boxSelectCurrentScreen = loc
                    } else if let nid = draggingNodeID {
                        let moved = hypot(val.translation.width, val.translation.height)
                        if !gestureStartedWithModifier || moved >= 8 {
                            let curWorld = viewportTransform.screenToWorld(loc)
                            let prevWorld = lastNodeDragWorld ?? curWorld
                            let dx = Double(curWorld.x - prevWorld.x)
                            let dy = Double(curWorld.y - prevWorld.y)
                            if hypot(dx, dy) > 0.25 {
                                if !didPushNodeDragUndo {
                                    store.pushUndo()
                                    didPushNodeDragUndo = true
                                }
                                lastNodeDragWorld = curWorld
                                let movingIDs = store.selectedNodeIDs.contains(nid) ? store.selectedNodeIDs : [nid]
                                store.moveNodes(movingIDs, dx: dx, dy: dy)
                            }
                        }
                    } else if !gestureStartedWithModifier {
                        let dx = val.translation.width - lastPanDrag.width
                        let dy = val.translation.height - lastPanDrag.height
                        viewportTransform.pan.width += dx
                        viewportTransform.pan.height += dy
                        lastPanDrag = val.translation
                    }

                case .lasso:
                    draftLassoScreen.append(loc)

                case .addNode:
                    break

                case .addEdge:
                    if edgeDraftSourceID == nil {
                        edgeDraftSourceID = hitTestNode(at: start)
                    }
                    edgeDraftTargetScreen = loc
                }
            }
            .onEnded { val in
                guard ink.activeTool == .none else { return }
                let moved = hypot(val.translation.width, val.translation.height)
                let wasModifierOrMulti = gestureStartedWithModifier || hasCurrentMultiSelectModifier

                if let origin = boxSelectOriginScreen, let cur = boxSelectCurrentScreen, moved >= 6 {
                    let s1 = CGPoint(x: min(origin.x, cur.x), y: min(origin.y, cur.y))
                    let s2 = CGPoint(x: max(origin.x, cur.x), y: min(origin.y, cur.y))
                    let s3 = CGPoint(x: max(origin.x, cur.x), y: max(origin.y, cur.y))
                    let s4 = CGPoint(x: min(origin.x, cur.x), y: max(origin.y, cur.y))
                    let worldPoly = [s1, s2, s3, s4].map { viewportTransform.screenToWorld($0) }
                    selectGraphElementsInPolygon(worldPoly, additive: wasModifierOrMulti)
                } else if store.activeCanvasTool == .select, let srcID = connectSourceNodeID {
                    // Connect Mode: generous target click or drag-to-target always creates the edge cleanly!
                    if let dstID = hitTestNode(at: val.location) {
                        if let created = store.addEdge(source: srcID, target: dstID) {
                            let srcLbl = store.currentTab.data.nodes.first(where: { $0.id == srcID })?.label ?? srcID
                            let dstLbl = store.currentTab.data.nodes.first(where: { $0.id == dstID })?.label ?? dstID
                            workspace.showToast("Connected \(srcLbl) \(created.directed ? "→" : "—") \(dstLbl)", kind: .success)
                        }
                    }
                    connectSourceNodeID = nil
                    lastNodeTap = nil
                    lastEmptyCanvasTap = nil
                } else if store.activeCanvasTool == .select && wasModifierOrMulti && moved < 8 {
                    _ = handleModifierMultiSelectClick(at: val.location)
                } else if store.activeCanvasTool == .select && moved < 6 {
                    let now = Date().timeIntervalSinceReferenceDate
                    if let nid = hitTestNode(at: val.location) {
                        lastEmptyCanvasTap = nil
                        if let prevTap = lastNodeTap,
                           prevTap.nodeID == nid,
                           (now - prevTap.time) < 0.36 {
                            // Double-Click Node -> Enter Edge Connect Mode (matching Canvas.tsx!)
                            lastNodeTap = nil
                            store.selectedNodeIDs = [nid]
                            store.selectedEdgeID = nil
                            store.selectedEdgeIDs.removeAll()
                            connectSourceNodeID = nid
                            hoverPointerScreen = val.location
                            let lbl = store.currentTab.data.nodes.first(where: { $0.id == nid })?.label ?? nid
                            workspace.showToast("Connecting from Node \(lbl)… Click another node to connect")
                        } else {
                            // Single-Click Node -> Select & immediately open Node Tracer (matching PropertiesInspector.tsx!)
                            lastNodeTap = (now, nid)
                            store.selectedNodeIDs = [nid]
                            store.selectedEdgeID = nil
                            store.selectedEdgeIDs.removeAll()
                            if autoOpenTracerOnSelect || nodeWasSolelySelectedOnDown {
                                withAnimation(.snappy(duration: 0.2)) { store.isInspectorOpen = true }
                            }
                        }
                    } else if let eid = hitTestEdge(at: val.location) {
                        lastEmptyCanvasTap = nil
                        lastNodeTap = nil
                        connectSourceNodeID = nil
                        store.selectedEdgeID = eid
                        store.selectedEdgeIDs = [eid]
                        store.selectedNodeIDs.removeAll()
                        if autoOpenTracerOnSelect || edgeWasSelectedOnDown {
                            withAnimation(.snappy(duration: 0.2)) { store.isInspectorOpen = true }
                        }
                    } else {
                        lastNodeTap = nil
                        if let prev = lastEmptyCanvasTap,
                           (now - prev.time) < 0.38,
                           hypot(val.location.x - prev.pt.x, val.location.y - prev.pt.y) < 28 {
                            // Double-Click Empty Canvas -> Add New Node at world position (matching Canvas.tsx!)
                            lastEmptyCanvasTap = nil
                            let w = viewportTransform.screenToWorld(val.location)
                            let added = store.addNode(at: w)
                            workspace.showToast("Added Node \(added.label)", kind: .success)
                        } else {
                            lastEmptyCanvasTap = (now, val.location)
                            store.clearSelection()
                            editingNoteID = nil
                            editingTextID = nil
                        }
                    }
                } else if store.activeCanvasTool == .addNode && moved < 8 {
                    let w = viewportTransform.screenToWorld(val.location)
                    let added = store.addNode(at: w)
                    workspace.showToast("Added Node \(added.label)", kind: .success)
                } else if let src = edgeDraftSourceID, let dst = hitTestNode(at: val.location) {
                    if let created = store.addEdge(source: src, target: dst) {
                        workspace.showToast("Connected \(src) \(created.directed ? "→" : "—") \(dst)", kind: .success)
                    }
                } else if store.activeCanvasTool == .lasso, draftLassoScreen.count >= 3 {
                    let worldPoly = draftLassoScreen.map { viewportTransform.screenToWorld($0) }
                    selectGraphElementsInPolygon(worldPoly)
                } else if didPushNodeDragUndo {
                    store.save()
                }

                lastPanDrag = .zero
                draggingNodeID = nil
                lastNodeDragWorld = nil
                didPushNodeDragUndo = false
                nodeWasSolelySelectedOnDown = false
                edgeWasSelectedOnDown = false
                gestureStartedWithModifier = false
                boxSelectOriginScreen = nil
                boxSelectCurrentScreen = nil
                edgeDraftSourceID = nil
                edgeDraftTargetScreen = nil
                draftLassoScreen = []
            }
    }

    private func hitTestNode(at screenPt: CGPoint) -> String? {
        for node in store.currentTab.data.nodes.reversed() {
            let r = max(16, nodeVisualMetrics(for: node).radius + 2)
            let s = viewportTransform.worldToScreen(CGPoint(x: node.x, y: node.y))
            if hypot(screenPt.x - s.x, screenPt.y - s.y) <= r {
                return node.id
            }
        }
        return nil
    }

    private func hitTestEdge(at screenPt: CGPoint) -> String? {
        let tab = store.currentTab
        let nodeDict = Dictionary(uniqueKeysWithValues: tab.data.nodes.map { ($0.id, $0) })
        let tolSq: Double = 256.0

        for edge in tab.data.edges.reversed() {
            guard let u = nodeDict[edge.source], let v = nodeDict[edge.target] else { continue }
            let p1 = viewportTransform.worldToScreen(CGPoint(x: u.x, y: u.y))
            let p2 = viewportTransform.worldToScreen(CGPoint(x: v.x, y: v.y))

            if u.id == v.id {
                let nodeR = max(14.0, 20.0 * viewportTransform.zoom)
                let loopR = nodeR * 0.92
                let c = CGPoint(x: p1.x, y: p1.y - nodeR - loopR * 0.55)
                let d = abs(hypot(screenPt.x - c.x, screenPt.y - c.y) - loopR)
                if d <= 15.0 { return edge.id }
                continue
            }

            let curveOffset = parallelCurveOffset(for: edge) * viewportTransform.zoom
            if abs(curveOffset) < 0.5 {
                let d2 = InkGeometry.distSqToSegment(
                    px: Double(screenPt.x), py: Double(screenPt.y),
                    ax: Double(p1.x), ay: Double(p1.y),
                    bx: Double(p2.x), by: Double(p2.y)
                )
                if d2 <= tolSq { return edge.id }
            } else {
                let dx = p2.x - p1.x
                let dy = p2.y - p1.y
                let dist = max(1, hypot(dx, dy))
                let nx = -dy / dist
                let ny = dx / dist
                let mid = CGPoint(x: (p1.x + p2.x) * 0.5 + nx * curveOffset, y: (p1.y + p2.y) * 0.5 + ny * curveOffset)
                var prev = p1
                for step in 1...14 {
                    let t = CGFloat(step) / 14.0
                    let mt = 1.0 - t
                    let cur = CGPoint(
                        x: mt * mt * p1.x + 2 * mt * t * mid.x + t * t * p2.x,
                        y: mt * mt * p1.y + 2 * mt * t * mid.y + t * t * p2.y
                    )
                    let d2 = InkGeometry.distSqToSegment(
                        px: Double(screenPt.x), py: Double(screenPt.y),
                        ax: Double(prev.x), ay: Double(prev.y),
                        bx: Double(cur.x), by: Double(cur.y)
                    )
                    if d2 <= tolSq { return edge.id }
                    prev = cur
                }
            }
        }
        return nil
    }

    // MARK: - Borderless Floating Text & Structured Sticky Notes

    private func graphFloatingTextItem(_ item: GraphFloatingText) -> some View {
        let pos = viewportTransform.worldToScreen(CGPoint(x: item.x, y: item.y))
        let isEditing = editingTextID == item.id
        return HStack(spacing: 4) {
            if isEditing {
                TextField("Floating text", text: Binding(
                    get: { item.text },
                    set: { txt in
                        var t = store.currentTab
                        if let idx = t.floatingTexts.firstIndex(where: { $0.id == item.id }) {
                            t.floatingTexts[idx].text = txt
                            store.currentTab = t
                        }
                    }
                ))
                .textFieldStyle(.plain)
                .font(CPHFont.mono(CGFloat(item.fontSize), weight: .semibold))
                .foregroundStyle(Color(hex: item.colorHex))
                .frame(minWidth: 110, maxWidth: 260)
                .onSubmit { editingTextID = nil; store.save() }

                Button("Done") { editingTextID = nil; store.save() }
                    .font(.system(size: 10, weight: .semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(studio.accent, in: RoundedRectangle(cornerRadius: 4))
                    .foregroundStyle(studio.accentInk)
                    .buttonStyle(.plain)

                Button {
                    store.pushUndo()
                    var t = store.currentTab
                    t.floatingTexts.removeAll { $0.id == item.id }
                    store.currentTab = t
                    editingTextID = nil
                    store.save()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 10))
                        .foregroundStyle(Color(hex: "#F43F5E"))
                }
                .buttonStyle(.plain)
            } else {
                Text(item.text)
                    .font(CPHFont.mono(CGFloat(item.fontSize), weight: .semibold))
                    .foregroundStyle(studio.isLight && item.colorHex.uppercased() == "#F0EEE9" ? studio.textPrimary : Color(hex: item.colorHex))
                    .onTapGesture(count: 2) { editingTextID = item.id }
            }
        }
        .padding(.horizontal, isEditing ? 8 : 4)
        .padding(.vertical, isEditing ? 5 : 2)
        .background(isEditing ? studio.bgSurface.opacity(0.92) : Color.clear, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(isEditing ? studio.accent : Color.clear, lineWidth: 1))
        .position(pos)
        .gesture(
            DragGesture(coordinateSpace: .named("graphStage"))
                .onChanged { val in
                    guard !isEditing else { return }
                    let dx = Double((val.translation.width - textDragTranslation.width) / max(0.2, viewportTransform.zoom))
                    let dy = Double((val.translation.height - textDragTranslation.height) / max(0.2, viewportTransform.zoom))
                    textDragTranslation = val.translation
                    var t = store.currentTab
                    if let idx = t.floatingTexts.firstIndex(where: { $0.id == item.id }) {
                        t.floatingTexts[idx].x += dx
                        t.floatingTexts[idx].y += dy
                        store.currentTab = t
                    }
                }
                .onEnded { _ in textDragTranslation = .zero; store.save() }
        )
    }

    private func graphNoteCard(_ note: GraphCanvasNote) -> some View {
        let pos = viewportTransform.worldToScreen(CGPoint(x: note.x, y: note.y))
        let isEditing = editingNoteID == note.id
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Circle().fill(Color(hex: note.colorHex)).frame(width: 7, height: 7)
                Text(note.title)
                    .font(CPHFont.mono(11, weight: .bold))
                    .foregroundStyle(Color(hex: note.colorHex))
                Spacer()
                if isEditing {
                    Button("Done") { editingNoteID = nil; store.save() }
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(studio.accent, in: RoundedRectangle(cornerRadius: 4))
                        .foregroundStyle(studio.accentInk)
                        .buttonStyle(.plain)
                } else {
                    Button { editingNoteID = note.id } label: { Image(systemName: "pencil").font(.caption2) }
                        .buttonStyle(.plain)
                        .foregroundStyle(studio.textMuted)
                }
                Button {
                    store.pushUndo()
                    var t = store.currentTab
                    t.notes.removeAll { $0.id == note.id }
                    store.currentTab = t
                    store.save()
                } label: {
                    Image(systemName: "xmark").font(.caption2)
                }
                .buttonStyle(.plain)
                .foregroundStyle(studio.textMuted)
            }
            if isEditing {
                TextEditor(text: Binding(
                    get: { note.text },
                    set: { txt in
                        var t = store.currentTab
                        if let idx = t.notes.firstIndex(where: { $0.id == note.id }) {
                            t.notes[idx].text = txt
                            store.currentTab = t
                        }
                    }
                ))
                .font(CPHFont.mono(11))
                .frame(height: 76)
                .scrollContentBackground(.hidden)
            } else {
                Text(note.text)
                    .font(CPHFont.mono(11))
                    .foregroundStyle(studio.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onTapGesture(count: 2) { editingNoteID = note.id }
            }
        }
        .padding(9)
        .frame(width: CGFloat(note.width))
        .background(studio.bgSurface.opacity(0.96), in: RoundedRectangle(cornerRadius: 9))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color(hex: note.colorHex).opacity(isEditing ? 0.95 : 0.6), lineWidth: isEditing ? 1.5 : 1))
        .shadow(color: .black.opacity(studio.isLight ? 0.1 : 0.35), radius: 8, y: 3)
        .position(pos)
        .gesture(
            DragGesture(coordinateSpace: .named("graphStage"))
                .onChanged { val in
                    guard !isEditing else { return }
                    let dx = Double((val.translation.width - noteDragTranslation.width) / max(0.2, viewportTransform.zoom))
                    let dy = Double((val.translation.height - noteDragTranslation.height) / max(0.2, viewportTransform.zoom))
                    noteDragTranslation = val.translation
                    var t = store.currentTab
                    if let idx = t.notes.firstIndex(where: { $0.id == note.id }) {
                        t.notes[idx].x += dx
                        t.notes[idx].y += dy
                        store.currentTab = t
                    }
                }
                .onEnded { _ in noteDragTranslation = .zero; store.save() }
        )
    }

    // MARK: - Export & Shortcuts Sheets

    private var exportSheet: some View {
        let cpp = GraphExporters.toCppAdjacencyList(store.currentTab.data, settings: store.currentTab.settings)
        let py = GraphExporters.toPythonAdjacencyList(store.currentTab.data, settings: store.currentTab.settings)
        let txt = GraphParsers.serializeToCPInput(store.currentTab.data, settings: store.currentTab.settings)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Export Graph & Code")
                    .font(.headline)
                Spacer()
                Button("Done") { showExportSheet = false }
                    .buttonStyle(.borderedProminent)
            }
            TabView {
                exportBlock(title: "C++ Adjacency List", code: cpp).tabItem { Text("C++") }
                exportBlock(title: "Python DefaultDict", code: py).tabItem { Text("Python") }
                exportBlock(title: "Edge List Text", code: txt).tabItem { Text("Text") }
            }
            .frame(minHeight: 280)
        }
        .padding(16)
        .frame(minWidth: 300, idealWidth: 520, minHeight: 360)
    }

    private func exportBlock(title: String, code: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.subheadline.weight(.semibold))
                Spacer()
                Button("Copy") {
                    PlatformClipboard.copy(code)
                    workspace.showToast("Copied \(title)")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
            ScrollView {
                Text(code)
                    .font(CPHFont.mono(11.5))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            .padding(10)
            .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 8))
        }
    }

    private var graphShortcutsSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("CP Graph Shortcuts & Gestures")
                    .font(.headline)
                Spacer()
                Button("Done") { showShortcutsSheet = false }
                    .buttonStyle(.borderedProminent)
            }
            Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 8) {
                shortcutRow("Double-Click Canvas", "Add a new node at cursor position")
                shortcutRow("Double-Click Node", "Enter Connect Mode — click target node to add edge")
                shortcutRow("Ctrl / ⌘ / Shift + Click", "Multi-select multiple nodes & edges for batch editing")
                shortcutRow("Click Node / Edge", "Open Node/Edge Tracer (weights, types, colors, BFS/DFS)")
                shortcutRow("Drag Node", "Reposition freely (multi-drags selected nodes together)")
                shortcutRow("2-Finger Trackpad Scroll", "Pan canvas smoothly")
                shortcutRow("Pinch / ⌘-Scroll", "Anchored zoom (respects Zoom Lock)")
                shortcutRow("Delete / Backspace", "Delete all selected nodes and edges")
                shortcutRow("Esc", "Cancel Connect Mode, exit tool, close Tracer, or deselect")
                shortcutRow("Double-Click Tab", "Rename graph / testcase tab")
            }
            .font(.callout)
        }
        .padding(18)
        .frame(minWidth: 300, idealWidth: 480)
    }

    private func shortcutRow(_ keys: String, _ desc: String) -> some View {
        GridRow {
            Text(keys)
                .font(CPHFont.mono(11.5, weight: .bold))
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(studio.bgElevated, in: RoundedRectangle(cornerRadius: 5))
            Text(desc)
                .foregroundStyle(.secondary)
        }
    }
}
