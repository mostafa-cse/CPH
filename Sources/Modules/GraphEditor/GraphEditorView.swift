import Observation
import SwiftUI

@Observable
public final class GraphEditorStore {
    public var tabs: [GraphWorkspaceTab] = []
    public var activeTabIndex: Int = 0
    public var activeCanvasTool: GraphCanvasTool = .select
    public var selectedNodeIDs: Set<String> = []
    public var selectedEdgeID: String?
    public var selectedAlgorithm: GraphAlgorithmKind = .bfs
    public var algorithmStartNodeID: String?
    public var algorithmSteps: [GraphAlgorithmStep] = []
    public var currentStepIndex: Int = 0
    public var isPlayingAlgorithm: Bool = false
    public var playbackInterval: Double = 0.55

    private let storageKey = "graph_editor_tabs_v1"

    public init() {
        if let loaded = WorkspaceStore.shared.loadCodable([GraphWorkspaceTab].self, key: storageKey), !loaded.isEmpty {
            tabs = loaded
        } else {
            let sample = "1 2 4\n1 3 2\n2 4 5\n3 4 1\n3 5 7\n4 6 3\n5 6 2"
            let settings = GraphSettings(isDirected: false, isWeighted: true, isZeroIndexed: false, layout: .force)
            let parsed = GraphParsers.parse(rawText: sample, settings: settings)
            tabs = [GraphWorkspaceTab(name: "Graph 1", inputText: sample, settings: parsed.settings, data: parsed.data)]
        }
    }

    public var currentTab: GraphWorkspaceTab {
        get {
            let safe = min(max(0, activeTabIndex), max(0, tabs.count - 1))
            return tabs[safe]
        }
        set {
            let safe = min(max(0, activeTabIndex), max(0, tabs.count - 1))
            guard tabs.indices.contains(safe) else { return }
            tabs[safe] = newValue
            save()
        }
    }

    public var currentStats: GraphStats {
        GraphParsers.computeStats(currentTab.data, isDirected: currentTab.settings.isDirected)
    }

    public var currentAlgoStep: GraphAlgorithmStep? {
        guard algorithmSteps.indices.contains(currentStepIndex) else { return nil }
        return algorithmSteps[currentStepIndex]
    }

    public func syncFromText(_ text: String) {
        var tab = currentTab
        tab.inputText = text
        let existing = Dictionary(uniqueKeysWithValues: tab.data.nodes.map { ($0.id, $0) })
        let res = GraphParsers.parse(rawText: text, settings: tab.settings, existingNodes: existing)
        if let multi = res.multiTestCases, multi.count >= 2 {
            // Populate multi-testcase tabs automatically!
            var newTabs: [GraphWorkspaceTab] = []
            for tc in multi {
                let tcParsed = GraphParsers.parse(rawText: tc.text, settings: tab.settings)
                newTabs.append(GraphWorkspaceTab(name: tc.name, inputText: tc.text, settings: tcParsed.settings, data: tcParsed.data))
            }
            tabs = newTabs
            activeTabIndex = 0
            clearAlgorithm()
            save()
            return
        }
        tab.data = res.data
        tab.settings = res.settings
        currentTab = tab
        clearAlgorithm()
    }

    public func syncTextFromCanvas() {
        var tab = currentTab
        tab.inputText = GraphParsers.serializeToCPInput(tab.data, settings: tab.settings)
        currentTab = tab
    }

    public func applyLayout(_ mode: GraphLayoutMode) {
        var tab = currentTab
        tab.settings.layout = mode
        tab.data = GraphLayouts.apply(mode, to: tab.data, rootId: tab.settings.treeRootId)
        currentTab = tab
    }

    public func generate(_ kind: GraphGeneratorKind, n: Int = 7) {
        var tab = currentTab
        let opt = GraphGenerators.Options(
            nodeCount: n,
            isZeroIndexed: tab.settings.isZeroIndexed,
            isWeighted: tab.settings.isWeighted
        )
        let gen = GraphGenerators.generate(kind, options: opt)
        tab.data = gen.data
        tab.settings = gen.settings
        tab.inputText = GraphParsers.serializeToCPInput(gen.data, settings: gen.settings)
        currentTab = tab
        clearAlgorithm()
    }

    public func toggleIndexing(toZero: Bool) {
        var tab = currentTab
        guard tab.settings.isZeroIndexed != toZero else { return }
        tab.settings.isZeroIndexed = toZero
        tab.data = GraphParsers.toggleIndexing(tab.data, toZeroIndexed: toZero)
        tab.inputText = GraphParsers.serializeToCPInput(tab.data, settings: tab.settings)
        currentTab = tab
        clearAlgorithm()
    }

    public func addTab() {
        let next = GraphWorkspaceTab(name: "Graph \(tabs.count + 1)", inputText: "1 2\n2 3\n3 1", settings: GraphSettings())
        let parsed = GraphParsers.parse(rawText: next.inputText, settings: next.settings)
        var ready = next
        ready.data = parsed.data
        tabs.append(ready)
        activeTabIndex = tabs.count - 1
        clearAlgorithm()
        save()
    }

    public func removeActiveTab() {
        guard tabs.count > 1 else { return }
        tabs.remove(at: activeTabIndex)
        activeTabIndex = min(activeTabIndex, tabs.count - 1)
        clearAlgorithm()
        save()
    }

    public func runSelectedAlgorithm() {
        let tab = currentTab
        let start = algorithmStartNodeID ?? tab.settings.treeRootId ?? tab.data.nodes.first?.id
        algorithmSteps = GraphAlgorithms.run(selectedAlgorithm, data: tab.data, startNodeId: start, isDirected: tab.settings.isDirected)
        currentStepIndex = 0
        isPlayingAlgorithm = false
    }

    public func clearAlgorithm() {
        algorithmSteps = []
        currentStepIndex = 0
        isPlayingAlgorithm = false
    }

    public func addNote() {
        var tab = currentTab
        tab.notes.append(GraphCanvasNote(
            title: "Graph Note",
            text: "// Observations & complexity",
            x: Double.random(in: -120...120),
            y: Double.random(in: -100...100)
        ))
        currentTab = tab
    }

    public func save() {
        WorkspaceStore.shared.saveCodable(tabs, key: storageKey)
    }
}

public struct GraphEditorView: View {
    @Bindable public var store: GraphEditorStore
    @Bindable public var ink: InkController
    @Bindable public var workspace: AppWorkspaceState

    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var viewportTransform = CanvasViewportTransform(pan: .zero, zoom: 1.0)
    @State private var hasCenteredOnce = false
    @State private var lastPanDrag: CGSize = .zero
    @State private var basePinchZoom: CGFloat?
    @State private var draggingNodeID: String?
    @State private var edgeDraftSourceID: String?
    @State private var edgeDraftTargetScreen: CGPoint?
    @State private var draftLassoScreen: [CGPoint] = []
    @State private var isInspectorSheetPresented = false
    @State private var inspectorNodeID: String?
    @State private var nodeCountGen: Int = 7

    private let inkScope = "graph_canvas"

    public init(store: GraphEditorStore, ink: InkController, workspace: AppWorkspaceState) {
        self.store = store
        self.ink = ink
        self.workspace = workspace
    }

    private var palette: CPHPalette { workspace.palette }
    private var isCompactWidth: Bool { sizeClass == .compact }

    public var body: some View {
        HStack(spacing: 0) {
            if workspace.isSidebarVisible && !isCompactWidth {
                sidebarContent
                    .frame(width: 310)
                Divider().overlay(palette.border)
            }

            ZStack {
                palette.canvasBackground.ignoresSafeArea()
                graphCanvasStage

                // Top floating whiteboard toolbar + tool selector
                VStack(spacing: 8) {
                    if ink.activeTool != .none {
                        WhiteboardToolbarView(ink: ink, scope: inkScope, theme: workspace.themeMode)
                    } else {
                        canvasEditBar
                    }
                    Spacer()
                }
                .padding(.top, workspace.isFullDisplayMode ? 52 : 10)
                .padding(.horizontal, 12)

                // Algorithm Player + Status Pill
                VStack {
                    Spacer()
                    if !store.algorithmSteps.isEmpty {
                        algorithmPlayerCard
                            .padding(.horizontal, 14)
                    }
                    HStack {
                        statsPill
                        Spacer()
                        viewControlCluster
                    }
                    .padding(12)
                }
            }
        }
        .sheet(isPresented: $isInspectorSheetPresented) {
            NavigationStack {
                sidebarContent
                    .navigationTitle("Graph Inspector")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { isInspectorSheetPresented = false }
                        }
                    }
            }
        }
        .sheet(item: Binding(
            get: { inspectorNodeID.flatMap { id in store.currentTab.data.nodes.first(where: { $0.id == id }) } },
            set: { if $0 == nil { inspectorNodeID = nil } }
        )) { node in
            nodeEditSheet(node)
        }
        .task(id: store.isPlayingAlgorithm) {
            while store.isPlayingAlgorithm && !Task.isCancelled {
                try? await Task.sleep(for: .seconds(store.playbackInterval))
                if store.currentStepIndex + 1 < store.algorithmSteps.count {
                    store.currentStepIndex += 1
                } else {
                    store.isPlayingAlgorithm = false
                }
            }
        }
        .onChange(of: workspace.indexingMode) { _, newVal in
            store.toggleIndexing(toZero: newVal == .zero)
        }
    }

    // MARK: - Left Inspector Sidebar

    private var sidebarContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Multi-graph Tab Bar
                VStack(alignment: .leading, spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(Array(store.tabs.enumerated()), id: \.element.id) { idx, tab in
                                Button(tab.name) {
                                    store.activeTabIndex = idx
                                    store.clearAlgorithm()
                                }
                                .buttonStyle(.bordered)
                                .tint(store.activeTabIndex == idx ? palette.accent : palette.textMuted)
                                .controlSize(.small)
                            }
                            Button("+ Graph") { store.addTab() }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.small)
                            if store.tabs.count > 1 {
                                Button(role: .destructive) { store.removeActiveTab() } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                    }

                    Button {
                        store.addNote()
                    } label: {
                        Label("Add Canvas Note", systemImage: "note.text.badge.plus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Divider().overlay(palette.border)

                // Input & Format Toggles
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("GRAPH INPUT")
                            .font(CPHFont.mono(11, weight: .bold))
                            .foregroundStyle(palette.textMuted)
                        Spacer()
                        Menu("Export") {
                            Button("Copy C++ Adjacency List") {
                                PlatformClipboard.copy(GraphExporters.toCppAdjacencyList(store.currentTab.data, settings: store.currentTab.settings))
                                workspace.showToast("Copied C++ Adjacency List", kind: .success)
                            }
                            Button("Copy Python Adjacency List") {
                                PlatformClipboard.copy(GraphExporters.toPythonAdjacencyList(store.currentTab.data, settings: store.currentTab.settings))
                                workspace.showToast("Copied Python Adjacency List", kind: .success)
                            }
                            Button("Copy LeetCode 2D Array") {
                                PlatformClipboard.copy(GraphParsers.serializeToLeetCode(store.currentTab.data, settings: store.currentTab.settings))
                                workspace.showToast("Copied LeetCode 2D Array", kind: .success)
                            }
                            Button("Send Snapshot to Notebook") {
                                exportSnapshotToNotebook()
                            }
                        }
                        .font(.caption.weight(.semibold))
                    }

                    TextEditor(text: Binding(
                        get: { store.currentTab.inputText },
                        set: { store.syncFromText($0) }
                    ))
                    .font(CPHFont.mono(12))
                    .frame(height: 120)
                    .padding(6)
                    .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.border, lineWidth: 1))
                    .scrollContentBackground(.hidden)

                    HStack(spacing: 8) {
                        Toggle("Directed", isOn: Binding(
                            get: { store.currentTab.settings.isDirected },
                            set: { dir in
                                var t = store.currentTab
                                t.settings.isDirected = dir
                                t.data.edges = t.data.edges.map { var e = $0; e.directed = dir; return e }
                                store.currentTab = t
                                store.clearAlgorithm()
                            }
                        ))
                        .toggleStyle(.button)
                        .controlSize(.small)

                        Toggle("Weighted", isOn: Binding(
                            get: { store.currentTab.settings.isWeighted },
                            set: { w in
                                var t = store.currentTab
                                t.settings.isWeighted = w
                                store.currentTab = t
                            }
                        ))
                        .toggleStyle(.button)
                        .controlSize(.small)

                        Toggle("N M", isOn: Binding(
                            get: { store.currentTab.settings.hasHeader },
                            set: { h in
                                var t = store.currentTab
                                t.settings.hasHeader = h
                                store.currentTab = t
                                store.syncFromText(t.inputText)
                            }
                        ))
                        .toggleStyle(.button)
                        .controlSize(.small)
                    }
                }

                Divider().overlay(palette.border)

                // Layouts & Generators
                VStack(alignment: .leading, spacing: 8) {
                    Text("LAYOUT")
                        .font(CPHFont.mono(11, weight: .bold))
                        .foregroundStyle(palette.textMuted)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 84))], spacing: 6) {
                        ForEach(GraphLayoutMode.allCases) { mode in
                            Button(mode.displayName) {
                                store.applyLayout(mode)
                            }
                            .buttonStyle(.bordered)
                            .tint(store.currentTab.settings.layout == mode ? palette.accent : palette.textSecondary)
                            .controlSize(.small)
                        }
                    }

                    HStack {
                        Text("GENERATOR")
                            .font(CPHFont.mono(11, weight: .bold))
                            .foregroundStyle(palette.textMuted)
                        Spacer()
                        Stepper("N=\(nodeCountGen)", value: $nodeCountGen, in: 2...20)
                            .font(CPHFont.mono(11))
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96))], spacing: 6) {
                        ForEach(GraphGeneratorKind.allCases) { gen in
                            Button(gen.displayName) {
                                store.generate(gen, n: nodeCountGen)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                }

                Divider().overlay(palette.border)

                // 17 Algorithm Tracers
                VStack(alignment: .leading, spacing: 8) {
                    Text("ALGORITHMS (17)")
                        .font(CPHFont.mono(11, weight: .bold))
                        .foregroundStyle(palette.textMuted)

                    Picker("Algorithm", selection: $store.selectedAlgorithm) {
                        ForEach(GraphAlgorithmKind.allCases) { algo in
                            Text(algo.displayName).tag(algo)
                        }
                    }
                    .pickerStyle(.menu)

                    if store.selectedAlgorithm.needsStartNode && !store.currentTab.data.nodes.isEmpty {
                        Picker("Start / Root", selection: Binding(
                            get: { store.algorithmStartNodeID ?? store.currentTab.data.nodes.first?.id ?? "" },
                            set: { store.algorithmStartNodeID = $0 }
                        )) {
                            ForEach(store.currentTab.data.nodes) { n in
                                Text("Node \(n.label)").tag(n.id)
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    HStack(spacing: 8) {
                        Button {
                            store.runSelectedAlgorithm()
                        } label: {
                            Label("Run Trace", systemImage: "play.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)

                        if !store.algorithmSteps.isEmpty {
                            Button("Clear") { store.clearAlgorithm() }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                        }
                    }
                }
            }
            .padding(12)
        }
        .background(palette.sidebarBackground)
    }

    // MARK: - Canvas Edit Bar & Stage

    private var canvasEditBar: some View {
        HStack(spacing: 6) {
            if isCompactWidth || !workspace.isSidebarVisible {
                Button {
                    if isCompactWidth { isInspectorSheetPresented = true } else { workspace.isSidebarVisible = true }
                } label: {
                    Image(systemName: "sidebar.left")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            toolButton(.select, icon: "cursorarrow", title: "Select (V)")
            toolButton(.lasso, icon: "lasso", title: "Lasso (L)")
            toolButton(.addNode, icon: "plus.circle", title: "Node (N)")
            toolButton(.addEdge, icon: "line.diagonal.arrow", title: "Edge (E)")

            Divider().frame(height: 16)

            Button {
                ink.selectTool(.fountainPen)
            } label: {
                Image(systemName: "pencil.tip")
            }
            .buttonStyle(.borderless)
            .help("Pen / Pencil")

            Button {
                ink.selectTool(.lasso)
            } label: {
                Image(systemName: "lasso")
            }
            .buttonStyle(.borderless)
            .help("Ink Lasso")

            Button {
                ink.selectTool(.laser)
            } label: {
                Image(systemName: "laser.burst")
                    .foregroundStyle(Color(hex: "#F43F5E"))
            }
            .buttonStyle(.borderless)
            .help("Laser Pointer")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
    }

    private func toolButton(_ tool: GraphCanvasTool, icon: String, title: String) -> some View {
        let active = store.activeCanvasTool == tool
        return Button {
            store.activeCanvasTool = tool
        } label: {
            Image(systemName: icon)
                .font(.caption.weight(.semibold))
                .frame(width: 28, height: 24)
        }
        .buttonStyle(.plain)
        .background(RoundedRectangle(cornerRadius: 6).fill(active ? palette.accent : Color.clear))
        .foregroundStyle(active ? Color.white : palette.textSecondary)
        .help(title)
    }

    private var graphCanvasStage: some View {
        GeometryReader { geo in
            ZStack {
                graphDrawingLayer(in: geo.size)
                    .gesture(canvasGesture(in: geo.size))
                    .gesture(
                        MagnifyGesture()
                            .onChanged { val in
                                if basePinchZoom == nil { basePinchZoom = viewportTransform.zoom }
                                viewportTransform.zoom = min(3.5, max(0.35, (basePinchZoom ?? 1.0) * val.magnification))
                            }
                            .onEnded { _ in basePinchZoom = nil }
                    )

                // Draggable Sticky Notes
                ForEach(store.currentTab.notes) { note in
                    graphNoteCard(note)
                }

                // World-Space Pen / Pencil / Highlighter / Tape / 120Hz Laser Overlay
                WorldInkOverlayView(
                    ink: ink,
                    scope: inkScope,
                    theme: workspace.themeMode,
                    transform: viewportTransform
                )
            }
            .onAppear {
                if !hasCenteredOnce {
                    viewportTransform.pan = CGSize(width: geo.size.width * 0.5, height: geo.size.height * 0.5)
                    hasCenteredOnce = true
                }
            }
        }
    }

    private func graphDrawingLayer(in size: CGSize) -> some View {
        let step = store.currentAlgoStep
        let tab = store.currentTab

        return Canvas { context, canvasSize in
            // Subtle dot grid
            let gridStep: CGFloat = 32 * viewportTransform.zoom
            if gridStep >= 12 {
                let offX = viewportTransform.pan.width.truncatingRemainder(dividingBy: gridStep)
                let offY = viewportTransform.pan.height.truncatingRemainder(dividingBy: gridStep)
                var x = offX
                while x < canvasSize.width {
                    var y = offY
                    while y < canvasSize.height {
                        context.fill(Path(ellipseIn: CGRect(x: x - 0.8, y: y - 0.8, width: 1.6, height: 1.6)), with: .color(palette.gridLineMinor))
                        y += gridStep
                    }
                    x += gridStep
                }
            }

            let nodeDict = Dictionary(uniqueKeysWithValues: tab.data.nodes.map { ($0.id, $0) })

            // Edges
            for edge in tab.data.edges {
                guard let src = nodeDict[edge.source], let dst = nodeDict[edge.target] else { continue }
                let p1 = viewportTransform.worldToScreen(CGPoint(x: src.x, y: src.y))
                let p2 = viewportTransform.worldToScreen(CGPoint(x: dst.x, y: dst.y))

                let hl = step?.highlightedEdges.first(where: { $0.edgeId == edge.id })
                let edgeColor = Color(hex: hl?.colorHex ?? (store.selectedEdgeID == edge.id ? "#38BDF8" : edge.colorHex))
                let lineW: CGFloat = (hl != nil || store.selectedEdgeID == edge.id) ? 3.2 : 2.0

                if src.id == dst.id {
                    // Self-loop arc
                    let r: CGFloat = 22 * viewportTransform.zoom
                    let loopRect = CGRect(x: p1.x - r, y: p1.y - r * 2.1, width: r * 2, height: r * 2)
                    context.stroke(Path(ellipseIn: loopRect), with: .color(edgeColor), lineWidth: lineW)
                } else {
                    let dx = p2.x - p1.x
                    let dy = p2.y - p1.y
                    let len = max(1, hypot(dx, dy))
                    let nx = -dy / len
                    let ny = dx / len

                    let curveOffset: CGFloat = {
                        guard edge.parallelTotal > 1 else { return 0 }
                        let centered = CGFloat(edge.parallelIndex) - CGFloat(edge.parallelTotal - 1) * 0.5
                        return centered * 26.0 * viewportTransform.zoom
                    }()

                    let mid = CGPoint(x: (p1.x + p2.x) * 0.5 + nx * curveOffset, y: (p1.y + p2.y) * 0.5 + ny * curveOffset)
                    var path = Path()
                    path.move(to: p1)
                    path.addQuadCurve(to: p2, control: mid)
                    let style = (hl?.isDashed ?? false) || edge.style == .dashed
                        ? StrokeStyle(lineWidth: lineW, dash: [6, 4])
                        : StrokeStyle(lineWidth: lineW)
                    context.stroke(path, with: .color(edgeColor), style: style)

                    if edge.directed {
                        drawArrowhead(in: &context, from: mid, to: p2, nodeRadius: 20 * viewportTransform.zoom, color: edgeColor)
                    }

                    if tab.settings.isWeighted, let w = edge.weight, !w.isEmpty {
                        let badgePos = CGPoint(x: (p1.x + 2 * mid.x + p2.x) * 0.25, y: (p1.y + 2 * mid.y + p2.y) * 0.25)
                        let pill = CGRect(x: badgePos.x - 14, y: badgePos.y - 10, width: 28, height: 20)
                        context.fill(Path(roundedRect: pill, cornerRadius: 5), with: .color(palette.surface))
                        context.stroke(Path(roundedRect: pill, cornerRadius: 5), with: .color(edgeColor), lineWidth: 1)
                        context.draw(Text(w).font(CPHFont.mono(10, weight: .bold)).foregroundStyle(palette.textPrimary), at: badgePos)
                    }
                }
            }

            // Draft edge drag preview
            if let sid = edgeDraftSourceID, let src = nodeDict[sid], let target = edgeDraftTargetScreen {
                let p1 = viewportTransform.worldToScreen(CGPoint(x: src.x, y: src.y))
                var line = Path()
                line.move(to: p1)
                line.addLine(to: target)
                context.stroke(line, with: .color(palette.accent), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
            }

            // Nodes
            let r = 20 * viewportTransform.zoom
            for node in tab.data.nodes {
                let center = viewportTransform.worldToScreen(CGPoint(x: node.x, y: node.y))
                let isActive = step?.activeNodes.contains(node.id) ?? false
                let isVisited = step?.visitedNodes.contains(node.id) ?? false
                let isFrontier = step?.frontierNodes.contains(node.id) ?? false
                let isSelected = store.selectedNodeIDs.contains(node.id)

                let fillHex: String = step?.nodeColors[node.id]
                    ?? (isActive ? "#F59E0B" : (isVisited ? "#10B981" : (isFrontier ? "#8B5CF6" : node.colorHex)))

                let circle = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
                context.fill(circle, with: .color(Color(hex: fillHex)))
                context.stroke(
                    circle,
                    with: .color(isSelected || isActive ? Color.white : palette.border),
                    lineWidth: isSelected || isActive ? 3.0 : 1.5
                )

                context.draw(
                    Text(node.label).font(CPHFont.mono(max(10, 13 * viewportTransform.zoom), weight: .bold)).foregroundStyle(Color.white),
                    at: center
                )

                if let ann = step?.nodeAnnotations[node.id] ?? node.weight {
                    let badgeY = center.y - r - 12
                    context.draw(
                        Text(ann).font(CPHFont.mono(10, weight: .bold)).foregroundStyle(Color(hex: "#FBBF24")),
                        at: CGPoint(x: center.x, y: badgeY)
                    )
                }
            }

            // Draft Lasso
            if draftLassoScreen.count >= 2 {
                var p = Path()
                p.addLines(draftLassoScreen)
                p.closeSubpath()
                context.fill(p, with: .color(palette.accent.opacity(0.12)))
                context.stroke(p, with: .color(palette.accent), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            }
        }
    }

    private func drawArrowhead(in context: inout GraphicsContext, from: CGPoint, to: CGPoint, nodeRadius: CGFloat, color: Color) {
        let angle = atan2(to.y - from.y, to.x - from.x)
        let tip = CGPoint(x: to.x - cos(angle) * nodeRadius, y: to.y - sin(angle) * nodeRadius)
        let arrowLen: CGFloat = 11
        let a1 = angle + CGFloat.pi * 0.84
        let a2 = angle - CGFloat.pi * 0.84
        var p = Path()
        p.move(to: tip)
        p.addLine(to: CGPoint(x: tip.x + cos(a1) * arrowLen, y: tip.y + sin(a1) * arrowLen))
        p.addLine(to: CGPoint(x: tip.x + cos(a2) * arrowLen, y: tip.y + sin(a2) * arrowLen))
        p.closeSubpath()
        context.fill(p, with: .color(color))
    }

    private func canvasGesture(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { val in
                let loc = val.location
                let start = val.startLocation
                let isClickStart = lastPanDrag == .zero && draggingNodeID == nil && edgeDraftSourceID == nil && draftLassoScreen.isEmpty

                if isClickStart {
                    switch store.activeCanvasTool {
                    case .select:
                        if let nid = hitTestNode(at: start) {
                            draggingNodeID = nid
                            store.selectedNodeIDs = [nid]
                        } else {
                            lastPanDrag = val.translation
                        }
                    case .addEdge:
                        if let nid = hitTestNode(at: start) {
                            edgeDraftSourceID = nid
                            edgeDraftTargetScreen = loc
                        }
                    case .lasso:
                        draftLassoScreen = [start]
                    case .addNode:
                        break
                    }
                } else {
                    if let nid = draggingNodeID {
                        let w = viewportTransform.screenToWorld(loc)
                        var t = store.currentTab
                        if let idx = t.data.nodes.firstIndex(where: { $0.id == nid }) {
                            t.data.nodes[idx].x = Double(w.x)
                            t.data.nodes[idx].y = Double(w.y)
                            store.currentTab = t
                        }
                    } else if edgeDraftSourceID != nil {
                        edgeDraftTargetScreen = loc
                    } else if store.activeCanvasTool == .lasso {
                        draftLassoScreen.append(loc)
                    } else {
                        let dx = val.translation.width - lastPanDrag.width
                        let dy = val.translation.height - lastPanDrag.height
                        lastPanDrag = val.translation
                        viewportTransform.pan.width += dx
                        viewportTransform.pan.height += dy
                    }
                }
            }
            .onEnded { val in
                let dist = hypot(val.translation.width, val.translation.height)
                if dist < 5 && store.activeCanvasTool == .select, let nid = hitTestNode(at: val.location) {
                    if store.selectedNodeIDs == [nid] {
                        inspectorNodeID = nid
                    } else {
                        store.selectedNodeIDs = [nid]
                    }
                } else if dist < 5 && store.activeCanvasTool == .addNode {
                    let w = viewportTransform.screenToWorld(val.location)
                    var t = store.currentTab
                    let nextNum = (t.data.nodes.compactMap { Int($0.label) }.max() ?? (t.settings.isZeroIndexed ? -1 : 0)) + 1
                    let lbl = String(nextNum)
                    t.data.nodes.append(GraphNode(id: lbl, label: lbl, index: nextNum, x: Double(w.x), y: Double(w.y)))
                    store.currentTab = t
                    store.syncTextFromCanvas()
                } else if let src = edgeDraftSourceID, let dst = hitTestNode(at: val.location) {
                    var t = store.currentTab
                    t.data.edges.append(GraphEdge(source: src, target: dst, directed: t.settings.isDirected))
                    t.data.edges = GraphParsers.annotateParallelEdges(t.data.edges, directed: t.settings.isDirected)
                    store.currentTab = t
                    store.syncTextFromCanvas()
                } else if store.activeCanvasTool == .lasso, draftLassoScreen.count >= 3 {
                    let worldPoly = draftLassoScreen.map { viewportTransform.screenToWorld($0) }
                    store.selectedNodeIDs = Set(store.currentTab.data.nodes.filter {
                        InkGeometry.pointInPolygon(CGPoint(x: $0.x, y: $0.y), polygon: worldPoly)
                    }.map(\.id))
                }

                lastPanDrag = .zero
                draggingNodeID = nil
                edgeDraftSourceID = nil
                edgeDraftTargetScreen = nil
                draftLassoScreen = []
            }
    }

    private func hitTestNode(at screenPt: CGPoint) -> String? {
        let r = 24 * viewportTransform.zoom
        for node in store.currentTab.data.nodes.reversed() {
            let s = viewportTransform.worldToScreen(CGPoint(x: node.x, y: node.y))
            if hypot(screenPt.x - s.x, screenPt.y - s.y) <= r {
                return node.id
            }
        }
        return nil
    }

    private func graphNoteCard(_ note: GraphCanvasNote) -> some View {
        let pos = viewportTransform.worldToScreen(CGPoint(x: note.x, y: note.y))
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(note.title)
                    .font(CPHFont.mono(11, weight: .bold))
                    .foregroundStyle(Color(hex: note.colorHex))
                Spacer()
                Button {
                    var t = store.currentTab
                    t.notes.removeAll { $0.id == note.id }
                    store.currentTab = t
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption2)
                }
                .buttonStyle(.plain)
            }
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
            .frame(height: 68)
            .scrollContentBackground(.hidden)
        }
        .padding(8)
        .frame(width: CGFloat(note.width))
        .background(palette.surface.opacity(0.94), in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: note.colorHex).opacity(0.6), lineWidth: 1))
        .position(pos)
    }

    // MARK: - Algorithm Player & Bottom Pills

    private var algorithmPlayerCard: some View {
        let step = store.currentAlgoStep
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Circle().fill(Color(hex: "#10B981")).frame(width: 8, height: 8)
                Text(step?.title ?? "")
                    .font(.subheadline.weight(.bold))
                    .lineLimit(1)
                Spacer()
                Text("Step \(store.currentStepIndex + 1)/\(store.algorithmSteps.count)")
                    .font(CPHFont.mono(11, weight: .semibold))
                Picker("Speed", selection: $store.playbackInterval) {
                    Text("0.3s").tag(0.3)
                    Text("0.8s").tag(0.8)
                    Text("1.5s").tag(1.5)
                }
                .pickerStyle(.menu)
                .frame(width: 82)
                Button { store.clearAlgorithm() } label: { Image(systemName: "xmark") }
                    .buttonStyle(.borderless)
            }
            if let desc = step?.description {
                Text(desc)
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
            }
            if let ds = step?.dataStructureView {
                HStack(spacing: 6) {
                    Text("\(ds.name):")
                        .font(CPHFont.mono(11, weight: .bold))
                        .foregroundStyle(palette.accent)
                    Text(ds.items.isEmpty ? "Empty" : ds.items.joined(separator: ", "))
                        .font(CPHFont.mono(11))
                        .lineLimit(1)
                }
            }
            HStack(spacing: 10) {
                Button {
                    store.isPlayingAlgorithm = false
                    store.currentStepIndex = 0
                } label: { Image(systemName: "arrow.counterclockwise") }
                Button {
                    store.isPlayingAlgorithm = false
                    if store.currentStepIndex > 0 { store.currentStepIndex -= 1 }
                } label: { Image(systemName: "backward.frame.fill") }
                Button {
                    store.isPlayingAlgorithm.toggle()
                } label: {
                    Image(systemName: store.isPlayingAlgorithm ? "pause.fill" : "play.fill")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                Button {
                    store.isPlayingAlgorithm = false
                    if store.currentStepIndex + 1 < store.algorithmSteps.count { store.currentStepIndex += 1 }
                } label: { Image(systemName: "forward.frame.fill") }

                Slider(
                    value: Binding(
                        get: { Double(store.currentStepIndex) },
                        set: { store.currentStepIndex = Int($0.rounded()) }
                    ),
                    in: 0...Double(max(1, store.algorithmSteps.count - 1)),
                    step: 1
                )
            }
        }
        .padding(12)
        .frame(maxWidth: 680)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(palette.border, lineWidth: 1))
    }

    private var statsPill: some View {
        let s = store.currentStats
        return HStack(spacing: 8) {
            Text("V:\(s.nodeCount) E:\(s.edgeCount)")
            Text("CC:\(s.componentCount)")
            if s.isTree { badge("Tree", "#10B981") }
            if s.isDAG { badge("DAG", "#3B82F6") }
            if s.isBipartite { badge("Bipartite", "#8B5CF6") }
        }
        .font(CPHFont.mono(11, weight: .medium))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
    }

    private func badge(_ text: String, _ hex: String) -> some View {
        Text(text)
            .font(CPHFont.mono(10, weight: .bold))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color(hex: hex).opacity(0.22), in: Capsule())
            .foregroundStyle(Color(hex: hex))
    }

    private var viewControlCluster: some View {
        HStack(spacing: 6) {
            Button { viewportTransform.zoom = max(0.35, viewportTransform.zoom - 0.15) } label: { Image(systemName: "minus") }
            Button { viewportTransform.zoom = min(3.5, viewportTransform.zoom + 0.15) } label: { Image(systemName: "plus") }
            Button("Fit") {
                store.applyLayout(store.currentTab.settings.layout)
                viewportTransform.zoom = 1.0
            }
            .font(CPHFont.mono(11, weight: .semibold))
        }
        .buttonStyle(.borderless)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
    }

    private func nodeEditSheet(_ node: GraphNode) -> some View {
        let labelBinding = Binding<String>(
            get: { node.label },
            set: { newLabel in
                var t = store.currentTab
                if let idx = t.data.nodes.firstIndex(where: { $0.id == node.id }) {
                    t.data.nodes[idx].label = newLabel
                    store.currentTab = t
                    store.syncTextFromCanvas()
                }
            }
        )
        let weightBinding = Binding<String>(
            get: { node.weight ?? "" },
            set: { newW in
                var t = store.currentTab
                if let idx = t.data.nodes.firstIndex(where: { $0.id == node.id }) {
                    t.data.nodes[idx].weight = newW.isEmpty ? nil : newW
                    store.currentTab = t
                    store.syncTextFromCanvas()
                }
            }
        )
        return VStack(alignment: .leading, spacing: 14) {
            Text("Edit Node \(node.label)")
                .font(.headline)
            TextField("Label", text: labelBinding)
                .textFieldStyle(.roundedBorder)
            TextField("Node Weight (optional)", text: weightBinding)
                .textFieldStyle(.roundedBorder)
            HStack(spacing: 8) {
                ForEach(["#3B82F6", "#10B981", "#F59E0B", "#F43F5E", "#8B5CF6", "#06B6D4"], id: \.self) { hex in
                    Button {
                        var t = store.currentTab
                        if let idx = t.data.nodes.firstIndex(where: { $0.id == node.id }) {
                            t.data.nodes[idx].colorHex = hex
                            store.currentTab = t
                        }
                    } label: {
                        Circle().fill(Color(hex: hex)).frame(width: 24, height: 24)
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack {
                Button("Delete Node", role: .destructive) {
                    var t = store.currentTab
                    t.data.nodes.removeAll { $0.id == node.id }
                    t.data.edges.removeAll { $0.source == node.id || $0.target == node.id }
                    store.currentTab = t
                    store.syncTextFromCanvas()
                    inspectorNodeID = nil
                }
                Spacer()
                Button("Done") { inspectorNodeID = nil }
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .frame(width: 320)
    }

    @MainActor
    private func exportSnapshotToNotebook() {
        let saved = viewportTransform
        viewportTransform = CanvasViewportTransform(pan: CGSize(width: 320, height: 210), zoom: 0.9)
        let png = SnapshotExporter.renderPNG(
            view: graphDrawingLayer(in: CGSize(width: 640, height: 420)).frame(width: 640, height: 420).background(palette.canvasBackground)
        )
        viewportTransform = saved
        workspace.pendingSnapshot = VisualizerSnapshotPayload(
            sourceModule: .graph,
            title: store.currentTab.name,
            summary: "\(store.currentStats.nodeCount) nodes, \(store.currentStats.edgeCount) edges",
            pngData: png
        )
        workspace.activeModule = .notebooks
    }
}
