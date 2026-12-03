import SwiftUI

public struct WorkspaceShellView: View {
    @Bindable public var workspace: AppWorkspaceState
    @Bindable public var ink: InkController
    @Bindable public var notebookStore: NotebookStore
    @Bindable public var graphStore: GraphEditorStore
    @Bindable public var matrixStore: MatrixStore
    @Bindable public var pointsStore: GeometryStore
    @Bindable public var geometryStore: GeometryStore
    @Bindable public var chessStore: ChessStore

    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var isCompactLibrarySheetPresented = false

    public init(
        workspace: AppWorkspaceState,
        ink: InkController,
        notebookStore: NotebookStore,
        graphStore: GraphEditorStore,
        matrixStore: MatrixStore,
        pointsStore: GeometryStore,
        geometryStore: GeometryStore,
        chessStore: ChessStore
    ) {
        self.workspace = workspace
        self.ink = ink
        self.notebookStore = notebookStore
        self.graphStore = graphStore
        self.matrixStore = matrixStore
        self.pointsStore = pointsStore
        self.geometryStore = geometryStore
        self.chessStore = chessStore
    }

    private var palette: CPHPalette { workspace.palette }
    private var isCompactWidth: Bool { sizeClass == .compact }

    public var body: some View {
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
                NotebookLibraryView(store: notebookStore, workspace: workspace)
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

    // MARK: - Top Navigation Header

    private var topNavigationBar: some View {
        HStack(spacing: 10) {
            // Sidebar Toggle & Brand
            HStack(spacing: 8) {
                Button {
                    if isCompactWidth && workspace.activeModule == .notebooks {
                        isCompactLibrarySheetPresented = true
                    } else {
                        withAnimation(.snappy(duration: 0.22)) {
                            workspace.isSidebarVisible.toggle()
                        }
                    }
                } label: {
                    Image(systemName: "sidebar.leading")
                }
                .buttonStyle(.borderless)
                .help("Toggle Sidebar (⌘B)")

                if !isCompactWidth {
                    Text("CPH")
                        .font(CPHFont.mono(15, weight: .bold))
                        .foregroundStyle(palette.accent)
                }
            }

            // 6-Module Tab Strip
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(CPHModule.allCases) { mod in
                        let selected = workspace.activeModule == mod
                        Button {
                            workspace.activeModule = mod
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: mod.symbolName)
                                    .font(.caption.weight(.semibold))
                                Text(mod.title)
                                    .font(.caption.weight(selected ? .bold : .medium))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(selected ? palette.accent : Color.clear)
                            )
                            .foregroundStyle(selected ? Color.white : palette.textSecondary)
                        }
                        .buttonStyle(.plain)
                        .help("\(mod.fullTitle) (⌘\(mod.shortcutDigit))")
                    }
                }
                .padding(3)
                .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Spacer(minLength: 4)

            // Global Pen, Pencil, Highlighter, Eraser, Lasso, Tape & Laser Quick Cluster (Always visible across all 6 modules)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 3) {
                    quickDrawButton(.fountainPen, icon: "pencil.tip", help: "Fountain Pen")
                    quickDrawButton(.ballpointPen, icon: "pencil.line", help: "Ballpoint Pen")
                    quickDrawButton(.pencil, icon: "pencil", help: "Pencil")
                    quickDrawButton(.highlighter, icon: "highlighter", help: "Highlighter")
                    quickDrawButton(.eraser, icon: "eraser", help: "Eraser")
                    quickDrawButton(.lasso, icon: "lasso", help: "Ink Lasso")
                    quickDrawButton(.tape, icon: "rectangle.dashed", help: "Tape (Reveal)")
                    quickDrawButton(.laser, icon: "laser.burst", help: "Laser Pointer")
                }
                .padding(3)
            }
            .frame(maxWidth: isCompactWidth ? 168 : 250)
            .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            if !isCompactWidth {
                // Global 0-idx / 1-idx / Rev Indexing Toggle
                HStack(spacing: 2) {
                    Button("0-idx") { workspace.indexingMode = .zero }
                        .buttonStyle(.bordered)
                        .tint(workspace.indexingMode == .zero ? palette.accent : palette.textMuted)
                    Button("1-idx") { workspace.indexingMode = .one }
                        .buttonStyle(.bordered)
                        .tint(workspace.indexingMode == .one ? palette.accent : palette.textMuted)
                    Button("Rev") { workspace.isReversedIndexing.toggle() }
                        .buttonStyle(.bordered)
                        .tint(workspace.isReversedIndexing ? palette.accent : palette.textMuted)
                }
                .font(CPHFont.mono(10, weight: .semibold))
                .controlSize(.small)
            }

            // Full Display Mode Toggle (iPadOS & macOS)
            Button {
                withAnimation(.snappy(duration: 0.22)) {
                    workspace.toggleFullDisplayMode()
                }
            } label: {
                Image(systemName: workspace.isFullDisplayMode ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .help("Full Display Mode (⌘⇧F)")

            // Theme & Shortcuts Menu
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
                Divider()
                Button("Keyboard Shortcuts") { workspace.isShortcutsHelpPresented = true }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.title3)
            }
            .buttonStyle(.borderless)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(palette.surface)
    }

    private func quickDrawButton(_ tool: InkToolKind, icon: String, help: String) -> some View {
        let active = ink.activeTool == tool
        return Button {
            ink.selectTool(tool)
        } label: {
            Image(systemName: icon)
                .font(.caption.weight(.semibold))
                .frame(width: 26, height: 24)
        }
        .buttonStyle(.plain)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(active ? (tool == .laser ? Color(hex: "#F43F5E") : palette.accent) : Color.clear)
        )
        .foregroundStyle(active ? Color.white : (tool == .laser ? Color(hex: "#F43F5E") : palette.textSecondary))
        .help(help)
    }

    // MARK: - Module Routing

    @ViewBuilder
    private var activeModuleView: some View {
        switch workspace.activeModule {
        case .notebooks:
            HStack(spacing: 0) {
                if workspace.isSidebarVisible && !isCompactWidth {
                    NotebookLibraryView(store: notebookStore, workspace: workspace)
                        .frame(width: 290)
                    Divider().overlay(palette.border)
                }
                NotebookEditorView(store: notebookStore, ink: ink, workspace: workspace)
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
        case .geometry:
            GeometryCanvasView(
                store: workspace.syncPointsAndGeometry ? pointsStore : geometryStore,
                ink: ink,
                workspace: workspace,
                variant: .geometry
            )
        case .chess:
            ChessVisualizerView(store: chessStore, ink: ink, workspace: workspace)
        }
    }

    private var fullDisplayCornerHUD: some View {
        VStack {
            HStack {
                Spacer()
                HStack(spacing: 6) {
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
                    }
                    .buttonStyle(.borderless)

                    Divider().frame(height: 14)

                    quickDrawButton(.fountainPen, icon: "pencil.tip", help: "Fountain Pen")
                    quickDrawButton(.pencil, icon: "pencil", help: "Pencil")
                    quickDrawButton(.lasso, icon: "lasso", help: "Ink Lasso")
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
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.mini)
                    .help("Exit Full Display Mode (Esc / ⌘⇧F)")
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(palette.border, lineWidth: 1))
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
                GridRow { Text("⌘1 – ⌘6").font(CPHFont.mono(12, weight: .bold)); Text("Switch between Notebooks, Graph, Matrix, Points, Geometry, Chess") }
                GridRow { Text("⌘⇧F").font(CPHFont.mono(12, weight: .bold)); Text("Toggle Full Display Mode (iPadOS & macOS)") }
                GridRow { Text("⌘B").font(CPHFont.mono(12, weight: .bold)); Text("Collapse / Expand Inspector Sidebar") }
                GridRow { Text("⌘I").font(CPHFont.mono(12, weight: .bold)); Text("Toggle 0-indexed / 1-indexed") }
                GridRow { Text("⌘Z / ⇧⌘Z").font(CPHFont.mono(12, weight: .bold)); Text("Undo / Redo Ink") }
                GridRow { Text("Esc").font(CPHFont.mono(12, weight: .bold)); Text("Exit active Pen / Pencil / Laser tool") }
                GridRow { Text("Pencil 2x Tap").font(CPHFont.mono(12, weight: .bold)); Text("Toggle Pen ↔ Eraser (iPadOS)") }
                GridRow { Text("Hold at Stroke End").font(CPHFont.mono(12, weight: .bold)); Text("Snap Lines, Circles & Rectangles") }
            }
            .font(.subheadline)
        }
        .padding(22)
        .frame(width: 520)
    }
}
