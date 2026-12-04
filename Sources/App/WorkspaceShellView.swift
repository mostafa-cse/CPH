import SwiftUI

public struct WorkspaceShellView: View {
    @Bindable public var workspace: AppWorkspaceState
    @Bindable public var ink: InkController
    @Bindable public var notebookStore: NotebookStore
    @Bindable public var graphStore: GraphEditorStore
    @Bindable public var matrixStore: MatrixStore
    @Bindable public var pointsStore: GeometryStore
    @Bindable public var chessStore: ChessStore

    @Environment(\.horizontalSizeClass) private var sizeClass
    @Namespace private var topBarNamespace
    @State private var isCompactLibrarySheetPresented = false
    @State private var containerWidth: CGFloat = 1100
    @State private var isSidebarToggleHovered = false
    @State private var isThemeButtonHovered = false
    @State private var isFullDisplayHovered = false

    public init(
        workspace: AppWorkspaceState,
        ink: InkController,
        notebookStore: NotebookStore,
        graphStore: GraphEditorStore,
        matrixStore: MatrixStore,
        pointsStore: GeometryStore,
        chessStore: ChessStore
    ) {
        self.workspace = workspace
        self.ink = ink
        self.notebookStore = notebookStore
        self.graphStore = graphStore
        self.matrixStore = matrixStore
        self.pointsStore = pointsStore
        self.chessStore = chessStore
    }

    private var palette: CPHPalette { workspace.palette }
    private var isCompactWidth: Bool { sizeClass == .compact || containerWidth < 740 }
    private var isDrawerLibraryWidth: Bool { sizeClass == .compact || containerWidth < 900 }
    private var isMediumWidth: Bool { containerWidth < 1020 }
    private var isTwoRowTopBar: Bool {
        let needsIndexingPill = workspace.activeModule != .notebooks && workspace.activeModule != .graph
        let threshold: CGFloat = needsIndexingPill ? 1200 : 1090
        return sizeClass == .compact || containerWidth < threshold
    }

    private var activeInkScope: String {
        switch workspace.activeModule {
        case .notebooks: return notebookStore.currentPage?.scopeKey ?? "nb_default"
        case .graph: return "graph:\(graphStore.currentTab.id.uuidString)"
        case .matrix: return "matrix_canvas"
        case .points: return "points_canvas"
        case .chess: return "chess_canvas"
        }
    }

    public var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                if !workspace.isFullDisplayMode {
                    topNavigationBar
                    Divider().overlay(palette.border)
                }

                ZStack {
                    activeModuleView
                    if workspace.isFullDisplayMode {
                        fullDisplayCornerHUD
                    }
                    toastBanner
                }
            }
            .onAppear { containerWidth = geo.size.width }
            .onChange(of: geo.size.width) { _, newW in containerWidth = newW }
        }
        .background(palette.canvasBackground)
        .foregroundStyle(palette.textPrimary)
        .preferredColorScheme(workspace.themeMode.isDark ? .dark : .light)
        .ignoresSafeArea(workspace.isFullDisplayMode ? .all : [])
        #if os(iOS)
        .statusBarHidden(workspace.isFullDisplayMode)
        .persistentSystemOverlays(workspace.isFullDisplayMode ? .hidden : .automatic)
        #endif
        .sheet(isPresented: $workspace.isShortcutsHelpPresented) {
            shortcutsSheet
        }
        .sheet(isPresented: $isCompactLibrarySheetPresented) {
            NavigationStack {
                NotebookLibraryView(
                    store: notebookStore,
                    workspace: workspace,
                    ink: ink,
                    onSelectNotebook: { isCompactLibrarySheetPresented = false }
                )
                .navigationTitle("Notebooks")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { isCompactLibrarySheetPresented = false }
                    }
                }
            }
        }
        .onKeyPress(.escape) {
            if ink.activeTool != .none {
                ink.activeTool = .none
                return .handled
            }
            if workspace.isFullDisplayMode {
                withAnimation(.snappy(duration: 0.22)) {
                    workspace.toggleFullDisplayMode()
                }
                return .handled
            }
            return .ignored
        }
    }

    // MARK: - Top Navigation Header (Signature CPH Studio Command Deck)

    private var topNavigationBar: some View {
        let isDark = workspace.themeMode.isDark
        let showIndexing = workspace.activeModule != .notebooks && workspace.activeModule != .graph

        return VStack(spacing: isTwoRowTopBar ? 6 : 0) {
            HStack(spacing: isCompactWidth ? 6 : 10) {
                topBarBrandCapsule

                if isTwoRowTopBar {
                    Spacer(minLength: 4)
                    topBarModuleDock
                    Spacer(minLength: 4)
                } else {
                    topBarModuleDock
                    Spacer(minLength: 6)
                    topBarNotefulToolPill
                }

                topBarThemeButton

                if !isTwoRowTopBar && showIndexing {
                    topBarIndexingCapsule
                }

                topBarWindowUtilityCapsule
            }

            if isTwoRowTopBar {
                HStack(spacing: 8) {
                    Spacer(minLength: 0)
                    topBarNotefulToolPill
                    if showIndexing && containerWidth >= 560 {
                        topBarIndexingCapsule
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(.horizontal, isCompactWidth ? 8 : 12)
        .padding(.vertical, 7)
        .background(
            LinearGradient(
                colors: [
                    palette.surfaceElevated.opacity(isDark ? 0.55 : 0.35),
                    palette.surface
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.white.opacity(isDark ? 0.05 : 0.7))
                .frame(height: 0.5)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(palette.border.opacity(0.9))
                .frame(height: 0.85)
        }
    }

    private var topBarBrandCapsule: some View {
        let isDark = workspace.themeMode.isDark
        let sepColor = palette.border.opacity(0.85)

        return HStack(spacing: 0) {
            Button {
                if isDrawerLibraryWidth && workspace.activeModule == .notebooks {
                    isCompactLibrarySheetPresented = true
                } else {
                    withAnimation(.snappy(duration: 0.22)) {
                        workspace.isSidebarVisible.toggle()
                    }
                }
            } label: {
                Image(systemName: "sidebar.leading")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(workspace.isSidebarVisible ? palette.accent : palette.textSecondary)
                    .frame(width: 30, height: 28)
                    .background(
                        Circle().fill(
                            isSidebarToggleHovered
                                ? (isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
                                : Color.clear
                        )
                    )
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                withAnimation(.easeOut(duration: 0.12)) { isSidebarToggleHovered = hovering }
            }
            .help("Toggle Sidebar (⌘B)")

            if !isCompactWidth {
                Rectangle()
                    .fill(sepColor)
                    .frame(width: 1, height: 14)
                    .padding(.horizontal, 4)

                HStack(spacing: 6) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(palette.accent.opacity(isDark ? 0.18 : 0.14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .stroke(palette.accent.opacity(0.5), lineWidth: 0.85)
                            )
                            .frame(width: 20, height: 20)
                        Image(systemName: "point.3.connected.trianglepath.dotted")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(palette.accent)
                    }

                    Text("CPH")
                        .font(CPHFont.mono(12.5, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .padding(.leading, 2)
                .padding(.trailing, 8)
            }
        }
        .padding(.leading, 3)
        .padding(.trailing, isCompactWidth ? 3 : 0)
        .frame(height: 34)
        .fixedSize(horizontal: true, vertical: false)
        .modifier(ProStudioCapsuleModifier(theme: workspace.themeMode, elevated: false))
    }

    private var topBarIndexingCapsule: some View {
        HStack(spacing: 2) {
            topBarIndexPill("0-idx", active: workspace.indexingMode == .zero) {
                workspace.indexingMode = .zero
            }
            topBarIndexPill("1-idx", active: workspace.indexingMode == .one) {
                workspace.indexingMode = .one
            }
            topBarIndexPill("Rev", active: workspace.isReversedIndexing) {
                workspace.isReversedIndexing.toggle()
            }
        }
        .padding(.horizontal, 3)
        .frame(height: 34)
        .fixedSize(horizontal: true, vertical: false)
        .modifier(ProStudioCapsuleModifier(theme: workspace.themeMode, elevated: false))
    }

    private var topBarWindowUtilityCapsule: some View {
        let isDark = workspace.themeMode.isDark
        let sepColor = palette.border.opacity(0.85)

        return HStack(spacing: 0) {
            Button {
                withAnimation(.snappy(duration: 0.22)) {
                    workspace.toggleFullDisplayMode()
                }
            } label: {
                Image(systemName: workspace.isFullDisplayMode ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(workspace.isFullDisplayMode ? palette.accent : (isFullDisplayHovered ? palette.textPrimary : palette.textSecondary))
                    .frame(width: 30, height: 28)
                    .background(
                        Circle().fill(
                            isFullDisplayHovered
                                ? (isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
                                : Color.clear
                        )
                    )
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                withAnimation(.easeOut(duration: 0.12)) { isFullDisplayHovered = hovering }
            }
            .help("Full Display Mode (⌘⇧F)")

            Rectangle()
                .fill(sepColor)
                .frame(width: 1, height: 14)
                .padding(.horizontal, 2)

            Menu {
                Picker("Theme", selection: $workspace.themeMode) {
                    ForEach(CPHThemeMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                Divider()
                Button("Full Display Mode") {
                    withAnimation(.snappy(duration: 0.22)) {
                        workspace.toggleFullDisplayMode()
                    }
                }
                #if os(macOS)
                Button("Toggle Native Mac Full Screen") {
                    workspace.toggleMacNativeFullScreen()
                }
                #endif
                Divider()
                Button("0-idx / 1-idx") { workspace.toggleIndexingBase() }
                Button("Toggle Reversed Indices") { workspace.isReversedIndexing.toggle() }
                #if os(iOS)
                Divider()
                Toggle("Apple Pencil Only (Finger Pans)", isOn: $ink.pencilOnlyDraws)
                #endif
                Divider()
                Button("Keyboard Shortcuts") { workspace.isShortcutsHelpPresented = true }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(palette.textSecondary)
                    .frame(width: 30, height: 28)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Workspace Options & Shortcuts")
        }
        .padding(.horizontal, 3)
        .frame(height: 34)
        .fixedSize(horizontal: true, vertical: false)
        .modifier(ProStudioCapsuleModifier(theme: workspace.themeMode, elevated: false))
    }

    private var topBarModuleDock: some View {
        let dockRow = HStack(spacing: 2) {
            ForEach(CPHModule.allCases) { mod in
                TopBarModuleTab(
                    module: mod,
                    isSelected: workspace.activeModule == mod,
                    compact: isCompactWidth,
                    theme: workspace.themeMode,
                    namespace: topBarNamespace
                ) {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.82)) {
                        workspace.activeModule = mod
                    }
                }
            }
        }
        .padding(.horizontal, 3)
        .frame(height: 34)

        return ViewThatFits(in: .horizontal) {
            dockRow
                .fixedSize(horizontal: true, vertical: false)
                .modifier(ProStudioCapsuleModifier(theme: workspace.themeMode, elevated: false))
            ScrollView(.horizontal, showsIndicators: false) {
                dockRow
            }
            .modifier(ProStudioCapsuleModifier(theme: workspace.themeMode, elevated: false))
        }
    }

    private func topBarIndexPill(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(CPHFont.mono(10.5, weight: .semibold))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 8)
                .frame(height: 26)
                .background(
                    Capsule().fill(active ? palette.accent : Color.clear)
                )
                .foregroundStyle(active ? palette.accentInk : palette.textSecondary)
        }
        .buttonStyle(.plain)
    }

    private var topBarNotefulToolPill: some View {
        let scope = activeInkScope
        let sepColor = workspace.themeMode.isDark ? Color.white.opacity(0.11) : palette.border.opacity(0.8)

        let pillContent = HStack(spacing: 2) {
            // Group 1: Smart History (Undo / Redo — handles Ink + Graph + Matrix edits seamlessly)
            let canUndoAny = ink.canUndo(scope: scope)
                || (workspace.activeModule == .graph && graphStore.canUndo)
                || (workspace.activeModule == .matrix && matrixStore.canUndo)
                || (workspace.activeModule == .points && pointsStore.canUndo)
            let canRedoAny = ink.canRedo(scope: scope)
                || (workspace.activeModule == .graph && graphStore.canRedo)
                || (workspace.activeModule == .matrix && matrixStore.canRedo)
                || (workspace.activeModule == .points && pointsStore.canRedo)

            Button {
                if ink.canUndo(scope: scope) {
                    ink.undo(scope: scope)
                } else if workspace.activeModule == .graph && graphStore.canUndo {
                    graphStore.undo()
                } else if workspace.activeModule == .matrix && matrixStore.canUndo {
                    matrixStore.undo()
                } else if workspace.activeModule == .points && pointsStore.canUndo {
                    pointsStore.undo()
                }
            } label: {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 12, weight: .semibold))
                    .frame(width: 26, height: 26)
                    .foregroundStyle(canUndoAny ? palette.textPrimary : palette.textMuted.opacity(0.38))
            }
            .buttonStyle(.plain)
            .disabled(!canUndoAny)
            .help("Undo (⌥⌘Z)")

            Button {
                if ink.canRedo(scope: scope) {
                    ink.redo(scope: scope)
                } else if workspace.activeModule == .graph && graphStore.canRedo {
                    graphStore.redo()
                } else if workspace.activeModule == .matrix && matrixStore.canRedo {
                    matrixStore.redo()
                } else if workspace.activeModule == .points && pointsStore.canRedo {
                    pointsStore.redo()
                }
            } label: {
                Image(systemName: "arrow.uturn.forward")
                    .font(.system(size: 12, weight: .semibold))
                    .frame(width: 26, height: 26)
                    .foregroundStyle(canRedoAny ? palette.textPrimary : palette.textMuted.opacity(0.38))
            }
            .buttonStyle(.plain)
            .disabled(!canRedoAny)
            .help("Redo (⇧⌥⌘Z)")

            Rectangle().fill(sepColor).frame(width: 1, height: 15).padding(.horizontal, 4)

            // Group 2: Pointer & Drawing Instruments (Unified Single-Accent Monochrome Chrome)
            ProToolOrb(
                icon: "hand.point.up.left",
                isSelected: ink.activeTool == .none,
                accentColor: palette.accent,
                theme: workspace.themeMode,
                help: "Pan & Select (Esc)"
            ) {
                ink.activeTool = .none
                ink.clearSelection()
            }

            ProToolOrb(
                icon: "pencil.tip",
                isSelected: ink.activeTool == .fountainPen,
                accentColor: palette.accent,
                theme: workspace.themeMode,
                help: "Fountain Pen (⌘⇧P)"
            ) {
                ink.selectTool(.fountainPen)
            }

            ProToolOrb(
                icon: "pencil.line",
                isSelected: ink.activeTool == .ballpointPen,
                accentColor: palette.accent,
                theme: workspace.themeMode,
                help: "Ballpoint Pen"
            ) {
                ink.selectTool(.ballpointPen)
            }

            ProToolOrb(
                icon: "pencil",
                isSelected: ink.activeTool == .pencil,
                accentColor: palette.accent,
                theme: workspace.themeMode,
                help: "Graphite Pencil"
            ) {
                ink.selectTool(.pencil)
            }

            ProToolOrb(
                icon: "highlighter",
                isSelected: ink.activeTool == .highlighter,
                accentColor: palette.accent,
                theme: workspace.themeMode,
                help: "Highlighter"
            ) {
                ink.selectTool(.highlighter)
            }

            ProToolOrb(
                icon: "eraser",
                isSelected: ink.activeTool == .eraser,
                accentColor: palette.accent,
                theme: workspace.themeMode,
                help: "Eraser (⌘⇧E)"
            ) {
                ink.selectTool(.eraser)
            }

            Rectangle().fill(sepColor).frame(width: 1, height: 15).padding(.horizontal, 4)

            // Group 3: Selection, Active Recall & Presentation
            ProToolOrb(
                icon: "lasso",
                isSelected: ink.activeTool == .lasso,
                accentColor: palette.accent,
                theme: workspace.themeMode,
                help: "Lasso Select"
            ) {
                ink.selectTool(.lasso)
            }

            ProToolOrb(
                icon: "rectangle.dashed",
                isSelected: ink.activeTool == .tape,
                accentColor: palette.accent,
                theme: workspace.themeMode,
                help: "Active-Recall Tape"
            ) {
                ink.selectTool(.tape)
            }

            ProToolOrb(
                icon: "laser.burst",
                isSelected: ink.activeTool == .laser,
                accentColor: palette.accent,
                theme: workspace.themeMode,
                help: "Laser Pointer (⌘⇧L)"
            ) {
                ink.selectTool(.laser)
            }

            Rectangle().fill(sepColor).frame(width: 1, height: 15).padding(.horizontal, 4)

            // Group 4: Insert Text Box + iPad Pencil-Only Input Toggle
            ProToolOrb(
                icon: "textbox",
                isSelected: false,
                accentColor: palette.accent,
                theme: workspace.themeMode,
                help: "Insert Text / Code Box"
            ) {
                insertTextBoxForActiveModule()
            }

            #if os(iOS)
            ProToolOrb(
                icon: ink.pencilOnlyDraws ? "applepencil" : "hand.draw",
                isSelected: ink.pencilOnlyDraws,
                accentColor: palette.accent,
                theme: workspace.themeMode,
                help: ink.pencilOnlyDraws
                    ? "Apple Pencil Only (Finger Pans) — Tap to Draw with Finger"
                    : "Draw with Finger Enabled — Tap for Apple Pencil Only"
            ) {
                ink.pencilOnlyDraws.toggle()
                workspace.showToast(
                    ink.pencilOnlyDraws
                        ? "Apple Pencil Only: finger scrolls & zooms"
                        : "Finger Drawing Enabled (2 fingers scroll)"
                )
            }
            #endif
        }
        .padding(.horizontal, 6)
        .frame(height: 34)

        return ViewThatFits(in: .horizontal) {
            pillContent
                .fixedSize(horizontal: true, vertical: false)
                .modifier(ProStudioCapsuleModifier(theme: workspace.themeMode, elevated: false))
            ScrollView(.horizontal, showsIndicators: false) {
                pillContent
            }
            .modifier(ProStudioCapsuleModifier(theme: workspace.themeMode, elevated: false))
        }
    }

    private var topBarThemeButton: some View {
        let iconName: String = {
            switch workspace.themeMode {
            case .graphite: return "circle.lefthalf.filled"
            case .obsidian: return "moon.fill"
            case .paperLight: return "sun.max.fill"
            }
        }()
        let title = workspace.themeMode.displayName
        let isDark = workspace.themeMode.isDark

        return Button {
            withAnimation(.snappy(duration: 0.2)) {
                switch workspace.themeMode {
                case .graphite: workspace.themeMode = .obsidian
                case .obsidian: workspace.themeMode = .paperLight
                case .paperLight: workspace.themeMode = .graphite
                }
            }
        } label: {
            HStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(palette.accent.opacity(isDark ? 0.18 : 0.14))
                        .frame(width: 20, height: 20)
                    Image(systemName: iconName)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(palette.accent)
                }
                if !isCompactWidth {
                    Text(title)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(isThemeButtonHovered ? palette.textPrimary : palette.textPrimary.opacity(0.92))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            .padding(.leading, 6)
            .padding(.trailing, isCompactWidth ? 6 : 11)
            .frame(height: 34)
            .fixedSize(horizontal: true, vertical: false)
            .modifier(ProStudioCapsuleModifier(theme: workspace.themeMode, elevated: false))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) { isThemeButtonHovered = hovering }
        }
        .help("Switch Theme (Charcoal / Dark Black / Soft White)")
    }

    private func quickDrawButton(_ tool: InkToolKind, icon: String, help: String) -> some View {
        ProToolOrb(
            icon: icon,
            isSelected: ink.activeTool == tool,
            accentColor: palette.accent,
            size: 26,
            iconSize: 12,
            theme: workspace.themeMode,
            help: help
        ) {
            ink.selectTool(tool)
        }
    }

    private func insertTextBoxForActiveModule() {
        ink.activeTool = .none
        switch workspace.activeModule {
        case .notebooks:
            notebookStore.updateCurrentPage(immediateSave: true) { p in
                let newBox = NotebookTextBox(
                    layerId: p.activeLayerID,
                    x: min(p.width - 280, 96 + Double((p.textBoxes.count % 4) * 32)),
                    y: min(p.height - 140, 110 + Double((p.textBoxes.count % 4) * 32)),
                    text: "// Complexity: O(N log N)\n",
                    colorHex: "#38BDF8"
                )
                p.textBoxes.append(newBox)
            }
            workspace.showToast("Inserted text box on page")
        case .graph:
            graphStore.addFloatingText(colorHex: workspace.themeMode.isDark ? "#F0EEE9" : "#111318")
            workspace.showToast("Inserted floating text on graph")
        default:
            workspace.showToast("Switch to Notebooks or Graph to insert text boxes")
        }
    }

    // MARK: - Module Routing

    @ViewBuilder
    private var activeModuleView: some View {
        switch workspace.activeModule {
        case .notebooks:
            HStack(spacing: 0) {
                if workspace.isSidebarVisible && !isDrawerLibraryWidth {
                    NotebookLibraryView(store: notebookStore, workspace: workspace, ink: ink)
                        .frame(width: isMediumWidth ? 236 : 272)
                    Divider().overlay(palette.border)
                }
                NotebookEditorView(
                    store: notebookStore,
                    ink: ink,
                    workspace: workspace,
                    onOpenLibraryDrawer: isDrawerLibraryWidth ? { isCompactLibrarySheetPresented = true } : nil
                )
            }
        case .graph:
            GraphEditorView(store: graphStore, ink: ink, workspace: workspace)
        case .matrix:
            MatrixVisualizerView(store: matrixStore, ink: ink, workspace: workspace)
        case .points:
            GeometryCanvasView(
                store: pointsStore,
                ink: ink,
                workspace: workspace,
                variant: .points
            )
        case .chess:
            ChessVisualizerView(store: chessStore, ink: ink, workspace: workspace)
        }
    }

    private var fullDisplayCornerHUD: some View {
        let hudRow = HStack(spacing: 6) {
            Menu {
                ForEach(CPHModule.allCases) { mod in
                    Button {
                        workspace.activeModule = mod
                    } label: {
                        Label(mod.fullTitle, systemImage: mod.symbolName)
                    }
                }
            } label: {
                Label(workspace.activeModule.title, systemImage: workspace.activeModule.symbolName)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .buttonStyle(.borderless)

            Divider().frame(height: 14)

            quickDrawButton(.fountainPen, icon: "pencil.tip", help: "Fountain Pen")
            quickDrawButton(.pencil, icon: "pencil", help: "Pencil")
            quickDrawButton(.highlighter, icon: "highlighter", help: "Highlighter")
            quickDrawButton(.eraser, icon: "eraser", help: "Eraser")
            quickDrawButton(.lasso, icon: "lasso", help: "Ink Lasso")
            quickDrawButton(.tape, icon: "rectangle.dashed", help: "Tape (Reveal)")
            quickDrawButton(.laser, icon: "laser.burst", help: "Laser Pointer")

            #if os(macOS)
            Divider().frame(height: 14)
            Button {
                workspace.toggleMacNativeFullScreen()
            } label: {
                Image(systemName: "macwindow.on.rectangle")
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.borderless)
            .help("Toggle Native Mac Full Screen")
            #endif

            Divider().frame(height: 14)

            Button {
                withAnimation(.snappy(duration: 0.22)) {
                    workspace.toggleFullDisplayMode()
                }
            } label: {
                Label("Exit", systemImage: "arrow.down.right.and.arrow.up.left")
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.mini)
            .help("Exit Full Display Mode (Esc / ⌘⇧F)")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)

        return VStack {
            HStack {
                Spacer(minLength: 8)
                ViewThatFits(in: .horizontal) {
                    hudRow
                        .fixedSize(horizontal: true, vertical: false)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
                    ScrollView(.horizontal, showsIndicators: false) {
                        hudRow
                    }
                    .frame(maxWidth: max(220, containerWidth - 28))
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(palette.border, lineWidth: 1))
                }
                .padding(.top, 12)
                .padding(.trailing, 14)
            }
            Spacer()
        }
    }

    // MARK: - Toast & Shortcuts Sheet

    @ViewBuilder
    private var toastBanner: some View {
        if let toast = workspace.toast {
            VStack {
                Spacer()
                Text(toast.text)
                    .font(CPHFont.mono(12, weight: .semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(palette.accent, lineWidth: 1))
                    .padding(.bottom, 54)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            .allowsHitTesting(false)
        }
    }

    private var shortcutsSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Keyboard & Apple Pencil Shortcuts")
                    .font(.headline)
                Spacer()
                Button("Done") { workspace.isShortcutsHelpPresented = false }
                    .buttonStyle(.borderedProminent)
            }
            Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 8) {
                GridRow { Text("⌘1 – ⌘5").font(CPHFont.mono(12, weight: .bold)); Text("Switch between Notebooks, Graph, Matrix, Points & Geometry, Chess") }
                GridRow { Text("⌘⇧F").font(CPHFont.mono(12, weight: .bold)); Text("Toggle Full Display Mode (iPadOS & macOS)") }
                GridRow { Text("⌘B").font(CPHFont.mono(12, weight: .bold)); Text("Collapse / Expand Inspector Sidebar") }
                GridRow { Text("⌘I").font(CPHFont.mono(12, weight: .bold)); Text("Toggle 0-indexed / 1-indexed") }
                GridRow { Text("⌘⇧P / ⌘⇧L / ⌘⇧E").font(CPHFont.mono(12, weight: .bold)); Text("Toggle Fountain Pen / Laser Pointer / Eraser") }
                GridRow { Text("⌥⌘Z / ⇧⌥⌘Z").font(CPHFont.mono(12, weight: .bold)); Text("Undo / Redo Ink") }
                GridRow { Text("Esc").font(CPHFont.mono(12, weight: .bold)); Text("Exit active Pen / Pencil / Laser tool or Full Display") }
                GridRow { Text("Pencil 2x Tap").font(CPHFont.mono(12, weight: .bold)); Text("Toggle Pen ↔ Eraser (iPadOS)") }
                GridRow { Text("Hold at Stroke End").font(CPHFont.mono(12, weight: .bold)); Text("Snap Lines, Circles & Rectangles") }
            }
            .font(.subheadline)
        }
        .padding(22)
        .frame(minWidth: 320, idealWidth: 480, maxWidth: 540)
    }
}

private struct TopBarModuleTab: View {
    let module: CPHModule
    let isSelected: Bool
    let compact: Bool
    let theme: CPHThemeMode
    let namespace: Namespace.ID
    let action: () -> Void

    @State private var isHovered = false

    private var palette: CPHPalette { CPHPalette.forTheme(theme) }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: module.symbolName)
                    .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                if !compact || isSelected {
                    Text(module.title)
                        .font(.system(size: 11.5, weight: isSelected ? .semibold : .medium))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            .padding(.horizontal, compact && !isSelected ? 8 : 11)
            .frame(height: 28)
            .background {
                if isSelected {
                    Capsule()
                        .fill(palette.accent)
                        .overlay(
                            Capsule()
                                .stroke(Color.white.opacity(theme.isDark ? 0.16 : 0.25), lineWidth: 0.75)
                        )
                        .matchedGeometryEffect(id: "cphActiveModuleTab", in: namespace)
                } else if isHovered {
                    Capsule()
                        .fill(theme.isDark ? Color.white.opacity(0.07) : Color.black.opacity(0.05))
                }
            }
            .foregroundStyle(
                isSelected
                    ? palette.accentInk
                    : (isHovered ? palette.textPrimary : palette.textSecondary)
            )
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) { isHovered = hovering }
        }
        .help("\(module.fullTitle) (⌘\(module.shortcutDigit))")
    }
}
