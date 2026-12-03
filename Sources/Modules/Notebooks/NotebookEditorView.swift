import PDFKit
import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Full-featured Noteful-grade Notebook Editor with Per-Page Layers, Paper Templates,
/// PDFKit markup, Active-Recall Tape, Text/Code Boxes, Apple PencilKit / Vector Ink,
/// 120Hz Laser Pointer, and Embedded Visualizer Snapshots.
public struct NotebookEditorView: View {
    @Bindable public var store: NotebookStore
    @Bindable public var ink: InkController
    @Bindable public var workspace: AppWorkspaceState

    @State private var viewportTransform = CanvasViewportTransform(pan: CGSize(width: 40, height: 32), zoom: 0.9)
    @State private var lastPanDrag: CGSize = .zero
    @State private var basePinchZoom: CGFloat?
    @State private var isLayersPopoverPresented = false
    @State private var isPageStripVisible = false
    @State private var editingBoxID: UUID?
    @State private var activeDragTranslation: CGSize = .zero

    private let cpSymbols = ["O(N log N)", "O(V + E)", "∑", "∏", "⊕", "≤", "≥", "≠", "∈", "→", "∞", "dp[i][j]"]

    public init(store: NotebookStore, ink: InkController, workspace: AppWorkspaceState) {
        self.store = store
        self.ink = ink
        self.workspace = workspace
    }

    private var palette: CPHPalette { workspace.palette }

    public var body: some View {
        VStack(spacing: 0) {
            if !workspace.isFullDisplayMode {
                editorTopBar
                Divider().overlay(palette.border)
            }

            ZStack {
                palette.canvasBackground.ignoresSafeArea()

                if let page = store.currentPage {
                    notebookPageStage(page: page)
                } else {
                    ContentUnavailableView(
                        "No Notebook Selected",
                        systemImage: "book.closed",
                        description: Text("Create or choose a notebook from the sidebar.")
                    )
                }

                // Floating Contextual Ink / Pencil / Highlighter / Tape / Laser Toolbar
                if let page = store.currentPage {
                    VStack {
                        WhiteboardToolbarView(ink: ink, scope: page.scopeKey, theme: workspace.themeMode)
                            .padding(.top, workspace.isFullDisplayMode ? 52 : 10)
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                }

                // Floating Bottom-Right Zoom & View Cluster
                VStack {
                    Spacer()
                    HStack {
                        cpMathQuickBar
                        Spacer()
                        zoomCluster
                    }
                    .padding(12)
                }
            }

            if isPageStripVisible && !workspace.isFullDisplayMode, let nb = store.currentNotebook {
                Divider().overlay(palette.border)
                pageStripView(notebook: nb)
            }
        }
        .onChange(of: workspace.pendingSnapshot?.id) { _, _ in
            if let snap = workspace.pendingSnapshot {
                store.embedSnapshot(snap)
                workspace.pendingSnapshot = nil
                workspace.showToast("Embedded \(snap.title) onto Notebook page", kind: .success)
            }
        }
    }

    // MARK: - Top Sub-Toolbar

    private var editorTopBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if let nb = store.currentNotebook, let page = store.currentPage {
                    Text(nb.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)

                    Divider().frame(height: 16)

                    // Page Navigation
                    Button {
                        if store.selectedPageIndex > 0 { store.selectedPageIndex -= 1 }
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                    .buttonStyle(.borderless)
                    .disabled(store.selectedPageIndex <= 0)

                    Text("Page \(store.selectedPageIndex + 1)/\(nb.pages.count)")
                        .font(CPHFont.mono(12, weight: .medium))

                    Button {
                        if store.selectedPageIndex < nb.pages.count - 1 { store.selectedPageIndex += 1 }
                    } label: {
                        Image(systemName: "chevron.right")
                    }
                    .buttonStyle(.borderless)
                    .disabled(store.selectedPageIndex >= nb.pages.count - 1)

                    Button {
                        store.addPage()
                    } label: {
                        Image(systemName: "doc.badge.plus")
                    }
                    .buttonStyle(.borderless)
                    .help("Add Page")

                    Button {
                        isPageStripVisible.toggle()
                    } label: {
                        Image(systemName: "rectangle.grid.1x2")
                            .foregroundStyle(isPageStripVisible ? palette.accent : palette.textSecondary)
                    }
                    .buttonStyle(.borderless)
                    .help("Toggle Page Strip")

                    Divider().frame(height: 16)

                    // Template & Paper Tone Pickers
                    Menu {
                        Section("Paper Ruling") {
                            ForEach(PaperTemplate.allCases) { tpl in
                                Button {
                                    store.updateCurrentPage { $0.template = tpl }
                                } label: {
                                    Label(tpl.displayName, systemImage: page.template == tpl ? "checkmark" : tpl.iconName)
                                }
                            }
                        }
                        Section("Paper Tone") {
                            ForEach(PaperTone.allCases) { tone in
                                Button {
                                    store.updateCurrentPage { $0.paperTone = tone }
                                } label: {
                                    Label(tone.displayName, systemImage: page.paperTone == tone ? "checkmark" : "circle.fill")
                                }
                            }
                        }
                    } label: {
                        Label(page.template.displayName, systemImage: page.template.iconName)
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    // Layers Popover (Noteful Signature)
                    Button {
                        isLayersPopoverPresented.toggle()
                    } label: {
                        Label("Layers (\(page.layers.count))", systemImage: "square.3.layers.3d")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .popover(isPresented: $isLayersPopoverPresented) {
                        LayersInspectorPopover(store: store, ink: ink, theme: workspace.themeMode)
                    }

                    // Bookmark Toggle
                    Button {
                        store.updateCurrentPage { $0.isBookmarked.toggle() }
                    } label: {
                        Image(systemName: page.isBookmarked ? "bookmark.fill" : "bookmark")
                            .foregroundStyle(page.isBookmarked ? Color(hex: "#F59E0B") : palette.textSecondary)
                    }
                    .buttonStyle(.borderless)
                    .help("Bookmark Page")

                    // Add Monospace Text / Code Box
                    Button {
                        store.updateCurrentPage { p in
                            p.textBoxes.append(
                                NotebookTextBox(
                                    layerId: p.activeLayerID,
                                    x: 120 + Double((p.textBoxes.count % 4) * 30),
                                    y: 120 + Double((p.textBoxes.count % 4) * 30),
                                    text: "// Complexity: O(N log N)\n",
                                    colorHex: "#38BDF8"
                                )
                            )
                        }
                    } label: {
                        Label("Text", systemImage: "textbox")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    #if os(iOS)
                    Toggle(isOn: $store.useNativePencilKitOnIPad) {
                        Label("PencilKit", systemImage: "applepencil.gen2")
                            .font(.caption.weight(.semibold))
                    }
                    .toggleStyle(.button)
                    .controlSize(.small)
                    .help("Use Apple PencilKit native ink on active layer")
                    #endif
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .background(palette.surface)
    }

    // MARK: - Notebook Canvas Stage

    @ViewBuilder
    private func notebookPageStage(page: NotebookPage) -> some View {
        let hiddenIDs = Set(page.layers.filter { !$0.isVisible }.map(\.id))
        let lockedIDs = Set(page.layers.filter(\.isLocked).map(\.id))
        let pageW = CGFloat(page.width) * viewportTransform.zoom
        let pageH = CGFloat(page.height) * viewportTransform.zoom

        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                // Pan & Zoom Gesture Backdrop
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                let dx = value.translation.width - lastPanDrag.width
                                let dy = value.translation.height - lastPanDrag.height
                                lastPanDrag = value.translation
                                viewportTransform.pan.width += dx
                                viewportTransform.pan.height += dy
                            }
                            .onEnded { _ in lastPanDrag = .zero }
                    )
                    .gesture(
                        MagnifyGesture()
                            .onChanged { val in
                                if basePinchZoom == nil { basePinchZoom = viewportTransform.zoom }
                                let next = (basePinchZoom ?? 1.0) * val.magnification
                                viewportTransform.zoom = min(4.0, max(0.35, next))
                            }
                            .onEnded { _ in basePinchZoom = nil }
                    )

                // Paper Surface + PDF + Layers + Boxes + Snapshots
                ZStack(alignment: .topLeading) {
                    // 1. Paper Background & Ruling
                    PaperSheetView(page: page, pdfPage: page.pdfAssetKey.flatMap {
                        store.pdfPage(for: $0, index: page.pdfPageIndex ?? 0)
                    })

                    // 2. Native iPadOS PencilKit Layer(s) when enabled
                    #if os(iOS)
                    ForEach(page.layers) { layer in
                        if layer.isVisible {
                            let isActive = layer.id == page.activeLayerID && store.useNativePencilKitOnIPad && !layer.isLocked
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
                    #endif

                    // 3. Draggable Monospace Text Boxes
                    ForEach(page.textBoxes) { box in
                        if !hiddenIDs.contains(box.layerId) {
                            textBoxCard(box: box, isLocked: lockedIDs.contains(box.layerId), zoom: viewportTransform.zoom)
                        }
                    }

                    // 4. Embedded Visualizer Snapshots (re-openable in Graph / Matrix / Geo / Chess)
                    ForEach(page.snapshots) { card in
                        if !hiddenIDs.contains(card.layerId) {
                            snapshotCardView(card: card, isLocked: lockedIDs.contains(card.layerId), zoom: viewportTransform.zoom)
                        }
                    }
                }
                .frame(width: pageW, height: pageH)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .shadow(color: Color.black.opacity(0.45), radius: 22, y: 8)
                .offset(x: viewportTransform.pan.width, y: viewportTransform.pan.height)

                // 5. Shared World-Space Vector Ink, Pencil, Highlighter, Tape & 120Hz Laser Overlay
                WorldInkOverlayView(
                    ink: ink,
                    scope: page.scopeKey,
                    theme: page.paperTone.isDark ? .obsidian : .paperLight,
                    transform: viewportTransform,
                    hiddenLayerIDs: hiddenIDs,
                    lockedLayerIDs: lockedIDs,
                    activeLayerID: page.activeLayerID
                )
            }
            .onAppear {
                if viewportTransform.pan == CGSize(width: 40, height: 32) {
                    fitPageToView(size: geo.size, page: page)
                }
            }
        }
    }

    private func fitPageToView(size: CGSize, page: NotebookPage) {
        let padding: CGFloat = 48
        let zw = (size.width - padding) / max(1, CGFloat(page.width))
        let zh = (size.height - padding) / max(1, CGFloat(page.height))
        let z = min(1.15, max(0.35, min(zw, zh)))
        viewportTransform.zoom = z
        viewportTransform.pan = CGSize(
            width: max(20, (size.width - CGFloat(page.width) * z) * 0.5),
            height: 24
        )
    }

    private func textBoxCard(box: NotebookTextBox, isLocked: Bool, zoom: CGFloat) -> some View {
        let isEditing = editingBoxID == box.id
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Circle()
                    .fill(Color(hex: box.colorHex))
                    .frame(width: 7, height: 7)
                Text("Note")
                    .font(CPHFont.mono(10, weight: .bold))
                    .foregroundStyle(Color(hex: box.colorHex))
                Spacer()
                if !isLocked {
                    Button {
                        store.updateCurrentPage { p in
                            p.textBoxes.removeAll { $0.id == box.id }
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .buttonStyle(.plain)
                }
            }

            if isEditing && !isLocked {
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
                .font(CPHFont.mono(CGFloat(box.fontSize)))
                .frame(minHeight: 72)
                .scrollContentBackground(.hidden)
            } else {
                Text(box.text)
                    .font(CPHFont.mono(CGFloat(box.fontSize)))
                    .foregroundStyle(palette.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onTapGesture(count: 2) {
                        if !isLocked { editingBoxID = box.id }
                    }
            }
        }
        .padding(8)
        .frame(width: CGFloat(box.width) * zoom)
        .background(Color(hex: box.colorHex).opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(hex: box.colorHex).opacity(0.5), lineWidth: 1)
        )
        .position(
            x: CGFloat(box.x) * zoom + CGFloat(box.width) * zoom * 0.5,
            y: CGFloat(box.y) * zoom + 44
        )
        .gesture(
            DragGesture()
                .onChanged { val in
                    guard !isLocked else { return }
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
                .onEnded { _ in activeDragTranslation = .zero }
        )
    }

    private func snapshotCardView(card: NotebookSnapshotCard, isLocked: Bool, zoom: CGFloat) -> some View {
        let w = CGFloat(card.width) * zoom
        let h = CGFloat(card.height) * zoom
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(card.title, systemImage: card.sourceModule.symbolName)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(palette.accent)
                Spacer()
                Button("Open") {
                    workspace.activeModule = card.sourceModule
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)

                if !isLocked {
                    Button {
                        store.updateCurrentPage { p in
                            p.snapshots.removeAll { $0.id == card.id }
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption2)
                    }
                    .buttonStyle(.plain)
                }
            }

            if let img = decodedPlatformImage(from: card.pngData) {
                img
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            } else {
                Text(card.summary)
                    .font(CPHFont.mono(11))
                    .foregroundStyle(palette.textSecondary)
            }
        }
        .padding(8)
        .frame(width: w, height: h)
        .background(palette.surface.opacity(0.95), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(palette.border, lineWidth: 1))
        .position(x: CGFloat(card.x) * zoom + w * 0.5, y: CGFloat(card.y) * zoom + h * 0.5)
        .gesture(
            DragGesture()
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
                .onEnded { _ in activeDragTranslation = .zero }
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

    // MARK: - Bottom Quick Bars & Page Strip

    private var cpMathQuickBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 5) {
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
                    .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                }
            }
            .padding(6)
        }
        .frame(maxWidth: 460)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(palette.border, lineWidth: 1))
    }

    private var zoomCluster: some View {
        HStack(spacing: 6) {
            Button { viewportTransform.zoom = max(0.35, viewportTransform.zoom - 0.15) } label: {
                Image(systemName: "minus")
            }
            .buttonStyle(.borderless)

            Text("\(Int(viewportTransform.zoom * 100))%")
                .font(CPHFont.mono(11, weight: .semibold))
                .frame(width: 44)

            Button { viewportTransform.zoom = min(4.0, viewportTransform.zoom + 0.15) } label: {
                Image(systemName: "plus")
            }
            .buttonStyle(.borderless)

            Button("1:1") {
                viewportTransform.zoom = 1.0
                viewportTransform.pan = CGSize(width: 36, height: 24)
            }
            .buttonStyle(.borderless)
            .font(CPHFont.mono(11, weight: .semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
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
                                .frame(width: 68, height: 88)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(isSelected ? palette.accent : palette.border, lineWidth: isSelected ? 2 : 1)
                                )
                            if pg.isBookmarked {
                                Image(systemName: "bookmark.fill")
                                    .font(.caption2)
                                    .foregroundStyle(Color(hex: "#F59E0B"))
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
                        Button("Duplicate Page") {
                            store.selectedPageIndex = idx
                            store.duplicateCurrentPage()
                        }
                        Button("Delete Page", role: .destructive) {
                            store.deletePage(at: idx)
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
}

/// Renders paper rulings (Dotted, Square Grid, College Lined, Isometric) and optional PDFPage underneath ink.
private struct PaperSheetView: View {
    let page: NotebookPage
    let pdfPage: PDFPage?

    var body: some View {
        ZStack {
            page.paperTone.backgroundColor

            if let pdfPage {
                PDFPageRenderView(page: pdfPage)
            }

            Canvas { context, size in
                let step: CGFloat = 28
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

private struct PDFPageRenderView: View {
    let page: PDFPage

    var body: some View {
        Canvas { context, size in
            context.withCGContext { cgCtx in
                let bounds = page.bounds(for: .mediaBox)
                guard bounds.width > 0, bounds.height > 0 else { return }
                cgCtx.saveGState()
                cgCtx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
                cgCtx.fill(CGRect(origin: .zero, size: size))
                // Flip coordinate system from SwiftUI top-left to PDFKit bottom-left origin.
                cgCtx.translateBy(x: 0, y: size.height)
                cgCtx.scaleBy(x: size.width / bounds.width, y: -(size.height / bounds.height))
                cgCtx.translateBy(x: -bounds.minX, y: -bounds.minY)
                page.draw(with: .mediaBox, to: cgCtx)
                cgCtx.restoreGState()
            }
        }
    }
}
