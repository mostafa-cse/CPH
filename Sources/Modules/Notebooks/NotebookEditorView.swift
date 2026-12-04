import PDFKit
import SwiftUI
import UniformTypeIdentifiers

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Official Noteful-inspired Notebook Editor:
/// - Clean single minimalist header + signature centered Floating Tool Pill
/// - Spring-animated contextual Color Swatch & Visual Thickness Sub-Pill
/// - GPU-accelerated 120Hz pan/zoom with macOS trackpad scroll & anchored pinch zoom
/// - Cached 2x PDFKit background, Per-Page Layers, Active-Recall Tape, Rich Text/Code Cards,
///   Page Overview Grid, CP Templates, and 2x PNG Export.
public struct NotebookEditorView: View {
    @Bindable public var store: NotebookStore
    @Bindable public var ink: InkController
    @Bindable public var workspace: AppWorkspaceState
    public var onOpenLibraryDrawer: (() -> Void)?

    @State private var viewportTransform = CanvasViewportTransform(pan: CGSize(width: 40, height: 32), zoom: 0.9)
    @State private var stageSize: CGSize = CGSize(width: 900, height: 700)
    @State private var hasFittedInitialPage = false
    @State private var isZoomLocked: Bool = false
    @State private var topPullAccumulator: CGFloat = 0
    @State private var bottomPullAccumulator: CGFloat = 0
    @State private var pendingLandAtBottom: Bool = false
    @State private var lastAutoPageTrigger: Date = .distantPast
    @State private var isCustomSizeSheetPresented = false
    @State private var customWidthInput: Double = 960
    @State private var customHeightInput: Double = 1280
    @State private var customLockAfterApply: Bool = true
    @State private var lastPanDrag: CGSize = .zero
    @State private var basePinchZoom: CGFloat?
    @State private var isLayersPopoverPresented = false
    @State private var isPageOverviewPresented = false
    @State private var isPageStripVisible = false
    @State private var isMathBarExpanded = false
    @State private var showBookmarkedOnlyInOverview = false
    @State private var editingBoxID: UUID?
    @State private var activeDragTranslation: CGSize = .zero
    @State private var isRenamingNotebook = false
    @State private var renameNotebookDraft = ""
    @State private var exportDocument: NotebookPNGExportDocument?
    @State private var isExporterPresented = false

    private let cpSymbols = ["O(N log N)", "O(V + E)", "∑", "∏", "⊕", "≤", "≥", "≠", "∈", "→", "∞", "dp[i][j]"]
    private let cardSwatches = ["#38BDF8", "#10B981", "#F59E0B", "#F43F5E", "#A855F7"]

    public init(
        store: NotebookStore,
        ink: InkController,
        workspace: AppWorkspaceState,
        onOpenLibraryDrawer: (() -> Void)? = nil
    ) {
        self.store = store
        self.ink = ink
        self.workspace = workspace
        self.onOpenLibraryDrawer = onOpenLibraryDrawer
    }

    private var palette: CPHPalette { workspace.palette }
    private var isCompactStage: Bool { stageSize.width < 680 }
    private var isNarrowTopBarStage: Bool { stageSize.width > 0 && stageSize.width < 760 }
    private var deskBackground: Color {
        palette.canvasBackground
    }

    public var body: some View {
        withNotebookLifecycleAndSheets(mainNotebookContent)
    }

    @ViewBuilder
    private var mainNotebookContent: some View {
        VStack(spacing: 0) {
            if !workspace.isFullDisplayMode {
                notefulTopBar
                Divider().overlay(palette.border.opacity(0.65))
            }

            ZStack {
                deskBackground.ignoresSafeArea()

                if let page = store.currentPage {
                    notebookPageStage(page: page)
                } else {
                    ContentUnavailableView(
                        "No Notebook Selected",
                        systemImage: "book.closed",
                        description: Text("Create or choose a notebook from the sidebar.")
                    )
                }

                // In normal mode the primary tool pill lives in the global Top Bar;
                // in Full Display Mode (top bar hidden) we float it here alongside the contextual sub-pill.
                if let page = store.currentPage, (workspace.isFullDisplayMode || ink.activeTool != .none) {
                    VStack(spacing: 7) {
                        if workspace.isFullDisplayMode {
                            notefulPrimaryToolPill(page: page)
                        }

                        if ink.activeTool != .none {
                            notefulContextualSubPill(page: page)
                                .transition(.asymmetric(
                                    insertion: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.96)),
                                    removal: .opacity
                                ))
                        }
                        Spacer()
                    }
                    .animation(.spring(response: 0.26, dampingFraction: 0.84), value: ink.activeTool)
                    .padding(.top, workspace.isFullDisplayMode ? 54 : 10)
                    .padding(.horizontal, 12)
                }

                // Clean full-height paper canvas (no bottom footer bar)
            }
        }
    }

    @ViewBuilder
    private func withNotebookLifecycleAndSheets<Content: View>(_ content: Content) -> some View {
        content
            .onChange(of: store.selectedNotebookID) { _, _ in
                editingBoxID = nil
                topPullAccumulator = 0
                bottomPullAccumulator = 0
                pendingLandAtBottom = false
                if let p = store.currentPage {
                    withAnimation(.easeOut(duration: 0.22)) {
                        if isZoomLocked {
                            alignPagePreservingZoom(size: stageSize, page: p, atBottom: false)
                        } else {
                            fitPageToWidth(size: stageSize, page: p, atBottom: false)
                        }
                    }
                }
            }
            .onChange(of: store.selectedPageIndex) { _, _ in
                editingBoxID = nil
                topPullAccumulator = 0
                bottomPullAccumulator = 0
                let landBottom = pendingLandAtBottom
                pendingLandAtBottom = false
                if let p = store.currentPage {
                    withAnimation(.easeOut(duration: 0.22)) {
                        if isZoomLocked {
                            alignPagePreservingZoom(size: stageSize, page: p, atBottom: landBottom)
                        } else {
                            fitPageToWidth(size: stageSize, page: p, atBottom: landBottom)
                        }
                    }
                }
            }
            .onChange(of: workspace.themeMode) { _, newTheme in
                let targetTone = PaperTone.defaultTone(for: newTheme)
                store.updateCurrentPage(immediateSave: true) { page in
                    page.paperTone = targetTone
                }
            }
            .onChange(of: workspace.pendingSnapshot?.id) { _, _ in
                if let snap = workspace.pendingSnapshot {
                    store.embedSnapshot(snap)
                    workspace.pendingSnapshot = nil
                    workspace.showToast("Embedded \(snap.title) onto Notebook page", kind: .success)
                }
            }
            .sheet(isPresented: $isPageOverviewPresented) {
                if let nb = store.currentNotebook {
                    pageOverviewSheet(notebook: nb)
                }
            }
            .sheet(isPresented: $isCustomSizeSheetPresented) {
                customPageSizeSheet
            }
            .alert("Rename Notebook", isPresented: $isRenamingNotebook) {
                TextField("Notebook title", text: $renameNotebookDraft)
                Button("Save") {
                    if let nb = store.currentNotebook {
                        store.renameNotebook(id: nb.id, title: renameNotebookDraft)
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
            .fileExporter(
                isPresented: $isExporterPresented,
                document: exportDocument,
                contentType: .png,
                defaultFilename: "\(store.currentNotebook?.title ?? "CPH-Note")-Page\(store.selectedPageIndex + 1).png"
            ) { result in
                switch result {
                case .success:
                    workspace.showToast("Exported Notebook page PNG", kind: .success)
                case .failure:
                    workspace.showToast("Export cancelled or failed", kind: .warning)
                }
            }
    }

    // MARK: - 1. Minimalist Official Noteful Top Header

    private var notefulTopBar: some View {
        Group {
            if let nb = store.currentNotebook, let page = store.currentPage {
                if isNarrowTopBarStage {
                    VStack(spacing: 6) {
                        HStack(spacing: 8) {
                            libraryDrawerButtonIfNeeded
                            notebookTitlePill(nb: nb)
                            Spacer(minLength: 4)
                            notefulPageActionsGroup(nb: nb, page: page)
                        }

                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 8) {
                                notefulPageZoomGroup(nb: nb, page: page)
                                notefulPageMetaGroup(nb: nb, page: page)
                            }
                            .fixedSize(horizontal: true, vertical: false)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    notefulPageZoomGroup(nb: nb, page: page)
                                    notefulPageMetaGroup(nb: nb, page: page)
                                }
                            }
                        }
                    }
                } else {
                    HStack(spacing: 10) {
                        libraryDrawerButtonIfNeeded
                        notebookTitlePill(nb: nb)
                        Spacer(minLength: 4)
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 8) {
                                notefulPageZoomGroup(nb: nb, page: page)
                                notefulPageMetaGroup(nb: nb, page: page)
                                notefulPageActionsGroup(nb: nb, page: page)
                            }
                            .fixedSize(horizontal: true, vertical: false)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    notefulPageZoomGroup(nb: nb, page: page)
                                    notefulPageMetaGroup(nb: nb, page: page)
                                    notefulPageActionsGroup(nb: nb, page: page)
                                }
                            }
                        }
                        .layoutPriority(1)
                    }
                }
            } else {
                HStack(spacing: 10) {
                    libraryDrawerButtonIfNeeded
                    Spacer()
                }
            }
        }
        .padding(.horizontal, isCompactStage ? 10 : 12)
        .padding(.vertical, 7)
        .background(palette.surface)
    }

    @ViewBuilder
    private var libraryDrawerButtonIfNeeded: some View {
        if let onOpenLibraryDrawer {
            Button {
                onOpenLibraryDrawer()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 28, height: 28)
                    .background(palette.surfaceElevated, in: Circle())
            }
            .buttonStyle(.plain)
            .help("Notebooks Library")
        }
    }

    private func notebookTitlePill(nb: NotebookDocument) -> some View {
        Button {
            renameNotebookDraft = nb.title
            isRenamingNotebook = true
        } label: {
            HStack(spacing: 7) {
                Circle()
                    .fill(Color(hex: nb.coverColorHex))
                    .frame(width: 9, height: 9)
                Text(nb.title)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(palette.surfaceElevated.opacity(0.75), in: Capsule())
        }
        .buttonStyle(.plain)
        .frame(minWidth: 90, maxWidth: isNarrowTopBarStage ? 280 : 240, alignment: .leading)
        .help("Click to rename notebook")
    }

    private func notefulPageZoomGroup(nb: NotebookDocument, page: NotebookPage) -> some View {
        // Group 1: Page Navigation + Zoom & Lock
        HStack(spacing: 0) {
            HStack(spacing: 4) {
                Button {
                    if store.selectedPageIndex > 0 { store.selectedPageIndex -= 1 }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 10, weight: .semibold))
                        .frame(width: 18, height: 22)
                }
                .buttonStyle(.plain)
                .disabled(store.selectedPageIndex == 0)
                .foregroundStyle(store.selectedPageIndex == 0 ? palette.textMuted.opacity(0.35) : palette.textPrimary)

                Button {
                    isPageOverviewPresented = true
                } label: {
                    Text(verbatim: "\(store.selectedPageIndex + 1)/\(nb.pages.count)")
                        .font(CPHFont.mono(10.5, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .buttonStyle(.plain)
                .help("Pages Overview — Reorder, Move or Delete Pages")

                Button {
                    if store.selectedPageIndex + 1 < nb.pages.count {
                        store.selectedPageIndex += 1
                    } else {
                        store.addPage()
                    }
                } label: {
                    Image(systemName: store.selectedPageIndex + 1 < nb.pages.count ? "chevron.right" : "plus")
                        .font(.system(size: 10, weight: .semibold))
                        .frame(width: 18, height: 22)
                }
                .buttonStyle(.plain)
                .foregroundStyle(store.selectedPageIndex + 1 < nb.pages.count ? palette.textPrimary : palette.accent)
                .help(store.selectedPageIndex + 1 < nb.pages.count ? "Next Page" : "Add New Page")
            }
            .padding(.horizontal, 6)

            Rectangle()
                .fill(palette.border.opacity(0.8))
                .frame(width: 1, height: 14)

            HStack(spacing: 3) {
                Button {
                    withAnimation(.snappy(duration: 0.16)) {
                        applyAnchoredZoom(delta: -0.18, anchor: CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5))
                    }
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 9.5, weight: .bold))
                        .frame(width: 18, height: 22)
                }
                .buttonStyle(.plain)
                .disabled(isZoomLocked)
                .foregroundStyle(isZoomLocked ? palette.textMuted.opacity(0.35) : palette.textSecondary)

                Menu {
                    Button {
                        withAnimation(.snappy(duration: 0.18)) { isZoomLocked.toggle() }
                        let pct = Int((viewportTransform.zoom * 100).rounded())
                        workspace.showToast(isZoomLocked ? "Zoom locked at \(pct)%" : "Zoom unlocked")
                    } label: {
                        Label(
                            isZoomLocked ? "Unlock Zoom" : "Lock Zoom at \(Int((viewportTransform.zoom * 100).rounded()))%",
                            systemImage: isZoomLocked ? "lock.open" : "lock.fill"
                        )
                    }
                    Divider()
                    Section("Set & Lock Zoom") {
                        ForEach([0.5, 0.75, 1.0, 1.25, 1.5, 2.0], id: \.self) { level in
                            Button("\(Int(level * 100))% (Lock)") {
                                withAnimation(.snappy(duration: 0.2)) {
                                    setExactZoom(CGFloat(level), lockAfter: true)
                                }
                            }
                        }
                    }
                    if !isZoomLocked, let p = store.currentPage {
                        Divider()
                        Button("Fit Full Page") {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                fitPageToView(size: stageSize, page: p)
                            }
                        }
                        Button("Fit Page Width") {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                fitPageToWidth(size: stageSize, page: p)
                            }
                        }
                    }
                } label: {
                    Text(verbatim: "\(Int((viewportTransform.zoom * 100).rounded()))%")
                        .font(CPHFont.mono(10.5, weight: .semibold))
                        .foregroundStyle(isZoomLocked ? palette.accent : palette.textPrimary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .frame(minWidth: 34)
                }
                .buttonStyle(.plain)
                .help("Zoom Presets & Lock")

                Button {
                    withAnimation(.snappy(duration: 0.16)) {
                        applyAnchoredZoom(delta: 0.18, anchor: CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5))
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 9.5, weight: .bold))
                        .frame(width: 18, height: 22)
                }
                .buttonStyle(.plain)
                .disabled(isZoomLocked)
                .foregroundStyle(isZoomLocked ? palette.textMuted.opacity(0.35) : palette.textSecondary)

                Button {
                    withAnimation(.snappy(duration: 0.18)) { isZoomLocked.toggle() }
                    let pct = Int((viewportTransform.zoom * 100).rounded())
                    workspace.showToast(isZoomLocked ? "Zoom locked at \(pct)%" : "Zoom unlocked")
                } label: {
                    Image(systemName: isZoomLocked ? "lock.fill" : "lock.open")
                        .font(.system(size: 10, weight: .semibold))
                        .frame(width: 20, height: 22)
                        .foregroundStyle(isZoomLocked ? palette.accent : palette.textSecondary)
                }
                .buttonStyle(.plain)
                .help(isZoomLocked ? "Unlock Zoom" : "Lock Zoom")
            }
            .padding(.horizontal, 6)
        }
        .frame(height: 28)
        .fixedSize(horizontal: true, vertical: false)
        .background(Capsule().fill(isZoomLocked ? palette.accent.opacity(0.12) : palette.surfaceElevated))
        .overlay(Capsule().stroke(isZoomLocked ? palette.accent.opacity(0.55) : palette.border.opacity(0.85), lineWidth: 0.85))
    }

    private func notefulPageMetaGroup(nb: NotebookDocument, page: NotebookPage) -> some View {
        // Group 2: Page Size + Page Overview Grid + Layers
        HStack(spacing: 0) {
            Menu {
                let curSizeStr = "\(Int(page.width))×\(Int(page.height))"
                Section("Fixed Page Size (\(curSizeStr))") {
                    Button {
                        store.toggleCurrentPageSizeLock()
                        let locked = store.currentPage?.isPageSizeLocked ?? false
                        workspace.showToast(locked ? "Page size locked (\(curSizeStr))" : "Page size unlocked")
                    } label: {
                        Label(
                            page.isPageSizeLocked ? "Unlock Page Size" : "Lock Page Size",
                            systemImage: page.isPageSizeLocked ? "lock.open" : "lock.fill"
                        )
                    }
                    Divider()
                    ForEach(PaperSizePreset.allCases) { preset in
                        let dims = preset.dimensions
                        let dimStr = "\(Int(dims.width))×\(Int(dims.height))"
                        let isCurrent = Int(page.width) == Int(dims.width) && Int(page.height) == Int(dims.height)
                        Button {
                            if store.setCurrentPageSize(preset), let p = store.currentPage {
                                withAnimation(.snappy(duration: 0.2)) {
                                    if isZoomLocked {
                                        alignPageTopPreservingZoom(size: stageSize, page: p)
                                    } else {
                                        fitPageToView(size: stageSize, page: p)
                                    }
                                }
                            }
                        } label: {
                            Label(
                                "\(preset.displayName) (\(dimStr))",
                                systemImage: isCurrent ? "checkmark" : "rectangle"
                            )
                        }
                        .disabled(page.isPageSizeLocked)
                    }
                    Divider()
                    Button {
                        customWidthInput = page.width
                        customHeightInput = page.height
                        customLockAfterApply = true
                        isCustomSizeSheetPresented = true
                    } label: {
                        Label("Custom Fixed Size…", systemImage: "slider.horizontal.3")
                    }
                    .disabled(page.isPageSizeLocked)
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: page.isPageSizeLocked ? "lock.fill" : "aspectratio")
                        .font(.system(size: 10.5, weight: .semibold))
                    if stageSize.width >= 430 {
                        Text(verbatim: "\(Int(page.width))×\(Int(page.height))")
                            .font(CPHFont.mono(10, weight: .semibold))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                }
                .padding(.horizontal, 8)
                .frame(height: 28)
                .foregroundStyle(page.isPageSizeLocked ? palette.accent : palette.textSecondary)
            }
            .buttonStyle(.plain)
            .help(page.isPageSizeLocked ? "Page size locked — click to unlock" : "Fixed Page Size & Lock")

            Rectangle()
                .fill(palette.border.opacity(0.8))
                .frame(width: 1, height: 14)

            Button {
                isPageOverviewPresented = true
            } label: {
                Image(systemName: "square.grid.2x2")
                    .font(.system(size: 11.5, weight: .semibold))
                    .frame(width: 28, height: 28)
                    .foregroundStyle(isPageOverviewPresented ? palette.accent : palette.textSecondary)
            }
            .buttonStyle(.plain)
            .help("Pages Overview — Reorder, Move or Delete Pages")

            Rectangle()
                .fill(palette.border.opacity(0.8))
                .frame(width: 1, height: 14)

            Button {
                isLayersPopoverPresented.toggle()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "square.3.layers.3d")
                        .font(.system(size: 11.5, weight: .semibold))
                    Text(verbatim: "\(page.layers.count)")
                        .font(CPHFont.mono(10.5, weight: .bold))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .padding(.horizontal, 8)
                .frame(height: 28)
                .foregroundStyle(isLayersPopoverPresented ? palette.accent : palette.textPrimary)
            }
            .buttonStyle(.plain)
            .help("Page Layers")
            .popover(isPresented: $isLayersPopoverPresented) {
                LayersInspectorPopover(store: store, ink: ink, theme: workspace.themeMode)
            }
        }
        .frame(height: 28)
        .fixedSize(horizontal: true, vertical: false)
        .background(Capsule().fill(palette.surfaceElevated))
        .overlay(Capsule().stroke(palette.border.opacity(0.85), lineWidth: 0.85))
    }

    private func notefulPageActionsGroup(nb: NotebookDocument, page: NotebookPage) -> some View {
        // Group 3: Bookmark + Math + Export + Page Options
        HStack(spacing: 1) {
            Button {
                withAnimation(.snappy(duration: 0.18)) {
                    store.updateCurrentPage(immediateSave: true) { $0.isBookmarked.toggle() }
                }
            } label: {
                Image(systemName: page.isBookmarked ? "bookmark.fill" : "bookmark")
                    .font(.system(size: 11.5, weight: .semibold))
                    .frame(width: 28, height: 28)
                    .foregroundStyle(page.isBookmarked ? palette.accent : palette.textSecondary)
            }
            .buttonStyle(.plain)
            .help("Bookmark Page")

            Button {
                isMathBarExpanded.toggle()
            } label: {
                Image(systemName: "sum")
                    .font(.system(size: 11.5, weight: .semibold))
                    .frame(width: 28, height: 28)
                    .foregroundStyle(isMathBarExpanded ? palette.accent : palette.textSecondary)
            }
            .buttonStyle(.plain)
            .help("CP Math & Complexity Symbols")
            .popover(isPresented: $isMathBarExpanded) {
                mathSymbolsPopover
            }

            Menu {
                Button {
                    exportCurrentPagePNG(page: page)
                } label: {
                    Label("Save Page as PNG…", systemImage: "square.and.arrow.down")
                }
                Button {
                    copyCurrentPagePNGToClipboard(page: page)
                } label: {
                    Label("Copy Page Image", systemImage: "doc.on.doc")
                }
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 11.5, weight: .semibold))
                    .frame(width: 28, height: 28)
                    .foregroundStyle(palette.textSecondary)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Export or Copy Page Image")

            headerOptionsMenu(nb: nb, page: page)
        }
        .padding(.horizontal, 3)
        .frame(height: 28)
        .fixedSize(horizontal: true, vertical: false)
        .background(Capsule().fill(palette.surfaceElevated))
        .overlay(Capsule().stroke(palette.border.opacity(0.85), lineWidth: 0.85))
    }

    private func headerIconButton(
        icon: String,
        active: Bool,
        tint: Color? = nil,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13.5, weight: .semibold))
                .frame(width: 28, height: 28)
                .background(Circle().fill(active ? palette.accent : palette.surfaceElevated.opacity(0.8)))
                .foregroundStyle(active ? palette.accentInk : (tint ?? palette.textSecondary))
        }
        .buttonStyle(.plain)
        .help(help)
    }

    // MARK: - 2. Official Noteful Centered Floating Tool Pill

    private func notefulPrimaryToolPill(page: NotebookPage) -> some View {
        let primaryRow = HStack(spacing: 4) {
            // Undo / Redo on left edge of pill (Noteful layout)
            Button { ink.undo(scope: page.scopeKey) } label: {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 30, height: 30)
                    .foregroundStyle(ink.canUndo(scope: page.scopeKey) ? palette.textPrimary : palette.textMuted.opacity(0.45))
            }
            .buttonStyle(.plain)
            .disabled(!ink.canUndo(scope: page.scopeKey))
            .help("Undo Ink (⌥⌘Z)")

            Button { ink.redo(scope: page.scopeKey) } label: {
                Image(systemName: "arrow.uturn.forward")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 30, height: 30)
                    .foregroundStyle(ink.canRedo(scope: page.scopeKey) ? palette.textPrimary : palette.textMuted.opacity(0.45))
            }
            .buttonStyle(.plain)
            .disabled(!ink.canRedo(scope: page.scopeKey))
            .help("Redo Ink (⇧⌥⌘Z)")

            Divider().frame(height: 18).padding(.horizontal, 2)

            // Pointer / Pan Hand Tool
            notefulToolOrb(
                icon: "hand.point.up.left",
                isSelected: ink.activeTool == .none,
                accentColor: palette.accent,
                help: "Pan & Select (Esc)"
            ) {
                ink.activeTool = .none
                ink.clearSelection()
            }

            // Core Drawing Instruments
            notefulToolOrb(
                icon: "pencil.tip",
                isSelected: ink.activeTool == .fountainPen,
                accentColor: ink.inkColor.color(for: page.paperTone.isDark ? .obsidian : .paperLight),
                help: "Fountain Pen (⌘⇧P)"
            ) {
                editingBoxID = nil
                ink.selectTool(.fountainPen)
            }

            notefulToolOrb(
                icon: "pencil.line",
                isSelected: ink.activeTool == .ballpointPen,
                accentColor: ink.inkColor.color(for: page.paperTone.isDark ? .obsidian : .paperLight),
                help: "Ballpoint Pen"
            ) {
                editingBoxID = nil
                ink.selectTool(.ballpointPen)
            }

            notefulToolOrb(
                icon: "pencil",
                isSelected: ink.activeTool == .pencil,
                accentColor: ink.inkColor.color(for: page.paperTone.isDark ? .obsidian : .paperLight),
                help: "Graphite Pencil"
            ) {
                editingBoxID = nil
                ink.selectTool(.pencil)
            }

            notefulToolOrb(
                icon: "highlighter",
                isSelected: ink.activeTool == .highlighter,
                accentColor: ink.inkColor.color(for: page.paperTone.isDark ? .obsidian : .paperLight),
                help: "Highlighter"
            ) {
                editingBoxID = nil
                ink.selectTool(.highlighter)
            }

            notefulToolOrb(
                icon: "eraser",
                isSelected: ink.activeTool == .eraser,
                accentColor: Color(hex: "#F43F5E"),
                help: "Eraser (⌘⇧E)"
            ) {
                editingBoxID = nil
                ink.selectTool(.eraser)
            }

            Divider().frame(height: 18).padding(.horizontal, 2)

            notefulToolOrb(
                icon: "lasso",
                isSelected: ink.activeTool == .lasso,
                accentColor: Color(hex: "#38BDF8"),
                help: "Lasso Select"
            ) {
                editingBoxID = nil
                ink.selectTool(.lasso)
            }

            notefulToolOrb(
                icon: "rectangle.dashed",
                isSelected: ink.activeTool == .tape,
                accentColor: Color(hex: ink.tapeColorHex),
                help: "Active-Recall Tape"
            ) {
                editingBoxID = nil
                ink.selectTool(.tape)
            }

            notefulToolOrb(
                icon: "laser.burst",
                isSelected: ink.activeTool == .laser,
                accentColor: ink.laserColor.swatchColor,
                help: "Laser Pointer (⌘⇧L)"
            ) {
                editingBoxID = nil
                ink.selectTool(.laser)
            }

            Divider().frame(height: 18).padding(.horizontal, 2)

            // Add Text / Code Box directly from Noteful Pill
            notefulToolOrb(
                icon: "textbox",
                isSelected: editingBoxID != nil,
                accentColor: palette.accent,
                help: "Insert Text / Code Box"
            ) {
                ink.activeTool = .none
                var createdID: UUID?
                store.updateCurrentPage(immediateSave: true) { p in
                    let newBox = NotebookTextBox(
                        layerId: p.activeLayerID,
                        x: min(p.width - 280, 96 + Double((p.textBoxes.count % 4) * 32)),
                        y: min(p.height - 140, 110 + Double((p.textBoxes.count % 4) * 32)),
                        text: "// Complexity: O(N log N)\n",
                        colorHex: "#38BDF8"
                    )
                    createdID = newBox.id
                    p.textBoxes.append(newBox)
                }
                editingBoxID = createdID
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)

        return ViewThatFits(in: .horizontal) {
            primaryRow
                .fixedSize(horizontal: true, vertical: false)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(palette.border.opacity(0.75), lineWidth: 1))
                .shadow(color: Color.black.opacity(workspace.themeMode.isDark ? 0.45 : 0.14), radius: 14, y: 6)

            ScrollView(.horizontal, showsIndicators: false) {
                primaryRow
            }
            .frame(maxWidth: max(220, stageSize.width - 24))
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(palette.border.opacity(0.75), lineWidth: 1))
            .shadow(color: Color.black.opacity(workspace.themeMode.isDark ? 0.45 : 0.14), radius: 14, y: 6)
        }
    }

    private func notefulToolOrb(
        icon: String,
        isSelected: Bool,
        accentColor: Color,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            withAnimation(.spring(response: 0.24, dampingFraction: 0.78)) {
                action()
            }
        } label: {
            Image(systemName: icon)
                .font(.system(size: 14, weight: isSelected ? .bold : .medium))
                .frame(width: 34, height: 32)
                .background(
                    Circle()
                        .fill(isSelected ? accentColor.opacity(0.22) : Color.clear)
                )
                .overlay(
                    Circle()
                        .stroke(isSelected ? accentColor : Color.clear, lineWidth: 1.6)
                )
                .foregroundStyle(isSelected ? accentColor : palette.textPrimary.opacity(0.85))
                .scaleEffect(isSelected ? 1.06 : 1.0)
        }
        .buttonStyle(.plain)
        .help(help)
    }

    // MARK: - 3. Pro Studio Contextual Sub-Pill (Hug-Content, Zero Dead Space)

    private func notefulContextualSubPill(page: NotebookPage) -> some View {
        let effectiveTheme: CPHThemeMode = page.paperTone.isDark ? .obsidian : .paperLight

        let barContent = HStack(spacing: 8) {
            switch ink.activeTool {
            case .fountainPen, .ballpointPen, .pencil, .highlighter:
                penSubBar(effectiveTheme: effectiveTheme)
            case .eraser:
                eraserSubBar(page: page)
            case .tape:
                tapeSubBar(page: page)
            case .lasso:
                lassoSubBar(page: page, effectiveTheme: effectiveTheme)
            case .laser:
                laserSubBar
            case .none:
                EmptyView()
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 34)

        return ViewThatFits(in: .horizontal) {
            barContent
                .fixedSize(horizontal: true, vertical: false)
                .modifier(ProStudioCapsuleModifier(theme: workspace.themeMode, elevated: true))
            ScrollView(.horizontal, showsIndicators: false) {
                barContent
            }
            .frame(maxWidth: max(220, stageSize.width - 28))
            .modifier(ProStudioCapsuleModifier(theme: workspace.themeMode, elevated: true))
        }
    }

    @ViewBuilder
    private func penSubBar(effectiveTheme: CPHThemeMode) -> some View {
        let sepColor = palette.border.opacity(0.85)
        HStack(spacing: 6) {
            ForEach(InkColorPreset.allCases) { preset in
                let selected = ink.inkColor == preset
                let swatch = preset.color(for: effectiveTheme)
                Button {
                    withAnimation(.snappy(duration: 0.14)) { ink.inkColor = preset }
                } label: {
                    Circle()
                        .fill(swatch)
                        .frame(width: 15, height: 15)
                        .padding(2.5)
                        .overlay(
                            Circle()
                                .stroke(
                                    selected ? (workspace.themeMode.isDark ? Color.white : palette.accent) : palette.border.opacity(0.5),
                                    lineWidth: selected ? 1.8 : 0.75
                                )
                        )
                }
                .buttonStyle(.plain)
                .help(preset.label)
            }
        }

        Rectangle().fill(sepColor).frame(width: 1, height: 14)

        HStack(spacing: 3) {
            ForEach(InkSizePreset.allCases) { sz in
                let selected = ink.inkSize == sz
                let dotDiameter: CGFloat = sz == .fine ? 4.5 : (sz == .medium ? 7.5 : 10.5)
                Button {
                    withAnimation(.snappy(duration: 0.14)) { ink.inkSize = sz }
                } label: {
                    Circle()
                        .fill(selected ? palette.accentInk : palette.textSecondary)
                        .frame(width: dotDiameter, height: dotDiameter)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(selected ? palette.accent : Color.clear))
                }
                .buttonStyle(.plain)
                .help("Stroke Width: \(sz.label)")
            }
            Text(verbatim: String(format: "%.1fpt", ink.inkSize.width(for: ink.activeTool)))
                .font(CPHFont.mono(10, weight: .semibold))
                .foregroundStyle(palette.textMuted)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.leading, 2)
        }

        Rectangle().fill(sepColor).frame(width: 1, height: 14)

        Button {
            withAnimation(.snappy(duration: 0.14)) { ink.shapeRecognitionEnabled.toggle() }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "square.on.circle")
                    .font(.system(size: 10.5, weight: .semibold))
                Text("Shape Snap")
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.horizontal, 9)
            .frame(height: 24)
            .background(Capsule().fill(ink.shapeRecognitionEnabled ? palette.accent : Color.clear))
            .overlay(
                Capsule().stroke(
                    ink.shapeRecognitionEnabled ? Color.clear : palette.border.opacity(0.85),
                    lineWidth: 0.85
                )
            )
            .foregroundStyle(ink.shapeRecognitionEnabled ? palette.accentInk : palette.textSecondary)
        }
        .buttonStyle(.plain)
        .help("Hold stroke end to snap lines, circles & rectangles")

        #if os(iOS)
        Rectangle().fill(sepColor).frame(width: 1, height: 14)
        Button {
            ink.pencilOnlyDraws.toggle()
        } label: {
            Image(systemName: "applepencil")
                .font(.system(size: 11, weight: .semibold))
                .frame(width: 24, height: 24)
                .background(Circle().fill(ink.pencilOnlyDraws ? palette.accent : Color.clear))
                .foregroundStyle(ink.pencilOnlyDraws ? palette.accentInk : palette.textSecondary)
        }
        .buttonStyle(.plain)
        .help(ink.pencilOnlyDraws ? "Apple Pencil Only (Finger Pans) — Tap to Draw with Finger" : "Draw with Finger Enabled — Tap for Apple Pencil Only")
        #endif
    }

    @ViewBuilder
    private func eraserSubBar(page: NotebookPage) -> some View {
        let sepColor = palette.border.opacity(0.85)
        let hasInkOrTape = !ink.strokes(for: page.scopeKey).isEmpty || !ink.tapes(for: page.scopeKey).isEmpty

        HStack(spacing: 2) {
            ForEach([InkEraserMode.stroke, InkEraserMode.partial], id: \.self) { mode in
                let active = ink.eraserMode == mode
                Button {
                    withAnimation(.snappy(duration: 0.14)) { ink.eraserMode = mode }
                } label: {
                    Text(mode == .stroke ? "Whole Stroke" : "Partial")
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 10)
                        .frame(height: 24)
                        .background(Capsule().fill(active ? palette.accent : Color.clear))
                        .foregroundStyle(active ? palette.accentInk : palette.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(
            Capsule().fill(workspace.themeMode.isDark ? Color.white.opacity(0.05) : Color.black.opacity(0.05))
        )

        Rectangle().fill(sepColor).frame(width: 1, height: 14)

        Button(role: .destructive) {
            ink.clearScope(page.scopeKey)
            workspace.showToast("Cleared page ink & tape", kind: .info)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "trash")
                    .font(.system(size: 10.5, weight: .semibold))
                Text("Clear Page")
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.horizontal, 9)
            .frame(height: 24)
            .background(Capsule().fill(hasInkOrTape ? Color.red.opacity(0.14) : Color.clear))
            .overlay(
                Capsule().stroke(hasInkOrTape ? Color.red.opacity(0.45) : palette.border.opacity(0.5), lineWidth: 0.85)
            )
            .foregroundStyle(hasInkOrTape ? Color.red.opacity(0.92) : palette.textMuted.opacity(0.45))
        }
        .buttonStyle(.plain)
        .disabled(!hasInkOrTape)
    }

    @ViewBuilder
    private func tapeSubBar(page: NotebookPage) -> some View {
        let sepColor = palette.border.opacity(0.85)
        HStack(spacing: 6) {
            ForEach(["#D97706", "#3B82F6", "#10B981", "#E11D48"], id: \.self) { hex in
                let selected = ink.tapeColorHex.uppercased() == hex.uppercased()
                Button {
                    withAnimation(.snappy(duration: 0.14)) { ink.tapeColorHex = hex }
                } label: {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color(hex: hex))
                        .frame(width: 18, height: 12)
                        .padding(2)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .stroke(selected ? (workspace.themeMode.isDark ? Color.white : palette.accent) : Color.clear, lineWidth: 1.5)
                        )
                }
                .buttonStyle(.plain)
            }
        }

        Rectangle().fill(sepColor).frame(width: 1, height: 14)

        Text("Drag to cover · Tap to reveal")
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(palette.textMuted)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)

        if !ink.tapes(for: page.scopeKey).isEmpty {
            Rectangle().fill(sepColor).frame(width: 1, height: 14)
            Button("Reveal All") { ink.setAllTapesRevealed(true, scope: page.scopeKey) }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 8)
                .frame(height: 24)
                .background(Capsule().fill(palette.surface))
                .overlay(Capsule().stroke(palette.border, lineWidth: 0.85))
                .foregroundStyle(palette.textPrimary)

            Button("Hide All") { ink.setAllTapesRevealed(false, scope: page.scopeKey) }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 8)
                .frame(height: 24)
                .background(Capsule().fill(palette.surface))
                .overlay(Capsule().stroke(palette.border, lineWidth: 0.85))
                .foregroundStyle(palette.textSecondary)
        }
    }

    @ViewBuilder
    private func lassoSubBar(page: NotebookPage, effectiveTheme: CPHThemeMode) -> some View {
        let sepColor = palette.border.opacity(0.85)
        Text(verbatim: "\(ink.selectedStrokeIDs.count) selected")
            .font(CPHFont.mono(11, weight: .semibold))
            .foregroundStyle(palette.textPrimary)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)

        if !ink.selectedStrokeIDs.isEmpty {
            Rectangle().fill(sepColor).frame(width: 1, height: 14)
            HStack(spacing: 5) {
                ForEach(InkColorPreset.allCases) { preset in
                    Button {
                        ink.recolorSelectedStrokes(preset, scope: page.scopeKey)
                    } label: {
                        Circle()
                            .fill(preset.color(for: effectiveTheme))
                            .frame(width: 14, height: 14)
                            .overlay(Circle().stroke(palette.border.opacity(0.6), lineWidth: 0.75))
                    }
                    .buttonStyle(.plain)
                    .help("Recolor to \(preset.label)")
                }
            }

            Rectangle().fill(sepColor).frame(width: 1, height: 14)

            Button { ink.duplicateSelectedStrokes(scope: page.scopeKey) } label: {
                Image(systemName: "plus.square.on.square")
                    .font(.system(size: 11.5, weight: .semibold))
                    .frame(width: 24, height: 24)
                    .foregroundStyle(palette.textPrimary)
            }
            .buttonStyle(.plain)
            .help("Duplicate Selected Strokes")

            Button(role: .destructive) { ink.deleteSelectedStrokes(scope: page.scopeKey) } label: {
                Image(systemName: "trash")
                    .font(.system(size: 11.5, weight: .semibold))
                    .frame(width: 24, height: 24)
                    .foregroundStyle(Color.red.opacity(0.9))
            }
            .buttonStyle(.plain)
            .help("Delete Selected Strokes")

            Button("Deselect") { ink.clearSelection() }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(palette.textMuted)
        } else {
            Rectangle().fill(sepColor).frame(width: 1, height: 14)
            Text("Circle strokes to move, recolor or delete")
                .font(.system(size: 11, weight: .medium))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(palette.textMuted)
        }
    }

    @ViewBuilder
    private var laserSubBar: some View {
        let sepColor = palette.border.opacity(0.85)
        HStack(spacing: 7) {
            ForEach(LaserColorPreset.allCases) { preset in
                let selected = ink.laserColor == preset
                Button {
                    withAnimation(.snappy(duration: 0.14)) { ink.laserColor = preset }
                } label: {
                    Circle()
                        .fill(preset.swatchColor)
                        .frame(width: 15, height: 15)
                        .padding(2.5)
                        .overlay(
                            Circle()
                                .stroke(selected ? Color.white : Color.clear, lineWidth: 1.8)
                        )
                        .shadow(color: selected ? preset.haloColor.opacity(0.65) : .clear, radius: 4)
                }
                .buttonStyle(.plain)
            }
        }

        Rectangle().fill(sepColor).frame(width: 1, height: 14)

        HStack(spacing: 4) {
            Image(systemName: "sparkles")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(ink.laserColor.swatchColor)
            Text("Laser · Auto-Fade")
                .font(.system(size: 11, weight: .medium))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(palette.textSecondary)
        }
    }

    // MARK: - 4. GPU-Accelerated Paper Stage

    @ViewBuilder
    private func notebookPageStage(page: NotebookPage) -> some View {
        let hiddenIDs = Set(page.layers.filter { !$0.isVisible }.map(\.id))
        let lockedIDs = Set(page.layers.filter(\.isLocked).map(\.id))
        let cachedPDFImage: CGImage? = page.pdfAssetKey.flatMap {
            store.renderedPDFImage(for: $0, index: page.pdfPageIndex ?? 0, width: page.width, height: page.height)
        }

        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                // Dedicated Paper & Cards Layer (BELOW WorldInkOverlayView so pan/pinch gestures never cancel ink strokes!)
                ZStack(alignment: .topLeading) {
                    Color.clear
                        .contentShape(Rectangle())

                    #if os(macOS)
                    MacCanvasScrollMonitorView(
                        onScrollPan: { delta in
                            handlePanDelta(delta, page: page)
                        },
                        onScrollZoom: { delta, anchor in
                            applyAnchoredZoom(delta: delta, anchor: anchor)
                        }
                    )
                    #endif

                    // Realistic Noteful Double-Shadow Paper Sheet (GPU-scaled for silky 120Hz pan/zoom)
                    ZStack(alignment: .topLeading) {
                        PaperSheetView(page: page, cachedPDFImage: cachedPDFImage)
                            .drawingGroup(opaque: true)
                            .onTapGesture {
                                if editingBoxID != nil {
                                    editingBoxID = nil
                                    store.save()
                                }
                            }

                        #if os(iOS)
                        if store.useNativePencilKitOnIPad {
                            ForEach(page.layers) { layer in
                                if layer.isVisible {
                                    let isActive = layer.id == page.activeLayerID && !layer.isLocked
                                    PencilKitCanvasRepresentable(
                                        drawingData: Binding(
                                            get: { layer.pkDrawingData },
                                            set: { newData in
                                                store.updateCurrentPage { p in
                                                    if let idx = p.layers.firstIndex(where: { $0.id == layer.id }) {
                                                        p.layers[idx].pkDrawingData = newData
                                                    }
                                                }
                                            }
                                        ),
                                        isInteractive: isActive,
                                        pencilOnlyDraws: ink.pencilOnlyDraws,
                                        showSystemToolPicker: isActive && ink.activeTool == .none,
                                        onDrawingCommitted: { _ in },
                                        onDoubleTapPencil: { ink.togglePencilEraser() }
                                    )
                                    .opacity(layer.opacity)
                                    .allowsHitTesting(isActive)
                                }
                            }
                        }
                        #endif

                        ForEach(page.textBoxes) { box in
                            if !hiddenIDs.contains(box.layerId) {
                                textBoxCard(
                                    box: box,
                                    isDarkPaper: page.paperTone.isDark,
                                    isLocked: lockedIDs.contains(box.layerId),
                                    zoom: viewportTransform.zoom
                                )
                            }
                        }

                        ForEach(page.snapshots) { card in
                            if !hiddenIDs.contains(card.layerId) {
                                snapshotCardView(
                                    card: card,
                                    isLocked: lockedIDs.contains(card.layerId),
                                    zoom: viewportTransform.zoom
                                )
                            }
                        }
                    }
                    .frame(width: CGFloat(page.width), height: CGFloat(page.height))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .background {
                        // Static shadow layer decoupled from dynamic text/snapshot subviews -> zero per-frame offscreen re-blur!
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(page.paperTone.backgroundColor)
                            .shadow(color: Color.black.opacity(workspace.themeMode.isDark ? 0.45 : 0.16), radius: 16, y: 8)
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(page.paperTone.isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.08), lineWidth: 0.75)
                    )
                    .scaleEffect(viewportTransform.zoom, anchor: .topLeading)
                    .offset(x: viewportTransform.pan.width, y: viewportTransform.pan.height)

                    // Top Pull-to-Previous-Page Card & Bottom Pull-to-Next/Add-Page Continuation Card
                    if let nb = store.currentNotebook {
                        scrollTopContinuationCard(notebook: nb, page: page)
                        scrollBottomContinuationCard(notebook: nb, page: page)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 5)
                        .onChanged { value in
                            guard (ink.activeTool == .none || (ink.pencilOnlyDraws && !ink.isActivelyDrawingWithPencil)), editingBoxID == nil else { return }
                            let dx = value.translation.width - lastPanDrag.width
                            let dy = value.translation.height - lastPanDrag.height
                            lastPanDrag = value.translation
                            handlePanDelta(CGSize(width: dx, height: dy), page: page)
                        }
                        .onEnded { _ in
                            lastPanDrag = .zero
                            if topPullAccumulator > 0 && topPullAccumulator < 90 {
                                withAnimation(.snappy(duration: 0.2)) { topPullAccumulator = 0 }
                            }
                            if bottomPullAccumulator > 0 && bottomPullAccumulator < 90 {
                                withAnimation(.snappy(duration: 0.2)) { bottomPullAccumulator = 0 }
                            }
                        }
                )
                #if os(iOS)
                .simultaneousGesture(
                    MagnifyGesture()
                        .onChanged { val in
                            guard !isZoomLocked else { return }
                            if basePinchZoom == nil { basePinchZoom = viewportTransform.zoom }
                            let target = min(4.0, max(0.3, (basePinchZoom ?? 1.0) * val.magnification))
                            let anchor = CGPoint(x: geo.size.width * 0.5, y: geo.size.height * 0.5)
                            let worldBefore = viewportTransform.screenToWorld(anchor)
                            viewportTransform.zoom = target
                            viewportTransform.pan = CGSize(
                                width: (geo.size.width - CGFloat(page.width) * target) * 0.5,
                                height: anchor.y - worldBefore.y * target
                            )
                        }
                        .onEnded { _ in basePinchZoom = nil }
                )
                #endif

                // World-Space Vector Ink, Pencil, Highlighter, Tape & 120Hz Laser Overlay (SIBLING ABOVE pan/zoom layer!)
                WorldInkOverlayView(
                    ink: ink,
                    scope: page.scopeKey,
                    theme: page.paperTone.isDark ? (workspace.themeMode == .graphite ? .graphite : .obsidian) : .paperLight,
                    transform: viewportTransform,
                    hiddenLayerIDs: hiddenIDs,
                    lockedLayerIDs: lockedIDs,
                    activeLayerID: page.activeLayerID,
                    layerOrder: page.layers.map(\.id),
                    layerOpacities: Dictionary(uniqueKeysWithValues: page.layers.map { ($0.id, $0.opacity) }),
                    onScrollPan: { delta in
                        handlePanDelta(delta, page: page)
                    },
                    onScrollPanEnded: {
                        if topPullAccumulator > 0 && topPullAccumulator < 90 {
                            withAnimation(.snappy(duration: 0.2)) { topPullAccumulator = 0 }
                        }
                        if bottomPullAccumulator > 0 && bottomPullAccumulator < 90 {
                            withAnimation(.snappy(duration: 0.2)) { bottomPullAccumulator = 0 }
                        }
                    },
                    onScrollZoom: { delta, anchor in
                        applyAnchoredZoom(delta: delta, anchor: anchor)
                    }
                )
                .allowsHitTesting(ink.activeTool != .none)
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            .clipped()
            .coordinateSpace(name: "notebookStage")
            .onAppear {
                stageSize = geo.size
                if !hasFittedInitialPage {
                    fitPageToWidth(size: geo.size, page: page)
                    hasFittedInitialPage = true
                }
            }
            .onChange(of: geo.size) { _, newSize in
                stageSize = newSize
                let scaledW = CGFloat(page.width) * viewportTransform.zoom
                viewportTransform.pan.width = (newSize.width - scaledW) * 0.5
            }
        }
    }

    private func handlePanDelta(_ delta: CGSize, page: NotebookPage) {
        let scaledW = CGFloat(page.width) * viewportTransform.zoom
        let scaledH = CGFloat(page.height) * viewportTransform.zoom
        let hasPrevPage = store.selectedPageIndex > 0

        // Vertical-only scrolling: keep page locked horizontally centered (never moves left/right)
        viewportTransform.pan.width = (stageSize.width - scaledW) * 0.5

        let topRestY: CGFloat = 24
        let bottomRestY: CGFloat = min(topRestY, stageSize.height - scaledH - 28)
        let maxTopPanY: CGFloat = topRestY + (hasPrevPage ? 120 : 32)
        let minBottomPanY: CGFloat = bottomRestY - 125

        let rawPanY = viewportTransform.pan.height + delta.height
        let clampedPanY = min(maxTopPanY, max(minBottomPanY, rawPanY))
        viewportTransform.pan.height = clampedPanY

        let triggerThreshold: CGFloat = 90
        let now = Date()
        let cooldownReady = now.timeIntervalSince(lastAutoPageTrigger) > 0.55

        // Scroll DOWN (delta.height < 0): advance to next page or append new page at bottom edge
        if delta.height < 0 {
            topPullAccumulator = max(0, topPullAccumulator - abs(delta.height) * 1.8)
            if clampedPanY <= bottomRestY + 8 {
                bottomPullAccumulator = min(triggerThreshold + 24, bottomPullAccumulator + abs(delta.height))
                if bottomPullAccumulator >= triggerThreshold && cooldownReady {
                    lastAutoPageTrigger = now
                    bottomPullAccumulator = 0
                    topPullAccumulator = 0
                    pendingLandAtBottom = false
                    if let nb = store.currentNotebook {
                        if store.selectedPageIndex + 1 < nb.pages.count {
                            store.selectedPageIndex += 1
                        } else {
                            store.addPage()
                            workspace.showToast("Added Page \(store.currentNotebook?.pages.count ?? 1)", kind: .success)
                        }
                    }
                }
            }
        }
        // Scroll UP (delta.height > 0): go back to previous page at top edge (landing at its bottom)
        else if delta.height > 0 {
            bottomPullAccumulator = max(0, bottomPullAccumulator - delta.height * 1.8)
            if hasPrevPage && clampedPanY >= topRestY - 8 {
                topPullAccumulator = min(triggerThreshold + 24, topPullAccumulator + delta.height)
                if topPullAccumulator >= triggerThreshold && cooldownReady {
                    lastAutoPageTrigger = now
                    topPullAccumulator = 0
                    bottomPullAccumulator = 0
                    pendingLandAtBottom = true
                    store.selectedPageIndex -= 1
                }
            }
        }
    }

    @ViewBuilder
    private func scrollTopContinuationCard(notebook: NotebookDocument, page: NotebookPage) -> some View {
        if store.selectedPageIndex > 0 {
            let scaledW = CGFloat(page.width) * viewportTransform.zoom
            let centerX = viewportTransform.pan.width + scaledW * 0.5
            let cardY = viewportTransform.pan.height - 46
            let progress = min(1.0, max(0.0, topPullAccumulator / 90.0))

            if cardY > -70 && cardY < stageSize.height + 60 {
                Button {
                    lastAutoPageTrigger = Date()
                    topPullAccumulator = 0
                    bottomPullAccumulator = 0
                    pendingLandAtBottom = true
                    store.selectedPageIndex -= 1
                } label: {
                    VStack(spacing: 5) {
                        HStack(spacing: 7) {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.accent)
                            Text("Previous Page \(store.selectedPageIndex)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(palette.textPrimary)
                        }
                        Text("Scroll up further or click to go to previous page")
                            .font(.caption2)
                            .foregroundStyle(palette.textMuted)
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(palette.border.opacity(0.5))
                                .frame(width: 150, height: 4)
                            Capsule()
                                .fill(palette.accent)
                                .frame(width: max(progress > 0.02 ? 8 : 0, 150 * progress), height: 4)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(progress > 0.15 ? palette.accent : palette.border.opacity(0.75), lineWidth: progress > 0.15 ? 1.5 : 1)
                    )
                }
                .buttonStyle(.plain)
                .position(x: centerX, y: cardY)
            }
        }
    }

    @ViewBuilder
    private func scrollBottomContinuationCard(notebook: NotebookDocument, page: NotebookPage) -> some View {
        let scaledW = CGFloat(page.width) * viewportTransform.zoom
        let scaledH = CGFloat(page.height) * viewportTransform.zoom
        let centerX = viewportTransform.pan.width + scaledW * 0.5
        let topY = viewportTransform.pan.height + scaledH + 22
        let isLastPage = store.selectedPageIndex >= notebook.pages.count - 1
        let progress = min(1.0, max(0.0, bottomPullAccumulator / 90.0))

        // Only render when near/within visible stage vertically
        if topY < stageSize.height + 120 && topY > -80 {
            Button {
                lastAutoPageTrigger = Date()
                bottomPullAccumulator = 0
                topPullAccumulator = 0
                pendingLandAtBottom = false
                if isLastPage {
                    store.addPage()
                    workspace.showToast("Added Page \(store.currentNotebook?.pages.count ?? 1)", kind: .success)
                } else {
                    store.selectedPageIndex += 1
                }
            } label: {
                VStack(spacing: 6) {
                    HStack(spacing: 8) {
                        Image(systemName: isLastPage ? "plus.circle.fill" : "arrow.down.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.accent)
                        Text(isLastPage ? "Add Page \(notebook.pages.count + 1) & Keep Scrolling" : "Continue to Page \(store.selectedPageIndex + 2)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                    }
                    Text(isLastPage ? "Scroll down further or click to append a new fixed-size page" : "Scroll down further or click to go to the next page")
                        .font(.caption2)
                        .foregroundStyle(palette.textMuted)

                    // Pull progress indicator bar
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(palette.border.opacity(0.5))
                            .frame(width: 160, height: 4)
                        Capsule()
                            .fill(palette.accent)
                            .frame(width: max(progress > 0.02 ? 8 : 0, 160 * progress), height: 4)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(progress > 0.15 ? palette.accent : palette.border.opacity(0.75), lineWidth: progress > 0.15 ? 1.5 : 1)
                )
            }
            .buttonStyle(.plain)
            .position(x: centerX, y: topY + 34)
        }
    }

    private func applyAnchoredZoom(delta: CGFloat, anchor: CGPoint) {
        guard !isZoomLocked else { return }
        let oldZoom = viewportTransform.zoom
        let factor = max(0.5, min(1.8, 1.0 + delta))
        let newZoom = min(4.0, max(0.3, oldZoom * factor))
        guard abs(newZoom - oldZoom) > 0.0005 else { return }
        let worldPt = viewportTransform.screenToWorld(anchor)
        viewportTransform.zoom = newZoom
        let pageW = CGFloat(store.currentPage?.width ?? 820) * newZoom
        viewportTransform.pan = CGSize(
            width: (stageSize.width - pageW) * 0.5,
            height: anchor.y - worldPt.y * newZoom
        )
    }

    private func setExactZoom(_ target: CGFloat, lockAfter: Bool = false) {
        let clamped = min(4.0, max(0.3, target))
        let anchor = CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5)
        let worldPt = viewportTransform.screenToWorld(anchor)
        viewportTransform.zoom = clamped
        let pageW = CGFloat(store.currentPage?.width ?? 820) * clamped
        viewportTransform.pan = CGSize(
            width: (stageSize.width - pageW) * 0.5,
            height: anchor.y - worldPt.y * clamped
        )
        if lockAfter {
            isZoomLocked = true
            workspace.showToast("Zoom locked at \(Int((clamped * 100).rounded()))%", kind: .info)
        }
    }

    private func alignPageTopPreservingZoom(size: CGSize, page: NotebookPage) {
        alignPagePreservingZoom(size: size, page: page, atBottom: false)
    }

    private func alignPagePreservingZoom(size: CGSize, page: NotebookPage, atBottom: Bool) {
        let z = viewportTransform.zoom
        let scaledH = CGFloat(page.height) * z
        let topY: CGFloat = 24
        let y = atBottom ? min(topY, size.height - scaledH - 28) : topY
        viewportTransform.pan = CGSize(
            width: (size.width - CGFloat(page.width) * z) * 0.5,
            height: y
        )
    }

    private func fitPageToView(size: CGSize, page: NotebookPage) {
        guard !isZoomLocked else { return }
        let padX: CGFloat = isCompactStage ? 20 : 56
        let padY: CGFloat = 64
        let zw = max(0.25, (size.width - padX) / max(1, CGFloat(page.width)))
        let zh = max(0.25, (size.height - padY) / max(1, CGFloat(page.height)))
        let z = min(1.5, max(0.32, min(zw, zh)))
        viewportTransform.zoom = z
        viewportTransform.pan = CGSize(
            width: (size.width - CGFloat(page.width) * z) * 0.5,
            height: max(24, (size.height - CGFloat(page.height) * z) * 0.5)
        )
    }

    private func fitPageToWidth(size: CGSize, page: NotebookPage, atBottom: Bool = false) {
        guard !isZoomLocked else {
            alignPagePreservingZoom(size: size, page: page, atBottom: atBottom)
            return
        }
        let padX: CGFloat = isCompactStage ? 20 : 68
        let zw = (size.width - padX) / max(1, CGFloat(page.width))
        let z = min(1.35, max(0.35, zw))
        let scaledH = CGFloat(page.height) * z
        let topY: CGFloat = 24
        let y = atBottom ? min(topY, size.height - scaledH - 28) : topY
        viewportTransform.zoom = z
        viewportTransform.pan = CGSize(
            width: (size.width - CGFloat(page.width) * z) * 0.5,
            height: y
        )
    }

    // MARK: - 5. Rich Editable Text / Code Card

    private func textBoxCard(box: NotebookTextBox, isDarkPaper: Bool, isLocked: Bool, zoom: CGFloat) -> some View {
        let isEditing = editingBoxID == box.id
        let paperTextColor = isDarkPaper ? Color(hex: "#F4F4F6") : Color(hex: "#111827")
        let cardAccent = Color(hex: box.colorHex)
        let cardSurface = isDarkPaper ? Color(hex: "#16171C").opacity(0.92) : Color.white.opacity(0.95)
        let cardBorder = isEditing
            ? cardAccent.opacity(0.85)
            : (isDarkPaper ? Color.white.opacity(0.12) : Color.black.opacity(0.12))

        // Dynamic compact editor height based on line count (prevents TextEditor from stretching to fill the page!)
        let approxCharsPerLine = max(16.0, (box.width - 36.0) / max(6.5, box.fontSize * 0.62))
        let visualLines = box.text
            .split(separator: "\n", omittingEmptySubsequences: false)
            .reduce(0) { acc, line in
                acc + max(1, Int(ceil(Double(line.count) / approxCharsPerLine)))
            }
        let editorHeight = max(72, min(420, CGFloat(max(3, visualLines + 1)) * CGFloat(box.fontSize * 1.48) + 18))

        return VStack(alignment: .leading, spacing: isEditing ? 8 : 4) {
            if isEditing && !isLocked {
                // Sleek Editing Micro-Header
                HStack(spacing: 6) {
                    // Accent Color Dots
                    HStack(spacing: 4) {
                        ForEach(cardSwatches, id: \.self) { hex in
                            let selected = box.colorHex.uppercased() == hex.uppercased()
                            Button {
                                store.updateCurrentPage { p in
                                    if let idx = p.textBoxes.firstIndex(where: { $0.id == box.id }) {
                                        p.textBoxes[idx].colorHex = hex
                                    }
                                }
                            } label: {
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 11, height: 11)
                                    .padding(1.5)
                                    .overlay(
                                        Circle().stroke(selected ? paperTextColor : Color.clear, lineWidth: 1.3)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Spacer(minLength: 4)

                    // Unified Typography Controls Pill (A- · size · A+ | Mono | Width)
                    HStack(spacing: 2) {
                        Button {
                            store.updateCurrentPage { p in
                                if let idx = p.textBoxes.firstIndex(where: { $0.id == box.id }) {
                                    p.textBoxes[idx].fontSize = max(10, p.textBoxes[idx].fontSize - 1)
                                }
                            }
                        } label: {
                            Text("A-")
                                .font(CPHFont.mono(9.5, weight: .semibold))
                                .padding(.horizontal, 5)
                                .frame(height: 20)
                        }
                        .buttonStyle(.plain)

                        Text(verbatim: "\(Int(box.fontSize))")
                            .font(CPHFont.mono(9.5, weight: .medium))
                            .foregroundStyle(paperTextColor.opacity(0.6))
                            .frame(minWidth: 18)

                        Button {
                            store.updateCurrentPage { p in
                                if let idx = p.textBoxes.firstIndex(where: { $0.id == box.id }) {
                                    p.textBoxes[idx].fontSize = min(28, p.textBoxes[idx].fontSize + 1)
                                }
                            }
                        } label: {
                            Text("A+")
                                .font(CPHFont.mono(9.5, weight: .semibold))
                                .padding(.horizontal, 5)
                                .frame(height: 20)
                        }
                        .buttonStyle(.plain)

                        Rectangle().fill(cardBorder).frame(width: 1, height: 11).padding(.horizontal, 2)

                        Button {
                            store.updateCurrentPage { p in
                                if let idx = p.textBoxes.firstIndex(where: { $0.id == box.id }) {
                                    p.textBoxes[idx].isMonospace.toggle()
                                }
                            }
                        } label: {
                            Text(box.isMonospace ? "Mono" : "Sans")
                                .font(CPHFont.mono(9.5, weight: .semibold))
                                .padding(.horizontal, 5)
                                .frame(height: 20)
                        }
                        .buttonStyle(.plain)

                        Rectangle().fill(cardBorder).frame(width: 1, height: 11).padding(.horizontal, 2)

                        Button {
                            store.updateCurrentPage { p in
                                if let idx = p.textBoxes.firstIndex(where: { $0.id == box.id }) {
                                    let w = p.textBoxes[idx].width
                                    p.textBoxes[idx].width = w >= 480 ? 260 : w + 80
                                }
                            }
                        } label: {
                            Image(systemName: "arrow.left.and.right")
                                .font(.system(size: 9, weight: .semibold))
                                .padding(.horizontal, 5)
                                .frame(height: 20)
                        }
                        .buttonStyle(.plain)
                        .help("Cycle Box Width")
                    }
                    .foregroundStyle(paperTextColor.opacity(0.85))
                    .padding(.horizontal, 3)
                    .background(
                        Capsule().fill(isDarkPaper ? Color.white.opacity(0.06) : Color.black.opacity(0.05))
                    )

                    Button {
                        editingBoxID = nil
                        store.save()
                    } label: {
                        Text("Done")
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 9)
                            .frame(height: 20)
                            .background(Capsule().fill(palette.accent))
                            .foregroundStyle(palette.accentInk)
                    }
                    .buttonStyle(.plain)

                    Button {
                        editingBoxID = nil
                        store.updateCurrentPage(immediateSave: true) { p in
                            p.textBoxes.removeAll { $0.id == box.id }
                        }
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Color.red.opacity(0.85))
                            .frame(width: 20, height: 20)
                    }
                    .buttonStyle(.plain)
                    .help("Delete Text Box")
                }

                Divider().opacity(0.35)

                TextEditor(text: Binding(
                    get: { box.text },
                    set: { newText in
                        store.updateCurrentPage { p in
                            if let idx = p.textBoxes.firstIndex(where: { $0.id == box.id }) {
                                p.textBoxes[idx].text = newText
                            }
                        }
                    }
                ))
                .font(box.isMonospace ? CPHFont.mono(CGFloat(box.fontSize)) : CPHFont.ui(CGFloat(box.fontSize)))
                .foregroundStyle(paperTextColor)
                .frame(height: editorHeight)
                .scrollContentBackground(.hidden)
            } else {
                // Clean Minimal Idle Typography Card
                HStack(spacing: 6) {
                    Circle()
                        .fill(cardAccent)
                        .frame(width: 6, height: 6)
                    Text(box.isMonospace ? "Code" : "Note")
                        .font(CPHFont.mono(9.5, weight: .semibold))
                        .foregroundStyle(paperTextColor.opacity(0.48))
                    Spacer()
                    if !isLocked {
                        Button { editingBoxID = box.id } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(paperTextColor.opacity(0.55))
                                .frame(width: 18, height: 18)
                        }
                        .buttonStyle(.plain)
                        .help("Edit Note")

                        Button {
                            store.updateCurrentPage(immediateSave: true) { p in
                                p.textBoxes.removeAll { $0.id == box.id }
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(paperTextColor.opacity(0.45))
                                .frame(width: 18, height: 18)
                        }
                        .buttonStyle(.plain)
                        .help("Delete Note")
                    }
                }

                Text(box.text.isEmpty ? "Double-click to type…" : box.text)
                    .font(box.isMonospace ? CPHFont.mono(CGFloat(box.fontSize)) : CPHFont.ui(CGFloat(box.fontSize)))
                    .foregroundStyle(box.text.isEmpty ? paperTextColor.opacity(0.35) : paperTextColor)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .onTapGesture(count: 2) {
                        if !isLocked { editingBoxID = box.id }
                    }
            }
        }
        .padding(.leading, 13)
        .padding(.trailing, 10)
        .padding(.vertical, 9)
        .frame(width: CGFloat(box.width), alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(cardSurface)
        )
        .overlay(alignment: .leading) {
            UnevenRoundedRectangle(
                topLeadingRadius: 9,
                bottomLeadingRadius: 9,
                bottomTrailingRadius: 0,
                topTrailingRadius: 0,
                style: .continuous
            )
            .fill(cardAccent.opacity(isEditing ? 0.95 : 0.72))
            .frame(width: 3)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .stroke(cardBorder, lineWidth: isEditing ? 1.25 : 0.85)
        )
        .shadow(
            color: Color.black.opacity(isEditing ? (isDarkPaper ? 0.35 : 0.12) : (isDarkPaper ? 0.18 : 0.05)),
            radius: isEditing ? 10 : 4,
            y: isEditing ? 4 : 2
        )
        .offset(x: CGFloat(box.x), y: CGFloat(box.y))
        .gesture(
            DragGesture(coordinateSpace: .named("notebookStage"))
                .onChanged { val in
                    guard !isLocked && !isEditing else { return }
                    let dx = val.translation.width - activeDragTranslation.width
                    let dy = val.translation.height - activeDragTranslation.height
                    activeDragTranslation = val.translation
                    store.updateCurrentPage { p in
                        if let idx = p.textBoxes.firstIndex(where: { $0.id == box.id }) {
                            p.textBoxes[idx].x += Double(dx / max(0.2, zoom))
                            p.textBoxes[idx].y += Double(dy / max(0.2, zoom))
                        }
                    }
                }
                .onEnded { _ in
                    activeDragTranslation = .zero
                    store.save()
                }
        )
    }

    private func snapshotCardView(card: NotebookSnapshotCard, isLocked: Bool, zoom: CGFloat) -> some View {
        let w = CGFloat(card.width)
        let h = CGFloat(card.height)
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(card.title, systemImage: card.sourceModule.symbolName)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(palette.accent)
                Spacer()
                Button("Open") { workspace.activeModule = card.sourceModule }
                    .buttonStyle(.bordered).controlSize(.mini)
                if !isLocked {
                    Button {
                        store.updateCurrentPage(immediateSave: true) { p in
                            p.snapshots.removeAll { $0.id == card.id }
                        }
                    } label: { Image(systemName: "xmark").font(.caption2) }
                    .buttonStyle(.plain)
                }
            }
            if let img = decodedPlatformImage(from: card.pngData) {
                img.resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 6))
            } else {
                Text(card.summary).font(CPHFont.mono(11)).foregroundStyle(palette.textSecondary)
            }
        }
        .padding(8)
        .frame(width: w, height: h)
        .background(palette.surface.opacity(0.95), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(palette.border, lineWidth: 1))
        .offset(x: CGFloat(card.x), y: CGFloat(card.y))
        .gesture(
            DragGesture(coordinateSpace: .named("notebookStage"))
                .onChanged { val in
                    guard !isLocked else { return }
                    let dx = val.translation.width - activeDragTranslation.width
                    let dy = val.translation.height - activeDragTranslation.height
                    activeDragTranslation = val.translation
                    store.updateCurrentPage { p in
                        if let idx = p.snapshots.firstIndex(where: { $0.id == card.id }) {
                            p.snapshots[idx].x += Double(dx / max(0.2, zoom))
                            p.snapshots[idx].y += Double(dy / max(0.2, zoom))
                        }
                    }
                }
                .onEnded { _ in
                    activeDragTranslation = .zero
                    store.save()
                }
        )
    }

    private func decodedPlatformImage(from data: Data) -> Image? {
        guard !data.isEmpty else { return nil }
        #if canImport(UIKit)
        if let ui = UIImage(data: data) { return Image(uiImage: ui) }
        #elseif canImport(AppKit)
        if let ns = NSImage(data: data) { return Image(nsImage: ns) }
        #endif
        return nil
    }

    // MARK: - 6. Minimalist Floating Bottom Pills (Page Pill + Zoom/∑ Pill)

    private func notefulPagePill(notebook: NotebookDocument, page: NotebookPage) -> some View {
        HStack(spacing: 6) {
            Button {
                if store.selectedPageIndex > 0 { store.selectedPageIndex -= 1 }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.borderless)
            .disabled(store.selectedPageIndex <= 0)

            Button {
                isPageOverviewPresented = true
            } label: {
                HStack(spacing: 4) {
                    if page.isBookmarked {
                        Image(systemName: "bookmark.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(Color(hex: "#F59E0B"))
                    }
                    Text("\(store.selectedPageIndex + 1) of \(notebook.pages.count)")
                        .font(CPHFont.mono(11, weight: .semibold))
                }
            }
            .buttonStyle(.plain)
            .help("Open Page Overview")

            Button {
                if store.selectedPageIndex < notebook.pages.count - 1 { store.selectedPageIndex += 1 }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.borderless)
            .disabled(store.selectedPageIndex >= notebook.pages.count - 1)

            Divider().frame(height: 12)

            Button {
                store.addPage()
            } label: {
                Image(systemName: "plus")
                    .font(.caption.weight(.bold))
            }
            .buttonStyle(.borderless)
            .help("Add Page")
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(palette.border.opacity(0.75), lineWidth: 0.9))
        .shadow(color: Color.black.opacity(0.18), radius: 8, y: 3)
    }

    private var notefulBottomRightCluster: some View {
        HStack(spacing: 8) {
            if isMathBarExpanded {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(cpSymbols, id: \.self) { sym in
                            Button(sym) {
                                if let boxID = editingBoxID {
                                    store.updateCurrentPage { p in
                                        if let idx = p.textBoxes.firstIndex(where: { $0.id == boxID }) {
                                            p.textBoxes[idx].text += sym
                                        }
                                    }
                                } else {
                                    PlatformClipboard.copy(sym)
                                    workspace.showToast("Copied \(sym)")
                                }
                            }
                            .buttonStyle(.plain)
                            .font(CPHFont.mono(11, weight: .medium))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(palette.surfaceElevated, in: Capsule())
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                }
                .frame(maxWidth: max(110, min(360, stageSize.width - 360)))
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(palette.border.opacity(0.75), lineWidth: 0.9))
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }

            Button {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                    isMathBarExpanded.toggle()
                }
            } label: {
                Text("∑")
                    .font(CPHFont.mono(13, weight: .bold))
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(isMathBarExpanded ? palette.accent : Color.clear))
                    .foregroundStyle(isMathBarExpanded ? Color.white : palette.textPrimary)
            }
            .buttonStyle(.plain)
            .background(.ultraThinMaterial, in: Circle())
            .overlay(Circle().stroke(palette.border.opacity(0.75), lineWidth: 0.9))
            .help("Toggle CP Math Symbols")

            // Zoom & Zoom Lock Pill (Noteful Signature)
            HStack(spacing: 6) {
                Button {
                    withAnimation(.snappy(duration: 0.16)) {
                        applyAnchoredZoom(delta: -0.18, anchor: CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5))
                    }
                } label: { Image(systemName: "minus") }
                .buttonStyle(.borderless)
                .disabled(isZoomLocked)

                Menu {
                    Button {
                        withAnimation(.snappy(duration: 0.18)) {
                            isZoomLocked.toggle()
                        }
                        let pct = Int((viewportTransform.zoom * 100).rounded())
                        workspace.showToast(isZoomLocked ? "Zoom locked at \(pct)%" : "Zoom unlocked")
                    } label: {
                        Label(
                            isZoomLocked ? "Unlock Zoom" : "Lock Zoom at \(Int((viewportTransform.zoom * 100).rounded()))%",
                            systemImage: isZoomLocked ? "lock.open" : "lock.fill"
                        )
                    }
                    Divider()
                    Section("Set & Lock Zoom") {
                        ForEach([0.5, 0.75, 1.0, 1.25, 1.5, 2.0], id: \.self) { level in
                            Button("\(Int(level * 100))% (Lock)") {
                                withAnimation(.snappy(duration: 0.2)) {
                                    setExactZoom(CGFloat(level), lockAfter: true)
                                }
                            }
                        }
                    }
                    if !isZoomLocked, let p = store.currentPage {
                        Divider()
                        Button("Fit Full Page") {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                fitPageToView(size: stageSize, page: p)
                            }
                        }
                        Button("Fit Page Width") {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                fitPageToWidth(size: stageSize, page: p)
                            }
                        }
                    }
                } label: {
                    Text("\(Int((viewportTransform.zoom * 100).rounded()))%")
                        .font(CPHFont.mono(11, weight: .semibold))
                        .foregroundStyle(isZoomLocked ? Color(hex: "#F59E0B") : palette.textPrimary)
                        .frame(width: 40)
                }
                .buttonStyle(.plain)
                .help("Click for Zoom Presets & Lock")

                Button {
                    withAnimation(.snappy(duration: 0.16)) {
                        applyAnchoredZoom(delta: 0.18, anchor: CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5))
                    }
                } label: { Image(systemName: "plus") }
                .buttonStyle(.borderless)
                .disabled(isZoomLocked)

                Divider().frame(height: 12)

                // Direct 1-Click Zoom Lock Toggle
                Button {
                    withAnimation(.snappy(duration: 0.18)) {
                        isZoomLocked.toggle()
                    }
                    let pct = Int((viewportTransform.zoom * 100).rounded())
                    workspace.showToast(isZoomLocked ? "Zoom locked at \(pct)%" : "Zoom unlocked")
                } label: {
                    Image(systemName: isZoomLocked ? "lock.fill" : "lock.open")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(isZoomLocked ? Color(hex: "#F59E0B") : palette.textSecondary)
                }
                .buttonStyle(.borderless)
                .help(isZoomLocked ? "Unlock Zoom (currently locked)" : "Lock Zoom at current level")

                if !isZoomLocked {
                    Divider().frame(height: 12)

                    Button("Fit") {
                        if let p = store.currentPage {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                fitPageToView(size: stageSize, page: p)
                            }
                        }
                    }
                    .buttonStyle(.borderless)
                    .font(CPHFont.mono(11, weight: .semibold))

                    if !isCompactStage {
                        Button("Width") {
                            if let p = store.currentPage {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                    fitPageToWidth(size: stageSize, page: p)
                                }
                            }
                        }
                        .buttonStyle(.borderless)
                        .font(CPHFont.mono(11, weight: .semibold))
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(
                Capsule().stroke(isZoomLocked ? Color(hex: "#F59E0B").opacity(0.85) : palette.border.opacity(0.75), lineWidth: isZoomLocked ? 1.4 : 0.9)
            )
            .shadow(color: Color.black.opacity(0.18), radius: 8, y: 3)
        }
    }

    // MARK: - 7. Page Strip & Page Overview Grid Sheet

    private var mathSymbolsPopover: some View {
        let wideChips = ["O(N log N)", "O(V + E)", "O(1)", "dp[i][j]"]
        let compactSyms = ["∑", "∏", "⊕", "≤", "≥", "≠", "∈", "→", "∞", "∀", "∃", "⌊x⌋"]

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("CP Symbols", systemImage: "sum")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Text(editingBoxID != nil ? "Click to insert" : "Click to copy")
                    .font(CPHFont.mono(9.5, weight: .medium))
                    .foregroundStyle(palette.textMuted)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
                ForEach(wideChips, id: \.self) { sym in
                    mathSymbolChip(sym)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                ForEach(compactSyms, id: \.self) { sym in
                    mathSymbolChip(sym)
                }
            }
        }
        .padding(12)
        .frame(width: 272)
        .background(palette.surface)
    }

    private func mathSymbolChip(_ sym: String) -> some View {
        Button {
            if let boxID = editingBoxID {
                store.updateCurrentPage { p in
                    if let idx = p.textBoxes.firstIndex(where: { $0.id == boxID }) {
                        p.textBoxes[idx].text += sym
                    }
                }
            } else {
                PlatformClipboard.copy(sym)
                workspace.showToast("Copied \(sym)")
            }
        } label: {
            Text(verbatim: sym)
                .font(CPHFont.mono(11.5, weight: .semibold))
                .foregroundStyle(palette.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity)
                .frame(height: 30)
                .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(palette.border.opacity(0.8), lineWidth: 0.75)
                )
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()
    }

    private func headerOptionsMenu(nb: NotebookDocument, page: NotebookPage) -> some View {
        Menu {
            Menu {
                ForEach(PaperTemplate.allCases) { tpl in
                    Button {
                        store.updateCurrentPage(immediateSave: true) { $0.template = tpl }
                    } label: {
                        Label(tpl.displayName, systemImage: page.template == tpl ? "checkmark" : tpl.iconName)
                    }
                }
            } label: {
                Label("Paper Ruling · \(page.template.displayName)", systemImage: page.template.iconName)
            }

            Menu {
                ForEach(PaperTone.allCases) { tone in
                    Button {
                        store.updateCurrentPage(immediateSave: true) { $0.paperTone = tone }
                    } label: {
                        Label(tone.displayName, systemImage: page.paperTone == tone ? "checkmark" : "circle.fill")
                    }
                }
            } label: {
                Label("Paper Tone · \(page.paperTone.displayName)", systemImage: "paintpalette")
            }

            Menu {
                Button("Fine (20 pt)") { store.updateCurrentPage(immediateSave: true) { $0.rulingSpacing = 20 } }
                Button("Standard (28 pt)") { store.updateCurrentPage(immediateSave: true) { $0.rulingSpacing = 28 } }
                Button("Wide (36 pt)") { store.updateCurrentPage(immediateSave: true) { $0.rulingSpacing = 36 } }
            } label: {
                Label("Grid Spacing", systemImage: "squareshape.split.3x3")
            }

            Menu {
                ForEach(NotebookCPTemplate.allCases) { tpl in
                    Button {
                        store.applyCPTemplate(tpl)
                        workspace.showToast("Inserted \(tpl.displayName)", kind: .success)
                    } label: {
                        Label(tpl.displayName, systemImage: tpl.iconName)
                    }
                }
            } label: {
                Label("Insert CP Template", systemImage: "doc.text.magnifyingglass")
            }

            Divider()

            Button { store.addPage() } label: {
                Label("Add Page After", systemImage: "doc.badge.plus")
            }
            Button { store.duplicateCurrentPage(ink: ink) } label: {
                Label("Duplicate Page", systemImage: "plus.square.on.square")
            }
            pageMoveSubmenus(notebook: nb, pageIndex: store.selectedPageIndex)

            #if os(iOS)
            Divider()
            Toggle("Apple Pencil Only (Finger Pans)", isOn: $ink.pencilOnlyDraws)
            Toggle("Apple PencilKit Layer", isOn: $store.useNativePencilKitOnIPad)
            #endif

            Divider()

            Button(role: .destructive) {
                ink.clearScope(page.scopeKey)
                workspace.showToast("Cleared page ink", kind: .info)
            } label: {
                Label("Clear Page Ink & Tape", systemImage: "eraser")
            }

            Button(role: .destructive) {
                let removedNum = store.selectedPageIndex + 1
                store.deletePage(at: store.selectedPageIndex, ink: ink)
                workspace.showToast("Removed Page \(removedNum)", kind: .info)
            } label: {
                Label("Delete Current Page", systemImage: "trash")
            }
            .disabled(nb.pages.count <= 1)
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(palette.textSecondary)
                .frame(width: 28, height: 28)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Paper Setup, Templates & Page Options")
    }

    @ViewBuilder
    private func pageMoveSubmenus(notebook: NotebookDocument, pageIndex: Int) -> some View {
        let otherNotebooks = store.notebooks
            .filter { $0.id != notebook.id }
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }

        Menu {
            Button {
                store.movePage(from: pageIndex, offset: -1)
            } label: {
                Label("Move Up (Earlier)", systemImage: "arrow.up")
            }
            .disabled(pageIndex <= 0)

            Button {
                store.movePage(from: pageIndex, offset: 1)
            } label: {
                Label("Move Down (Later)", systemImage: "arrow.down")
            }
            .disabled(pageIndex >= notebook.pages.count - 1)

            Divider()

            Button {
                store.movePage(from: pageIndex, to: 0)
            } label: {
                Label("Move to First Page", systemImage: "arrow.up.to.line")
            }
            .disabled(pageIndex <= 0)

            Button {
                store.movePage(from: pageIndex, to: notebook.pages.count - 1)
            } label: {
                Label("Move to Last Page", systemImage: "arrow.down.to.line")
            }
            .disabled(pageIndex >= notebook.pages.count - 1)

            if notebook.pages.count > 2 {
                Divider()
                ForEach(0..<notebook.pages.count, id: \.self) { targetIdx in
                    Button {
                        store.movePage(from: pageIndex, to: targetIdx)
                        workspace.showToast("Moved page to position \(targetIdx + 1)", kind: .success)
                    } label: {
                        Label(
                            "Position \(targetIdx + 1)",
                            systemImage: targetIdx == pageIndex ? "checkmark" : "number"
                        )
                    }
                    .disabled(targetIdx == pageIndex)
                }
            }
        } label: {
            Label("Move Page Position…", systemImage: "arrow.up.arrow.down")
        }
        .disabled(notebook.pages.count <= 1)

        Menu {
            if otherNotebooks.isEmpty {
                Text("Create another notebook first")
            } else {
                ForEach(otherNotebooks) { targetNB in
                    let pathLabel = store.folderPath(for: targetNB.folderID)
                    Button {
                        if store.movePage(at: pageIndex, toNotebook: targetNB.id) {
                            workspace.showToast("Moved Page \(pageIndex + 1) → \(targetNB.title)", kind: .success)
                        }
                    } label: {
                        Label("\(targetNB.title)  (\(pathLabel))", systemImage: "doc.text")
                    }
                }
            }
        } label: {
            Label("Move to Another Notebook…", systemImage: "folder.badge.plus")
        }
        .disabled(otherNotebooks.isEmpty)
    }

    private func pageStripView(notebook: NotebookDocument) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Array(notebook.pages.enumerated()), id: \.element.id) { idx, pg in
                    let isSelected = idx == store.selectedPageIndex
                    VStack(spacing: 4) {
                        ZStack(alignment: .topTrailing) {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(pg.paperTone.backgroundColor)
                                .frame(width: 64, height: 84)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(isSelected ? palette.accent : palette.border, lineWidth: isSelected ? 2 : 1)
                                )
                            if pg.isBookmarked {
                                Image(systemName: "bookmark.fill")
                                    .font(.caption2)
                                    .foregroundStyle(palette.accent)
                                    .padding(4)
                            }
                        }
                        Text("\(idx + 1)")
                            .font(CPHFont.mono(10, weight: isSelected ? .bold : .regular))
                    }
                    .onTapGesture {
                        store.selectedPageIndex = idx
                    }
                    .contextMenu {
                        pageMoveSubmenus(notebook: notebook, pageIndex: idx)
                        Divider()
                        Button {
                            store.selectedPageIndex = idx
                            store.duplicateCurrentPage(ink: ink)
                        } label: {
                            Label("Duplicate Page", systemImage: "plus.square.on.square")
                        }
                        Button(role: .destructive) {
                            store.deletePage(at: idx, ink: ink)
                            workspace.showToast("Removed Page \(idx + 1)", kind: .info)
                        } label: {
                            Label("Delete Page", systemImage: "trash")
                        }
                        .disabled(notebook.pages.count <= 1)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .background(palette.surface)
    }

    private func pageOverviewSheet(notebook: NotebookDocument) -> some View {
        let indexedPages = Array(notebook.pages.enumerated()).filter {
            !showBookmarkedOnlyInOverview || $0.element.isBookmarked
        }
        return VStack(spacing: 0) {
            // Custom Flagship Studio Sheet Header (replaces default macOS bottom-bar sheet chrome)
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "square.grid.2x2")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.accent)
                    Text(notebook.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                    Text(verbatim: "\(notebook.pages.count) \(notebook.pages.count == 1 ? "page" : "pages")")
                        .font(CPHFont.mono(10.5, weight: .semibold))
                        .foregroundStyle(palette.textMuted)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(palette.surfaceElevated))
                }

                Spacer(minLength: 4)

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        Button {
                            withAnimation(.snappy(duration: 0.16)) {
                                showBookmarkedOnlyInOverview.toggle()
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: showBookmarkedOnlyInOverview ? "bookmark.fill" : "bookmark")
                                    .font(.system(size: 11, weight: .semibold))
                                Text("Bookmarks")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 28)
                            .background(
                                Capsule().fill(showBookmarkedOnlyInOverview ? palette.accent : palette.surfaceElevated)
                            )
                            .overlay(
                                Capsule().stroke(showBookmarkedOnlyInOverview ? Color.clear : palette.border, lineWidth: 0.85)
                            )
                            .foregroundStyle(showBookmarkedOnlyInOverview ? palette.accentInk : palette.textSecondary)
                        }
                        .buttonStyle(.plain)
                        .focusEffectDisabled()

                        Button {
                            store.addPage()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "plus")
                                    .font(.system(size: 11, weight: .bold))
                                Text("New Page")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 28)
                            .background(Capsule().fill(palette.surfaceElevated))
                            .overlay(Capsule().stroke(palette.border, lineWidth: 0.85))
                            .foregroundStyle(palette.textPrimary)
                        }
                        .buttonStyle(.plain)
                        .focusEffectDisabled()

                        Button {
                            isPageOverviewPresented = false
                        } label: {
                            Text("Done")
                                .font(.system(size: 11.5, weight: .semibold))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .padding(.horizontal, 14)
                                .frame(height: 28)
                                .background(Capsule().fill(palette.accent))
                                .foregroundStyle(palette.accentInk)
                        }
                        .buttonStyle(.plain)
                        .focusEffectDisabled()
                    }
                    .fixedSize(horizontal: true, vertical: false)

                    HStack(spacing: 6) {
                        Button {
                            withAnimation(.snappy(duration: 0.16)) {
                                showBookmarkedOnlyInOverview.toggle()
                            }
                        } label: {
                            Image(systemName: showBookmarkedOnlyInOverview ? "bookmark.fill" : "bookmark")
                                .font(.system(size: 11, weight: .semibold))
                                .frame(width: 28, height: 28)
                                .background(
                                    Circle().fill(showBookmarkedOnlyInOverview ? palette.accent : palette.surfaceElevated)
                                )
                                .foregroundStyle(showBookmarkedOnlyInOverview ? palette.accentInk : palette.textSecondary)
                        }
                        .buttonStyle(.plain)

                        Button {
                            store.addPage()
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 11, weight: .bold))
                                .frame(width: 28, height: 28)
                                .background(Circle().fill(palette.surfaceElevated))
                                .foregroundStyle(palette.textPrimary)
                        }
                        .buttonStyle(.plain)

                        Button {
                            isPageOverviewPresented = false
                        } label: {
                            Text("Done")
                                .font(.system(size: 11.5, weight: .semibold))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .padding(.horizontal, 12)
                                .frame(height: 28)
                                .background(Capsule().fill(palette.accent))
                                .foregroundStyle(palette.accentInk)
                        }
                        .buttonStyle(.plain)
                    }
                    .fixedSize(horizontal: true, vertical: false)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(palette.surface)

            Divider().overlay(palette.border.opacity(0.85))

            ScrollView {
                if indexedPages.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "bookmark.slash")
                            .font(.title2)
                            .foregroundStyle(palette.textMuted)
                        Text("No bookmarked pages yet")
                            .font(.subheadline)
                            .foregroundStyle(palette.textSecondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 240)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 158), spacing: 14)], spacing: 14) {
                        ForEach(indexedPages, id: \.element.id) { idx, pg in
                            pageOverviewCard(notebook: notebook, idx: idx, pg: pg)
                        }
                    }
                    .padding(16)
                }
            }
            .background(palette.canvasBackground)
        }
        .frame(minWidth: 300, idealWidth: 700, minHeight: 380, idealHeight: 540)
    }

    private func pageOverviewCard(notebook: NotebookDocument, idx: Int, pg: NotebookPage) -> some View {
        let isSelected = idx == store.selectedPageIndex
        let canDelete = notebook.pages.count > 1
        let aspect = CGFloat(pg.width / max(1, pg.height))
        let strokeCount = ink.strokes(for: pg.scopeKey).count

        return VStack(spacing: 7) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(pg.paperTone.backgroundColor)
                    .aspectRatio(aspect, contentMode: .fit)
                    .frame(maxHeight: 165)
                    .overlay(
                        VStack(spacing: 4) {
                            Image(systemName: pg.template.iconName)
                                .font(.title3)
                                .foregroundStyle(pg.paperTone.rulingColor.opacity(2.5))
                            Text("\(strokeCount) strokes")
                                .font(CPHFont.mono(9))
                                .foregroundStyle(palette.textMuted)
                        }
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(isSelected ? palette.accent : palette.border, lineWidth: isSelected ? 2.5 : 1)
                    )

                if pg.isBookmarked {
                    Image(systemName: "bookmark.fill")
                        .font(.caption)
                        .foregroundStyle(palette.accent)
                        .padding(6)
                }
            }
            .onTapGesture {
                store.selectedPageIndex = idx
                isPageOverviewPresented = false
            }

            pageOverviewCardFooter(notebook: notebook, idx: idx, isSelected: isSelected, canDelete: canDelete)
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? palette.accent.opacity(0.08) : palette.surfaceElevated.opacity(0.55))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isSelected ? palette.accent.opacity(0.45) : palette.border.opacity(0.7), lineWidth: 1)
        )
        .contextMenu {
            pageCardMenuItems(notebook: notebook, idx: idx, canDelete: canDelete)
        }
    }

    @ViewBuilder
    private func pageCardMenuItems(notebook: NotebookDocument, idx: Int, canDelete: Bool) -> some View {
        pageMoveSubmenus(notebook: notebook, pageIndex: idx)
        Divider()
        Button {
            store.selectedPageIndex = idx
            store.duplicateCurrentPage(ink: ink)
        } label: {
            Label("Duplicate Page", systemImage: "plus.square.on.square")
        }
        Button(role: .destructive) {
            store.deletePage(at: idx, ink: ink)
            workspace.showToast("Removed Page \(idx + 1)", kind: .info)
        } label: {
            Label("Delete Page", systemImage: "trash")
        }
        .disabled(!canDelete)
    }

    private func pageOverviewCardFooter(notebook: NotebookDocument, idx: Int, isSelected: Bool, canDelete: Bool) -> some View {
        let deleteHelp = canDelete ? "Delete Page \(idx + 1)" : "Cannot delete the only page"
        let trashColor: Color = canDelete ? Color.red.opacity(0.85) : palette.textMuted.opacity(0.35)
        let pageLabelColor: Color = isSelected ? palette.accent : palette.textPrimary

        return HStack(spacing: 5) {
            Button {
                store.movePage(from: idx, offset: -1)
            } label: {
                Image(systemName: "arrow.left")
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()
            .disabled(idx <= 0)
            .foregroundStyle(idx <= 0 ? palette.textMuted.opacity(0.35) : palette.textSecondary)
            .help("Move Page Earlier")

            Text(verbatim: "Page \(idx + 1)")
                .font(CPHFont.mono(11, weight: isSelected ? .bold : .regular))
                .foregroundStyle(pageLabelColor)

            Button {
                store.movePage(from: idx, offset: 1)
            } label: {
                Image(systemName: "arrow.right")
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()
            .disabled(idx >= notebook.pages.count - 1)
            .foregroundStyle(idx >= notebook.pages.count - 1 ? palette.textMuted.opacity(0.35) : palette.textSecondary)
            .help("Move Page Later")

            Spacer(minLength: 2)

            Menu {
                pageCardMenuItems(notebook: notebook, idx: idx, canDelete: canDelete)
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 13))
                    .foregroundStyle(palette.textSecondary)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .focusEffectDisabled()
            .help("Move to Page / Move to Another Notebook / Duplicate")

            Button(role: .destructive) {
                store.deletePage(at: idx, ink: ink)
                workspace.showToast("Removed Page \(idx + 1)", kind: .info)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 11.5))
                    .foregroundStyle(trashColor)
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()
            .disabled(!canDelete)
            .help(deleteHelp)
        }
        .font(.caption2)
        .padding(.horizontal, 4)
    }

    private var customPageSizeSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Custom Fixed Page Size")
                .font(.headline)
            Text("Set exact page dimensions (320 – 2400 pt). New pages added by scrolling will inherit this fixed size.")
                .font(.caption)
                .foregroundStyle(palette.textMuted)
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Width (pt)").font(.caption).foregroundStyle(palette.textSecondary)
                    TextField("Width", value: $customWidthInput, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .font(CPHFont.mono(13))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Height (pt)").font(.caption).foregroundStyle(palette.textSecondary)
                    TextField("Height", value: $customHeightInput, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .font(CPHFont.mono(13))
                }
            }
            Toggle("Lock page size after applying", isOn: $customLockAfterApply)
                .font(.subheadline)
            HStack {
                Spacer()
                Button("Cancel") { isCustomSizeSheetPresented = false }
                Button("Apply") {
                    if store.setCurrentPageCustomSize(width: customWidthInput, height: customHeightInput) {
                        if customLockAfterApply && !(store.currentPage?.isPageSizeLocked ?? false) {
                            store.toggleCurrentPageSizeLock()
                        }
                        if let p = store.currentPage {
                            withAnimation(.snappy(duration: 0.2)) {
                                if isZoomLocked {
                                    alignPageTopPreservingZoom(size: stageSize, page: p)
                                } else {
                                    fitPageToView(size: stageSize, page: p)
                                }
                            }
                        }
                        workspace.showToast("Fixed page size set to \(Int(store.currentPage?.width ?? 960))×\(Int(store.currentPage?.height ?? 1280))", kind: .success)
                    }
                    isCustomSizeSheetPresented = false
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .frame(minWidth: 280, idealWidth: 390, maxWidth: 440)
    }

    // MARK: - Export Page PNG

    @MainActor
    private func exportCurrentPagePNG(page: NotebookPage) {
        let cachedPDF = page.pdfAssetKey.flatMap {
            store.renderedPDFImage(for: $0, index: page.pdfPageIndex ?? 0, width: page.width, height: page.height)
        }
        let hiddenIDs = Set(page.layers.filter { !$0.isVisible }.map(\.id))
        let exportView = ZStack(alignment: .topLeading) {
            PaperSheetView(page: page, cachedPDFImage: cachedPDF)
            ForEach(page.textBoxes) { box in
                if !hiddenIDs.contains(box.layerId) {
                    let fg = page.paperTone.isDark ? Color(hex: "#F8FAFC") : Color(hex: "#0F172A")
                    Text(box.text)
                        .font(box.isMonospace ? CPHFont.mono(CGFloat(box.fontSize)) : CPHFont.ui(CGFloat(box.fontSize)))
                        .foregroundStyle(fg)
                        .padding(10)
                        .frame(width: CGFloat(box.width), alignment: .leading)
                        .background(Color(hex: box.colorHex).opacity(0.14), in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: box.colorHex).opacity(0.6), lineWidth: 1))
                        .offset(x: CGFloat(box.x), y: CGFloat(box.y))
                }
            }
            WorldInkOverlayView(
                ink: ink,
                scope: page.scopeKey,
                theme: page.paperTone.isDark ? .obsidian : .paperLight,
                transform: CanvasViewportTransform(pan: .zero, zoom: 1.0),
                hiddenLayerIDs: hiddenIDs,
                lockedLayerIDs: [],
                activeLayerID: nil,
                layerOrder: page.layers.map(\.id),
                layerOpacities: Dictionary(uniqueKeysWithValues: page.layers.map { ($0.id, $0.opacity) })
            )
        }
        .frame(width: CGFloat(page.width), height: CGFloat(page.height))

        let png = SnapshotExporter.renderPNG(view: exportView, scale: 2.0)
        exportDocument = NotebookPNGExportDocument(data: png)
        isExporterPresented = true
    }

    @MainActor
    private func copyCurrentPagePNGToClipboard(page: NotebookPage) {
        let cachedPDF = page.pdfAssetKey.flatMap {
            store.renderedPDFImage(for: $0, index: page.pdfPageIndex ?? 0, width: page.width, height: page.height)
        }
        let hiddenIDs = Set(page.layers.filter { !$0.isVisible }.map(\.id))
        let exportView = ZStack(alignment: .topLeading) {
            PaperSheetView(page: page, cachedPDFImage: cachedPDF)
            ForEach(page.textBoxes) { box in
                if !hiddenIDs.contains(box.layerId) {
                    let fg = page.paperTone.isDark ? Color(hex: "#F8FAFC") : Color(hex: "#0F172A")
                    Text(box.text)
                        .font(box.isMonospace ? CPHFont.mono(CGFloat(box.fontSize)) : CPHFont.ui(CGFloat(box.fontSize)))
                        .foregroundStyle(fg)
                        .padding(10)
                        .frame(width: CGFloat(box.width), alignment: .leading)
                        .background(Color(hex: box.colorHex).opacity(0.14), in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: box.colorHex).opacity(0.6), lineWidth: 1))
                        .offset(x: CGFloat(box.x), y: CGFloat(box.y))
                }
            }
            WorldInkOverlayView(
                ink: ink,
                scope: page.scopeKey,
                theme: page.paperTone.isDark ? .obsidian : .paperLight,
                transform: CanvasViewportTransform(pan: .zero, zoom: 1.0),
                hiddenLayerIDs: hiddenIDs,
                lockedLayerIDs: [],
                activeLayerID: nil,
                layerOrder: page.layers.map(\.id),
                layerOpacities: Dictionary(uniqueKeysWithValues: page.layers.map { ($0.id, $0.opacity) })
            )
        }
        .frame(width: CGFloat(page.width), height: CGFloat(page.height))

        let png = SnapshotExporter.renderPNG(view: exportView, scale: 2.0)
        #if os(macOS)
        if let nsImage = NSImage(data: png) {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.writeObjects([nsImage])
            workspace.showToast("Copied Page \(store.selectedPageIndex + 1) PNG to clipboard", kind: .success)
        }
        #elseif os(iOS)
        if let uiImage = UIImage(data: png) {
            UIPasteboard.general.image = uiImage
            workspace.showToast("Copied Page \(store.selectedPageIndex + 1) PNG to clipboard", kind: .success)
        }
        #endif
    }
}

public struct NotebookPNGExportDocument: FileDocument {
    public static var readableContentTypes: [UTType] { [.png] }
    public var data: Data

    public init(data: Data) { self.data = data }
    public init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }
    public func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

/// Renders paper rulings (Dotted, Square Grid, College Lined, Isometric) and cached 2x PDF CGImage underneath ink.
private struct PaperSheetView: View {
    let page: NotebookPage
    let cachedPDFImage: CGImage?

    var body: some View {
        ZStack {
            page.paperTone.backgroundColor

            if let cgImage = cachedPDFImage {
                Image(decorative: cgImage, scale: 2.0)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: CGFloat(page.width), height: CGFloat(page.height))
            }

            Canvas { context, size in
                let step = CGFloat(page.effectiveRulingSpacing)
                let color = page.paperTone.rulingColor
                switch page.template {
                case .blank:
                    break
                case .dotted:
                    var y = step
                    while y < size.height {
                        var x = step
                        while x < size.width {
                            let rect = CGRect(x: x - 1, y: y - 1, width: 2, height: 2)
                            context.fill(Path(ellipseIn: rect), with: .color(color))
                            x += step
                        }
                        y += step
                    }
                case .squareGrid:
                    var path = Path()
                    var x = step
                    while x < size.width {
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: size.height))
                        x += step
                    }
                    var y = step
                    while y < size.height {
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: size.width, y: y))
                        y += step
                    }
                    context.stroke(path, with: .color(color), lineWidth: 0.75)
                case .collegeLined:
                    var path = Path()
                    var y = step * 2
                    while y < size.height {
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: size.width, y: y))
                        y += step
                    }
                    context.stroke(path, with: .color(color), lineWidth: 0.8)
                    var margin = Path()
                    margin.move(to: CGPoint(x: 72, y: 0))
                    margin.addLine(to: CGPoint(x: 72, y: size.height))
                    context.stroke(margin, with: .color(Color(hex: "#F43F5E").opacity(0.35)), lineWidth: 1.2)
                case .isometric:
                    var path = Path()
                    let dy = step
                    let dx = step * cos(CGFloat.pi / 6)
                    var x: CGFloat = -size.height
                    while x < size.width + size.height {
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x + size.height * tan(CGFloat.pi / 6), y: size.height))
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x - size.height * tan(CGFloat.pi / 6), y: size.height))
                        x += dx * 2
                    }
                    var y = dy
                    while y < size.height {
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: size.width, y: y))
                        y += dy
                    }
                    context.stroke(path, with: .color(color.opacity(0.75)), lineWidth: 0.65)
                }
            }
        }
    }
}
