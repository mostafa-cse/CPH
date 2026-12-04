import SwiftUI
import UniformTypeIdentifiers

/// VS Code-style Hierarchical Explorer for Notebooks:
/// - Main root workspace folder header with quick `New File`, `New Folder`, `Import PDF`, and `Collapse All` icons
/// - Unlimited nested subfolders under folders with vertical indent guide lines
/// - Inline VS Code creation input that creates new files or subfolders strictly inside the selected folder
public struct NotebookLibraryView: View {
    @Bindable public var store: NotebookStore
    @Bindable public var workspace: AppWorkspaceState
    public var ink: InkController?
    public var onSelectNotebook: (() -> Void)?

    private enum InlineCreationKind {
        case file
        case folder
    }

    private struct FlattenedTreeItem: Identifiable {
        enum Kind {
            case folder(NotebookFolder)
            case file(NotebookDocument)
            case inlineInput(InlineCreationKind, parentID: UUID?)
        }

        let id: String
        let depth: Int
        let kind: Kind
    }

    @State private var isRootExpanded: Bool = true
    @State private var expandedFolderIDs: Set<UUID> = []
    @State private var hoveredRowID: String?

    // Inline VS Code creation state
    @State private var inlineCreationKind: InlineCreationKind?
    @State private var inlineCreationParentID: UUID?
    @State private var inlineDraftName: String = ""
    @FocusState private var isInlineFieldFocused: Bool

    // Rename states
    @State private var isRenamingRoot: Bool = false
    @State private var renameRootDraft: String = ""
    @State private var renamingFolderID: UUID?
    @State private var renameFolderText: String = ""
    @State private var renamingNotebookID: UUID?
    @State private var renameNotebookText: String = ""

    @State private var isPDFImporterPresented = false

    public init(
        store: NotebookStore,
        workspace: AppWorkspaceState,
        ink: InkController? = nil,
        onSelectNotebook: (() -> Void)? = nil
    ) {
        self.store = store
        self.workspace = workspace
        self.ink = ink
        self.onSelectNotebook = onSelectNotebook
    }

    private var palette: CPHPalette { workspace.palette }

    private var selectedTargetFolderName: String {
        if let fid = store.selectedFolderID,
           let folder = store.folders.first(where: { $0.id == fid }) {
            return folder.name
        }
        return store.rootFolderName
    }

    public var body: some View {
        VStack(spacing: 0) {
            // 1. Exact VS Code Explorer Workspace Root Header (`⌄ folderName` + New File / New Folder / PDF / Collapse)
            vsCodeRootHeader

            Divider().overlay(palette.border.opacity(0.6))

            // 2. Compact Explorer Filter Bar
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11))
                    .foregroundStyle(palette.textMuted)
                TextField("Filter files & folders…", text: $store.searchQuery)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.textPrimary)
                if !store.searchQuery.isEmpty {
                    Button {
                        store.searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(palette.textMuted)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(palette.surfaceElevated.opacity(0.65), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(palette.border.opacity(0.55), lineWidth: 0.8))
            .padding(.horizontal, 10)
            .padding(.vertical, 7)

            // 3. Recursive VS Code Explorer Tree
            if isRootExpanded {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 1) {
                        let rows = buildFlattenedTree()
                        if rows.isEmpty {
                            emptyExplorerState
                        } else {
                            ForEach(rows) { row in
                                treeRowView(row)
                            }
                        }

                        // Clicking empty area beneath tree selects root folder (exact VS Code behavior)
                        Color.clear
                            .frame(minHeight: 160)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                store.selectedFolderID = nil
                            }
                    }
                    .padding(.vertical, 4)
                }
            } else {
                Spacer()
            }
        }
        .background(palette.sidebarBackground)
        .onAppear {
            // Expand ancestor path of currently open notebook on first load
            expandAncestors(of: store.currentNotebook?.folderID)
        }
        .fileImporter(
            isPresented: $isPDFImporterPresented,
            allowedContentTypes: [.pdf],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                if store.importPDF(from: url) {
                    expandAncestors(of: store.selectedFolderID)
                    workspace.showToast("Imported PDF into \(selectedTargetFolderName)", kind: .success)
                    onSelectNotebook?()
                } else {
                    workspace.showToast("Could not read PDF file", kind: .error)
                }
            }
        }
        .alert("Rename Root Folder", isPresented: $isRenamingRoot) {
            TextField("Folder name", text: $renameRootDraft)
            Button("Save") { store.renameRootFolder(renameRootDraft) }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Rename Folder", isPresented: Binding(
            get: { renamingFolderID != nil },
            set: { if !$0 { renamingFolderID = nil } }
        )) {
            TextField("Folder name", text: $renameFolderText)
            Button("Save") {
                if let fid = renamingFolderID {
                    store.renameFolder(id: fid, name: renameFolderText)
                }
                renamingFolderID = nil
            }
            Button("Cancel", role: .cancel) { renamingFolderID = nil }
        }
        .alert("Rename File", isPresented: Binding(
            get: { renamingNotebookID != nil },
            set: { if !$0 { renamingNotebookID = nil } }
        )) {
            TextField("File name", text: $renameNotebookText)
            Button("Save") {
                if let nid = renamingNotebookID {
                    store.renameNotebook(id: nid, title: renameNotebookText)
                }
                renamingNotebookID = nil
            }
            Button("Cancel", role: .cancel) { renamingNotebookID = nil }
        }
    }

    // MARK: - VS Code Root Workspace Header (`⌄ temp`  [New File] [New Folder] [PDF] [Collapse])

    private var vsCodeRootHeader: some View {
        let isRootSelected = store.selectedFolderID == nil
        return HStack(spacing: 4) {
            Button {
                withAnimation(.snappy(duration: 0.16)) {
                    isRootExpanded.toggle()
                }
                store.selectedFolderID = nil
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: isRootExpanded ? "chevron.down" : "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(palette.textSecondary)
                        .frame(width: 14)

                    Text(store.rootFolderName)
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .simultaneousGesture(TapGesture(count: 2).onEnded {
                renameRootDraft = store.rootFolderName
                isRenamingRoot = true
            })
            .contextMenu {
                Button {
                    beginInlineCreation(.file, in: nil)
                } label: { Label("New File in \(store.rootFolderName)", systemImage: "doc.badge.plus") }
                Button {
                    beginInlineCreation(.folder, in: nil)
                } label: { Label("New Folder in \(store.rootFolderName)", systemImage: "folder.badge.plus") }
                Divider()
                Button {
                    renameRootDraft = store.rootFolderName
                    isRenamingRoot = true
                } label: { Label("Rename Root Folder", systemImage: "pencil") }
            }

            Spacer(minLength: 4)

            // VS Code Explorer Right Action Icons
            HStack(spacing: 2) {
                explorerHeaderIcon(
                    icon: "doc.badge.plus",
                    help: "New File in \(selectedTargetFolderName)"
                ) {
                    beginInlineCreation(.file, in: store.selectedFolderID)
                }

                explorerHeaderIcon(
                    icon: "folder.badge.plus",
                    help: "New Folder in \(selectedTargetFolderName)"
                ) {
                    beginInlineCreation(.folder, in: store.selectedFolderID)
                }

                explorerHeaderIcon(
                    icon: "arrow.down.doc",
                    help: "Import PDF into \(selectedTargetFolderName)"
                ) {
                    isPDFImporterPresented = true
                }

                explorerHeaderIcon(
                    icon: "rectangle.compress.vertical",
                    help: "Collapse Folders in Explorer"
                ) {
                    withAnimation(.snappy(duration: 0.16)) {
                        expandedFolderIDs.removeAll()
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 36)
        .background(isRootSelected ? palette.accent.opacity(0.06) : Color.clear)
        .overlay(alignment: .leading) {
            if isRootSelected {
                Rectangle().fill(palette.accent).frame(width: 2)
            }
        }
    }

    private func explorerHeaderIcon(icon: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(palette.textSecondary)
                .frame(width: 24, height: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
    }

    // MARK: - Recursive Tree Flattening (Supports Unlimited Nesting + Live Search)

    private func buildFlattenedTree() -> [FlattenedTreeItem] {
        let query = store.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var items: [FlattenedTreeItem] = []

        if !query.isEmpty {
            // Search mode: show matching folders & files with ancestor paths visible
            func appendMatching(parentID: UUID?, depth: Int) {
                for folder in store.childFolders(of: parentID) {
                    let subMatches = subtreeMatches(folderID: folder.id, query: query)
                    if folder.name.lowercased().contains(query) || subMatches {
                        items.append(FlattenedTreeItem(id: "f:\(folder.id.uuidString)", depth: depth, kind: .folder(folder)))
                        appendMatching(parentID: folder.id, depth: depth + 1)
                    }
                }
                for nb in store.notebooks(in: parentID) where matchesQuery(nb, query: query) {
                    items.append(FlattenedTreeItem(id: "n:\(nb.id.uuidString)", depth: depth, kind: .file(nb)))
                }
            }
            appendMatching(parentID: nil, depth: 0)
            return items
        }

        // Standard VS Code tree order: subfolders first (A-Z), inline creation row, then files (A-Z)
        func appendChildren(of parentID: UUID?, depth: Int) {
            if let kind = inlineCreationKind, inlineCreationParentID == parentID, kind == .folder {
                items.append(FlattenedTreeItem(id: "inline:folder:\(parentID?.uuidString ?? "root")", depth: depth, kind: .inlineInput(.folder, parentID: parentID)))
            }

            for folder in store.childFolders(of: parentID) {
                items.append(FlattenedTreeItem(id: "f:\(folder.id.uuidString)", depth: depth, kind: .folder(folder)))
                if expandedFolderIDs.contains(folder.id) {
                    appendChildren(of: folder.id, depth: depth + 1)
                }
            }

            if let kind = inlineCreationKind, inlineCreationParentID == parentID, kind == .file {
                items.append(FlattenedTreeItem(id: "inline:file:\(parentID?.uuidString ?? "root")", depth: depth, kind: .inlineInput(.file, parentID: parentID)))
            }

            for nb in store.notebooks(in: parentID) {
                items.append(FlattenedTreeItem(id: "n:\(nb.id.uuidString)", depth: depth, kind: .file(nb)))
            }
        }

        appendChildren(of: nil, depth: 0)
        return items
    }

    private func matchesQuery(_ doc: NotebookDocument, query: String) -> Bool {
        if doc.title.lowercased().contains(query) { return true }
        if doc.tags.contains(where: { $0.lowercased().contains(query) }) { return true }
        return doc.pages.contains { $0.title.lowercased().contains(query) }
    }

    private func subtreeMatches(folderID: UUID, query: String) -> Bool {
        if store.notebooks(in: folderID).contains(where: { matchesQuery($0, query: query) }) {
            return true
        }
        for child in store.childFolders(of: folderID) {
            if child.name.lowercased().contains(query) || subtreeMatches(folderID: child.id, query: query) {
                return true
            }
        }
        return false
    }

    // MARK: - Tree Row Views (VS Code Styling + Indent Guides)

    @ViewBuilder
    private func treeRowView(_ row: FlattenedTreeItem) -> some View {
        switch row.kind {
        case .folder(let folder):
            folderRowView(folder, depth: row.depth, rowID: row.id)
        case .file(let nb):
            fileRowView(nb, depth: row.depth, rowID: row.id)
        case .inlineInput(let kind, let parentID):
            inlineCreationRow(kind: kind, parentID: parentID, depth: row.depth)
        }
    }

    private func indentGuides(depth: Int) -> some View {
        HStack(spacing: 0) {
            ForEach(0..<depth, id: \.self) { _ in
                ZStack(alignment: .leading) {
                    Color.clear.frame(width: 14)
                    Rectangle()
                        .fill(palette.border.opacity(0.45))
                        .frame(width: 1)
                        .padding(.leading, 6)
                }
            }
        }
    }

    private func folderRowView(_ folder: NotebookFolder, depth: Int, rowID: String) -> some View {
        let isExpanded = expandedFolderIDs.contains(folder.id) || !store.searchQuery.isEmpty
        let isSelected = store.selectedFolderID == folder.id
        let isHovered = hoveredRowID == rowID

        return HStack(spacing: 0) {
            indentGuides(depth: depth)

            HStack(spacing: 5) {
                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(palette.textMuted)
                    .frame(width: 12)

                Image(systemName: isExpanded ? "folder.fill" : "folder")
                    .font(.system(size: 12))
                    .foregroundStyle(isSelected ? palette.accent : palette.textSecondary)
                    .frame(width: 15)

                Text(folder.name)
                    .font(.system(size: 12.5, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? palette.textPrimary : palette.textSecondary)
                    .lineLimit(1)

                Spacer(minLength: 4)

                if isHovered || isSelected {
                    HStack(spacing: 2) {
                        Button {
                            beginInlineCreation(.file, in: folder.id)
                        } label: {
                            Image(systemName: "doc.badge.plus")
                                .font(.system(size: 11))
                                .foregroundStyle(palette.textSecondary)
                                .frame(width: 20, height: 20)
                        }
                        .buttonStyle(.plain)
                        .help("New File in \(folder.name)")

                        Button {
                            beginInlineCreation(.folder, in: folder.id)
                        } label: {
                            Image(systemName: "folder.badge.plus")
                                .font(.system(size: 11))
                                .foregroundStyle(palette.textSecondary)
                                .frame(width: 20, height: 20)
                        }
                        .buttonStyle(.plain)
                        .help("New Subfolder in \(folder.name)")
                    }
                }
            }
            .padding(.horizontal, 6)
            .frame(height: 26)
        }
        .padding(.horizontal, 4)
        .background(
            isSelected
                ? palette.accent.opacity(0.14)
                : (isHovered ? palette.surfaceElevated.opacity(0.55) : Color.clear)
        )
        .overlay(alignment: .leading) {
            if isSelected {
                Rectangle().fill(palette.accent).frame(width: 2)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            store.selectedFolderID = folder.id
            withAnimation(.snappy(duration: 0.14)) {
                if expandedFolderIDs.contains(folder.id) {
                    expandedFolderIDs.remove(folder.id)
                } else {
                    expandedFolderIDs.insert(folder.id)
                }
            }
        }
        .onHover { hovering in
            hoveredRowID = hovering ? rowID : (hoveredRowID == rowID ? nil : hoveredRowID)
        }
        .contextMenu {
            Button {
                beginInlineCreation(.file, in: folder.id)
            } label: { Label("New File", systemImage: "doc.badge.plus") }

            Button {
                beginInlineCreation(.folder, in: folder.id)
            } label: { Label("New Folder", systemImage: "folder.badge.plus") }

            Divider()

            Button {
                renamingFolderID = folder.id
                renameFolderText = folder.name
            } label: { Label("Rename", systemImage: "pencil") }

            Button(role: .destructive) {
                store.deleteFolder(id: folder.id)
            } label: { Label("Delete Folder", systemImage: "trash") }
        }
    }

    private func fileRowView(_ nb: NotebookDocument, depth: Int, rowID: String) -> some View {
        let isActiveFile = store.selectedNotebookID == nb.id
        let isHovered = hoveredRowID == rowID

        return HStack(spacing: 0) {
            indentGuides(depth: depth)

            HStack(spacing: 6) {
                Color.clear.frame(width: 12) // Aligns file icon right under folder icons (VS Code alignment)

                Image(systemName: nb.pages.first?.pdfAssetKey != nil ? "doc.richtext" : "doc.text")
                    .font(.system(size: 12))
                    .foregroundStyle(isActiveFile ? palette.accent : palette.textMuted)
                    .frame(width: 15)

                Text(nb.title)
                    .font(.system(size: 12.5, weight: isActiveFile ? .semibold : .regular))
                    .foregroundStyle(isActiveFile ? palette.textPrimary : palette.textSecondary)
                    .lineLimit(1)

                Spacer(minLength: 4)

                if nb.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(palette.accent)
                }

                Text("\(nb.pages.count)p")
                    .font(CPHFont.mono(9.5))
                    .foregroundStyle(palette.textMuted)
            }
            .padding(.horizontal, 6)
            .frame(height: 26)
        }
        .padding(.horizontal, 4)
        .background(
            isActiveFile
                ? palette.accent.opacity(0.16)
                : (isHovered ? palette.surfaceElevated.opacity(0.55) : Color.clear)
        )
        .overlay(alignment: .leading) {
            if isActiveFile {
                Rectangle().fill(palette.accent).frame(width: 2)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            store.selectedNotebookID = nb.id
            store.selectedFolderID = nb.folderID
            store.selectedPageIndex = 0
            onSelectNotebook?()
        }
        .onHover { hovering in
            hoveredRowID = hovering ? rowID : (hoveredRowID == rowID ? nil : hoveredRowID)
        }
        .contextMenu {
            Button {
                renamingNotebookID = nb.id
                renameNotebookText = nb.title
            } label: { Label("Rename", systemImage: "pencil") }

            Button {
                store.toggleFavorite(id: nb.id)
            } label: { Label(nb.isFavorite ? "Remove Favorite" : "Favorite", systemImage: nb.isFavorite ? "star.slash" : "star") }

            Menu("Move to Folder") {
                Button("\(store.rootFolderName) (Root)") {
                    store.moveNotebook(id: nb.id, toFolder: nil)
                }
                if !store.folders.isEmpty {
                    Divider()
                    ForEach(store.folders) { folder in
                        Button(folderBreadcrumbPath(folder)) {
                            store.moveNotebook(id: nb.id, toFolder: folder.id)
                            expandAncestors(of: folder.id)
                        }
                    }
                }
            }

            Divider()

            Button(role: .destructive) {
                store.deleteNotebook(id: nb.id, ink: ink)
            } label: { Label("Delete File", systemImage: "trash") }
        }
    }

    // MARK: - VS Code Inline Creation Input Row

    private func inlineCreationRow(kind: InlineCreationKind, parentID: UUID?, depth: Int) -> some View {
        HStack(spacing: 0) {
            indentGuides(depth: depth)

            HStack(spacing: 6) {
                if kind == .folder {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(palette.textMuted)
                        .frame(width: 12)
                } else {
                    Color.clear.frame(width: 12)
                }

                Image(systemName: kind == .folder ? "folder.fill" : "doc.text")
                    .font(.system(size: 12))
                    .foregroundStyle(palette.accent)
                    .frame(width: 15)

                TextField(kind == .folder ? "Folder name…" : "File name…", text: $inlineDraftName)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.textPrimary)
                    .focused($isInlineFieldFocused)
                    .onSubmit {
                        commitInlineCreation()
                    }
                    .onKeyPress(.escape) {
                        cancelInlineCreation()
                        return .handled
                    }
                    .padding(.horizontal, 5)
                    .padding(.vertical, 3)
                    .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 4))
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(palette.accent, lineWidth: 1.2))

                Button {
                    commitInlineCreation()
                } label: {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(palette.accent)
                }
                .buttonStyle(.plain)

                Button {
                    cancelInlineCreation()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(palette.textMuted)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 6)
            .frame(height: 28)
        }
        .padding(.horizontal, 4)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                isInlineFieldFocused = true
            }
        }
    }

    private var emptyExplorerState: some View {
        VStack(spacing: 8) {
            Text(store.searchQuery.isEmpty ? "No files or folders yet" : "No matching files")
                .font(.caption)
                .foregroundStyle(palette.textMuted)
            if store.searchQuery.isEmpty {
                HStack(spacing: 8) {
                    Button {
                        beginInlineCreation(.file, in: store.selectedFolderID)
                    } label: {
                        Label("New File", systemImage: "doc.badge.plus")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button {
                        beginInlineCreation(.folder, in: store.selectedFolderID)
                    } label: {
                        Label("New Folder", systemImage: "folder.badge.plus")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
    }

    // MARK: - Explorer Helpers

    private func beginInlineCreation(_ kind: InlineCreationKind, in parentID: UUID?) {
        isRootExpanded = true
        store.selectedFolderID = parentID
        if let parentID {
            expandedFolderIDs.insert(parentID)
            expandAncestors(of: parentID)
        }
        inlineCreationKind = kind
        inlineCreationParentID = parentID
        inlineDraftName = ""
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
            isInlineFieldFocused = true
        }
    }

    private func commitInlineCreation() {
        guard let kind = inlineCreationKind else { return }
        let name = inlineDraftName.trimmingCharacters(in: .whitespacesAndNewlines)
        let targetParent = inlineCreationParentID
        cancelInlineCreation()
        guard !name.isEmpty else { return }

        switch kind {
        case .folder:
            if let created = store.createFolder(name: name, parentID: targetParent) {
                if let targetParent { expandedFolderIDs.insert(targetParent) }
                expandedFolderIDs.insert(created.id)
                store.selectedFolderID = created.id
            }
        case .file:
            _ = store.createNotebook(
                title: name,
                template: .dotted,
                tone: PaperTone.defaultTone(for: workspace.themeMode),
                sizePreset: .a4Portrait,
                coverColorHex: "#3B82F6",
                folderID: .some(targetParent)
            )
            if let targetParent { expandedFolderIDs.insert(targetParent) }
            onSelectNotebook?()
        }
    }

    private func cancelInlineCreation() {
        inlineCreationKind = nil
        inlineCreationParentID = nil
        inlineDraftName = ""
        isInlineFieldFocused = false
    }

    private func expandAncestors(of folderID: UUID?) {
        var cur = folderID
        var guardCounter = 0
        while let fid = cur, guardCounter < 32 {
            expandedFolderIDs.insert(fid)
            cur = store.folders.first(where: { $0.id == fid })?.parentID
            guardCounter += 1
        }
    }

    private func folderBreadcrumbPath(_ folder: NotebookFolder) -> String {
        var parts = [folder.name]
        var cur = folder.parentID
        var guardCounter = 0
        while let pid = cur, let parent = store.folders.first(where: { $0.id == pid }), guardCounter < 16 {
            parts.append(parent.name)
            cur = parent.parentID
            guardCounter += 1
        }
        return parts.reversed().joined(separator: " / ")
    }
}
