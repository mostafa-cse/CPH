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
    @State private var isInkStylePopoverPresented = false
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
        let threshold: CGFloat = needsIndexingPill ? 1240 : 1140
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
                Rectangle()
                    .fill(palette.border.opacity(0.45))
                    .frame(height: 0.5)
                    .padding(.horizontal, 4)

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
        let content = inkToolStripContent(
            includeUndoRedo: true,
            includePresets: true,
            orbSize: 27,
            iconSize: 12.5
        )
        .padding(.horizontal, 6)
        .frame(height: 34)

        return ViewThatFits(in: .horizontal) {
            content
                .fixedSize(horizontal: true, vertical: false)
                .modifier(ProStudioCapsuleModifier(theme: workspace.themeMode, elevated: false))
            ScrollView(.horizontal, showsIndicators: false) {
                content
            }
            .modifier(ProStudioCapsuleModifier(theme: workspace.themeMode, elevated: false))
        }
    }

    private func inkToolStripContent(
        includeUndoRedo: Bool,
        includePresets: Bool,
        orbSize: CGFloat = 26,
        iconSize: CGFloat = 12
    ) -> some View {
        let scope = activeInkScope
        let sepColor = workspace.themeMode.isDark ? Color.white.opacity(0.11) : palette.border.opacity(0.8)

        return HStack(spacing: 2) {
            if includeUndoRedo {
                InkHistoryButtonsView(
                    ink: ink,
                    scope: scope,
                    activeModule: workspace.activeModule,
                    graphStore: graphStore,
                    matrixStore: matrixStore,
                    pointsStore: pointsStore,
                    orbSize: orbSize,
                    iconSize: iconSize,
                    palette: palette
                )

                Rectangle().fill(sepColor).frame(width: 1, height: 15).padding(.horizontal, 4)
            }

            // Pointer & Drawing Instruments
            ProToolOrb(
                icon: "hand.point.up.left",
                isSelected: ink.activeTool == .none,
                accentColor: palette.accent,
                size: orbSize,
                iconSize: iconSize,
                theme: workspace.themeMode,
                help: "Pan & Select (Esc)"
            ) {
                ink.activeTool = .none
                ink.clearSelection()
            }

            toolOrPopoverOrb(.fountainPen, icon: "pencil.tip", help: "Fountain Pen — Tap again for Colors & Size (⌘⇧P)")
            toolOrPopoverOrb(.ballpointPen, icon: "pencil.line", help: "Ballpoint Pen — Tap again for Colors & Size")
            toolOrPopoverOrb(.pencil, icon: "pencil", help: "Graphite Pencil — Tap again for Colors & Size")
            toolOrPopoverOrb(.highlighter, icon: "highlighter", help: "Highlighter — Tap again for Colors & Size")
            toolOrPopoverOrb(.eraser, icon: "eraser", help: "Eraser — Tap again for Stroke / Partial Mode (⌘⇧E)")

            Rectangle().fill(sepColor).frame(width: 1, height: 15).padding(.horizontal, 4)

            // Selection, Active Recall & Presentation
            toolOrPopoverOrb(.lasso, icon: "lasso", help: "Lasso Select — Tap again for Selection Actions")
            toolOrPopoverOrb(.tape, icon: "rectangle.dashed", help: "Active-Recall Tape — Tap again for Tape Options")
            toolOrPopoverOrb(.laser, icon: "laser.burst", help: "Laser Pointer — Tap again for Colors (⌘⇧L)")

            Rectangle().fill(sepColor).frame(width: 1, height: 15).padding(.horizontal, 4)

            // Insert Text Box
            ProToolOrb(
                icon: "textbox",
                isSelected: false,
                accentColor: palette.accent,
                size: orbSize,
                iconSize: iconSize,
                theme: workspace.themeMode,
                help: "Insert Text / Code Box"
            ) {
                insertTextBoxForActiveModule()
            }

            if includePresets {
                Rectangle().fill(sepColor).frame(width: 1, height: 15).padding(.horizontal, 4)
                quickInkPresetCircle(color: .adaptive, size: .fine, badge: "2.4")
                quickInkPresetCircle(color: .rose, size: .medium, badge: "4.4")
                quickInkPresetCircle(color: .amber, size: .fine, badge: "2.4")

                Button {
                    isInkStylePopoverPresented.toggle()
                } label: {
                    ZStack {
                        Circle()
                            .fill(ink.inkColor.color(for: workspace.themeMode).opacity(0.22))
                            .frame(width: 24, height: 24)
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(isInkStylePopoverPresented ? palette.accent : palette.textPrimary)
                    }
                    .frame(width: orbSize, height: orbSize)
                    .overlay(
                        Circle()
                            .stroke(isInkStylePopoverPresented ? palette.accent : palette.border.opacity(0.65), lineWidth: isInkStylePopoverPresented ? 1.4 : 0.75)
                    )
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help("Ink Color, Stroke Thickness, Shape Snap & Canvas Clear")
                .popover(isPresented: $isInkStylePopoverPresented) {
                    inkStylePopoverContent
                }

                InkClearTrashOrb(
                    ink: ink,
                    scope: scope,
                    workspace: workspace,
                    orbSize: orbSize,
                    iconSize: iconSize,
                    palette: palette
                )
            }

            #if os(iOS)
            Rectangle().fill(sepColor).frame(width: 1, height: 15).padding(.horizontal, 4)
            ProToolOrb(
                icon: ink.pencilOnlyDraws ? "applepencil" : "hand.draw",
                isSelected: ink.pencilOnlyDraws,
                accentColor: palette.accent,
                size: orbSize,
                iconSize: iconSize,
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
    }

    private func toolOrPopoverOrb(_ tool: InkToolKind, icon: String, help: String) -> some View {
        ProToolOrb(
            icon: icon,
            isSelected: ink.activeTool == tool,
            accentColor: palette.accent,
            size: 27,
            iconSize: 12.5,
            theme: workspace.themeMode,
            help: help
        ) {
            if ink.activeTool == tool {
                isInkStylePopoverPresented.toggle()
            } else {
                ink.selectTool(tool)
            }
        }
    }

    private var inkStylePopoverContent: some View {
        let scope = activeInkScope
        let hasCanvasInk = !ink.strokes(for: scope).isEmpty || !ink.tapes(for: scope).isEmpty
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Ink & Annotation Settings", systemImage: ink.activeTool == .none ? "pencil.tip" : ink.activeTool.systemImage)
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Text(ink.activeTool == .none ? "Ready" : ink.activeTool.label)
                    .font(CPHFont.mono(10.5, weight: .semibold))
                    .foregroundStyle(palette.accent)
            }

            Divider().overlay(palette.border.opacity(0.6))

            VStack(alignment: .leading, spacing: 6) {
                Text("COLOR")
                    .font(CPHFont.mono(10, weight: .bold))
                    .foregroundStyle(palette.textMuted)
                HStack(spacing: 8) {
                    ForEach(InkColorPreset.allCases) { preset in
                        let selected = ink.inkColor == preset
                        Button {
                            withAnimation(.snappy(duration: 0.14)) {
                                ink.inkColor = preset
                                if !ink.activeTool.isDrawingInstrument { ink.selectTool(.fountainPen) }
                            }
                        } label: {
                            Circle()
                                .fill(preset.color(for: workspace.themeMode))
                                .frame(width: 22, height: 22)
                                .padding(3)
                                .overlay(
                                    Circle().stroke(selected ? palette.accent : palette.border.opacity(0.55), lineWidth: selected ? 2 : 0.8)
                                )
                        }
                        .buttonStyle(.plain)
                        .help(preset.label)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("STROKE WEIGHT")
                        .font(CPHFont.mono(10, weight: .bold))
                        .foregroundStyle(palette.textMuted)
                    Spacer()
                    Text(verbatim: String(format: "%.1fpt", ink.inkSize.width(for: ink.activeTool == .none ? .fountainPen : ink.activeTool)))
                        .font(CPHFont.mono(10.5, weight: .semibold))
                        .foregroundStyle(palette.textSecondary)
                }

                HStack(spacing: 6) {
                    ForEach(InkSizePreset.allCases) { sz in
                        let selected = ink.inkSize == sz
                        Button {
                            withAnimation(.snappy(duration: 0.14)) { ink.inkSize = sz }
                        } label: {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(selected ? palette.accentInk : palette.textPrimary)
                                    .frame(width: sz == .fine ? 4.5 : (sz == .medium ? 7.5 : 10.5), height: sz == .fine ? 4.5 : (sz == .medium ? 7.5 : 10.5))
                                Text(sz.label)
                                    .font(CPHFont.mono(11, weight: .semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 28)
                            .background(RoundedRectangle(cornerRadius: 7).fill(selected ? palette.accent : palette.surfaceElevated))
                            .overlay(RoundedRectangle(cornerRadius: 7).stroke(selected ? palette.accent : palette.border, lineWidth: 0.8))
                            .foregroundStyle(selected ? palette.accentInk : palette.textPrimary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Toggle("Shape Snap (Hold stroke end)", isOn: $ink.shapeRecognitionEnabled)
                .font(.system(size: 12, weight: .medium))

            #if os(iOS)
            Toggle("Apple Pencil Only (Finger Pans)", isOn: $ink.pencilOnlyDraws)
                .font(.system(size: 12, weight: .medium))
            #endif

            Divider().overlay(palette.border.opacity(0.6))

            // Eraser Mode
            VStack(alignment: .leading, spacing: 6) {
                Text("ERASER MODE")
                    .font(CPHFont.mono(10, weight: .bold))
                    .foregroundStyle(palette.textMuted)
                HStack(spacing: 6) {
                    ForEach([InkEraserMode.stroke, InkEraserMode.partial], id: \.self) { mode in
                        let active = ink.eraserMode == mode
                        Button {
                            ink.eraserMode = mode
                        } label: {
                            Text(mode == .stroke ? "Whole Stroke" : "Partial Precision")
                                .font(.system(size: 11, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .frame(height: 26)
                                .background(RoundedRectangle(cornerRadius: 6).fill(active ? palette.accent : palette.surfaceElevated))
                                .foregroundStyle(active ? palette.accentInk : palette.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if ink.activeTool == .laser {
                VStack(alignment: .leading, spacing: 6) {
                    Text("LASER COLOR")
                        .font(CPHFont.mono(10, weight: .bold))
                        .foregroundStyle(palette.textMuted)
                    HStack(spacing: 8) {
                        ForEach(LaserColorPreset.allCases) { preset in
                            let selected = ink.laserColor == preset
                            Button {
                                ink.laserColor = preset
                            } label: {
                                Circle()
                                    .fill(preset.swatchColor)
                                    .frame(width: 20, height: 20)
                                    .padding(2)
                                    .overlay(Circle().stroke(selected ? palette.accent : Color.clear, lineWidth: 1.8))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            if ink.activeTool == .tape || !ink.tapes(for: scope).isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("ACTIVE-RECALL TAPE")
                        .font(CPHFont.mono(10, weight: .bold))
                        .foregroundStyle(palette.textMuted)
                    HStack(spacing: 6) {
                        ForEach(["#D97706", "#3B82F6", "#10B981", "#E11D48"], id: \.self) { hex in
                            let selected = ink.tapeColorHex.uppercased() == hex.uppercased()
                            Button {
                                ink.tapeColorHex = hex
                            } label: {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color(hex: hex))
                                    .frame(width: 22, height: 14)
                                    .padding(2)
                                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(selected ? palette.accent : Color.clear, lineWidth: 1.5))
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                        Button("Reveal") { ink.setAllTapesRevealed(true, scope: scope) }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                        Button("Hide") { ink.setAllTapesRevealed(false, scope: scope) }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                    }
                }
            }

            if !ink.selectedStrokeIDs.isEmpty {
                HStack(spacing: 6) {
                    Text("\(ink.selectedStrokeIDs.count) selected")
                        .font(CPHFont.mono(11, weight: .semibold))
                    Spacer()
                    Button("Duplicate") { ink.duplicateSelectedStrokes(scope: scope) }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                    Button("Delete", role: .destructive) { ink.deleteSelectedStrokes(scope: scope) }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                }
            }

            HStack {
                Button(role: .destructive) {
                    ink.clearScope(scope)
                    workspace.showToast("Cleared canvas ink & tape", kind: .info)
                } label: {
                    Label("Clear Canvas Ink", systemImage: "trash")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .disabled(!hasCanvasInk)

                Spacer()

                Button("Done") { isInkStylePopoverPresented = false }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 300)
        .background(palette.surface)
    }

    private func quickInkPresetCircle(color: InkColorPreset, size: InkSizePreset, badge: String) -> some View {
        let isMatched = ink.activeTool.isDrawingInstrument && ink.inkColor == color && ink.inkSize == size
        let fillColor = color.color(for: workspace.themeMode)
        let labelColor: Color = (color == .adaptive && workspace.themeMode.isDark)
            ? Color(hex: "#0F172A")
            : Color.white

        return Button {
            withAnimation(.snappy(duration: 0.16)) {
                ink.inkColor = color
                ink.inkSize = size
                if !ink.activeTool.isDrawingInstrument {
                    ink.selectTool(.fountainPen)
                }
            }
        } label: {
            ZStack {
                Circle()
                    .fill(fillColor.opacity(workspace.themeMode.isDark ? 0.92 : 0.95))
                    .frame(width: 21, height: 21)
                Text(badge)
                    .font(CPHFont.mono(7.5, weight: .bold))
                    .foregroundStyle(labelColor)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .frame(width: 26, height: 26)
            .overlay(
                Circle()
                    .stroke(isMatched ? palette.accent : palette.border.opacity(0.65), lineWidth: isMatched ? 1.8 : 0.75)
            )
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help("\(color.label) · \(size.label) Preset")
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
        let sepColor = workspace.themeMode.isDark ? Color.white.opacity(0.12) : palette.border.opacity(0.8)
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
                HStack(spacing: 5) {
                    Image(systemName: workspace.activeModule.symbolName)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(palette.accent)
                    Text(workspace.activeModule.title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(palette.textMuted)
                }
                .padding(.horizontal, 9)
                .frame(height: 28)
                .background(palette.surfaceElevated.opacity(0.75), in: Capsule())
            }
            .buttonStyle(.plain)

            Rectangle().fill(sepColor).frame(width: 1, height: 15)

            inkToolStripContent(
                includeUndoRedo: true,
                includePresets: true,
                orbSize: 27,
                iconSize: 12
            )

            #if os(macOS)
            Rectangle().fill(sepColor).frame(width: 1, height: 15)
            Button {
                workspace.toggleMacNativeFullScreen()
            } label: {
                Image(systemName: "macwindow.on.rectangle")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.textSecondary)
                    .frame(width: 26, height: 26)
            }
            .buttonStyle(.plain)
            .help("Toggle Native Mac Full Screen")
            #endif

            Rectangle().fill(sepColor).frame(width: 1, height: 15)

            Button {
                withAnimation(.snappy(duration: 0.22)) {
                    workspace.toggleFullDisplayMode()
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.down.right.and.arrow.up.left")
                        .font(.system(size: 10.5, weight: .bold))
                    Text("Exit")
                        .font(.system(size: 11.5, weight: .bold))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .padding(.horizontal, 10)
                .frame(height: 27)
                .background(Capsule().fill(palette.accent))
                .foregroundStyle(palette.accentInk)
            }
            .buttonStyle(.plain)
            .help("Exit Full Display Mode (Esc / ⌘⇧F)")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)

        return VStack {
            HStack {
                Spacer(minLength: 8)
                ViewThatFits(in: .horizontal) {
                    hudRow
                        .fixedSize(horizontal: true, vertical: false)
                        .modifier(ProStudioCapsuleModifier(theme: workspace.themeMode, elevated: true))
                    ScrollView(.horizontal, showsIndicators: false) {
                        hudRow
                    }
                    .frame(maxWidth: max(240, containerWidth - 28))
                    .modifier(ProStudioCapsuleModifier(theme: workspace.themeMode, elevated: true))
                }
                Spacer(minLength: 8)
            }
            .padding(.top, 10)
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

private struct InkHistoryButtonsView: View {
    @Bindable var ink: InkController
    let scope: String
    let activeModule: CPHModule
    @Bindable var graphStore: GraphEditorStore
    @Bindable var matrixStore: MatrixStore
    @Bindable var pointsStore: GeometryStore
    let orbSize: CGFloat
    let iconSize: CGFloat
    let palette: CPHPalette

    var body: some View {
        let _ = ink.strokesRevision
        let canUndoAny = ink.canUndo(scope: scope)
            || (activeModule == .graph && graphStore.canUndo)
            || (activeModule == .matrix && matrixStore.canUndo)
            || (activeModule == .points && pointsStore.canUndo)
        let canRedoAny = ink.canRedo(scope: scope)
            || (activeModule == .graph && graphStore.canRedo)
            || (activeModule == .matrix && matrixStore.canRedo)
            || (activeModule == .points && pointsStore.canRedo)

        HStack(spacing: 2) {
            Button {
                if ink.canUndo(scope: scope) {
                    ink.undo(scope: scope)
                } else if activeModule == .graph && graphStore.canUndo {
                    graphStore.undo()
                } else if activeModule == .matrix && matrixStore.canUndo {
                    matrixStore.undo()
                } else if activeModule == .points && pointsStore.canUndo {
                    pointsStore.undo()
                }
            } label: {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: iconSize, weight: .semibold))
                    .frame(width: orbSize, height: orbSize)
                    .foregroundStyle(canUndoAny ? palette.textPrimary : palette.textMuted.opacity(0.38))
            }
            .buttonStyle(.plain)
            .disabled(!canUndoAny)
            .help("Undo (⌥⌘Z)")

            Button {
                if ink.canRedo(scope: scope) {
                    ink.redo(scope: scope)
                } else if activeModule == .graph && graphStore.canRedo {
                    graphStore.redo()
                } else if activeModule == .matrix && matrixStore.canRedo {
                    matrixStore.redo()
                } else if activeModule == .points && pointsStore.canRedo {
                    pointsStore.redo()
                }
            } label: {
                Image(systemName: "arrow.uturn.forward")
                    .font(.system(size: iconSize, weight: .semibold))
                    .frame(width: orbSize, height: orbSize)
                    .foregroundStyle(canRedoAny ? palette.textPrimary : palette.textMuted.opacity(0.38))
            }
            .buttonStyle(.plain)
            .disabled(!canRedoAny)
            .help("Redo (⇧⌥⌘Z)")
        }
    }
}

private struct InkClearTrashOrb: View {
    @Bindable var ink: InkController
    let scope: String
    @Bindable var workspace: AppWorkspaceState
    let orbSize: CGFloat
    let iconSize: CGFloat
    let palette: CPHPalette

    var body: some View {
        let _ = ink.strokesRevision
        let hasCanvasInk = !ink.strokes(for: scope).isEmpty || !ink.tapes(for: scope).isEmpty
        Button {
            ink.clearScope(scope)
            workspace.showToast("Cleared canvas ink", kind: .info)
        } label: {
            Image(systemName: "trash")
                .font(.system(size: iconSize, weight: .medium))
                .frame(width: orbSize, height: orbSize)
                .foregroundStyle(hasCanvasInk ? Color(hex: "#F43F5E") : palette.textMuted.opacity(0.35))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!hasCanvasInk)
        .help("Clear Canvas Ink & Tape")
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
