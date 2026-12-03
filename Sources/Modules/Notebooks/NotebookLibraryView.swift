import SwiftUI
import UniformTypeIdentifiers

/// Noteful-inspired left organizer sidebar: Search, Favorites, Folders, Nested Tags, and PDF Import.
public struct NotebookLibraryView: View {
    @Bindable public var store: NotebookStore
    @Bindable public var workspace: AppWorkspaceState

    @State private var isCreatingNotebook = false
    @State private var newNotebookTitle = ""
    @State private var newNotebookTemplate: PaperTemplate = .dotted
    @State private var isCreatingFolder = false
    @State private var newFolderName = ""
    @State private var newTagText = ""
    @State private var isPDFImporterPresented = false

    public init(store: NotebookStore, workspace: AppWorkspaceState) {
        self.store = store
        self.workspace = workspace
    }

    private var palette: CPHPalette { workspace.palette }

    public var body: some View {
        VStack(spacing: 0) {
            // Search & Quick Create Header
            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(palette.textMuted)
                    TextField("Search notes & #tags…", text: $store.searchQuery)
                        .textFieldStyle(.plain)
                        .font(.subheadline)
                    if !store.searchQuery.isEmpty {
                        Button {
                            store.searchQuery = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(palette.textMuted)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))

                HStack(spacing: 6) {
                    Button {
                        newNotebookTitle = "Contest Note \(store.notebooks.count + 1)"
                        isCreatingNotebook = true
                    } label: {
                        Label("New Note", systemImage: "square.and.pencil")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)

                    Button {
                        isPDFImporterPresented = true
                    } label: {
                        Label("PDF", systemImage: "doc.badge.plus")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button {
                        newFolderName = ""
                        isCreatingFolder = true
                    } label: {
                        Image(systemName: "folder.badge.plus")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help("New Folder")
                }
            }
            .padding(12)

            Divider().overlay(palette.border)

            // Library Tree + Filtered Notebooks
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Quick Filters
                    VStack(alignment: .leading, spacing: 3) {
                        filterRow(title: "All Notebooks", icon: "books.vertical", count: store.notebooks.count, filter: .all)
                        filterRow(
                            title: "Favorites",
                            icon: "star.fill",
                            count: store.notebooks.filter(\.isFavorite).count,
                            filter: .favorites
                        )
                    }

                    // Folders
                    if !store.folders.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("FOLDERS")
                                .font(CPHFont.mono(10, weight: .bold))
                                .foregroundStyle(palette.textMuted)
                                .padding(.horizontal, 6)
                            ForEach(store.folders) { folder in
                                let count = store.notebooks.filter { $0.folderID == folder.id }.count
                                filterRow(title: folder.name, icon: "folder.fill", count: count, filter: .folder(folder.id))
                            }
                        }
                    }

                    // Nested Tags
                    if !store.allTags.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("TAGS")
                                .font(CPHFont.mono(10, weight: .bold))
                                .foregroundStyle(palette.textMuted)
                                .padding(.horizontal, 6)
                            ForEach(store.allTags, id: \.self) { tag in
                                let depth = tag.filter { $0 == "/" }.count
                                let count = store.notebooks.filter { doc in
                                    doc.tags.contains(where: { $0 == tag || $0.hasPrefix(tag + "/") })
                                }.count
                                Button {
                                    store.activeFilter = .tag(tag)
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "number")
                                            .font(.caption2)
                                            .foregroundStyle(palette.accent)
                                        Text(tag.dropFirst())
                                            .font(.caption)
                                            .lineLimit(1)
                                        Spacer()
                                        Text("\(count)")
                                            .font(CPHFont.mono(10))
                                            .foregroundStyle(palette.textMuted)
                                    }
                                    .padding(.leading, CGFloat(8 + depth * 12))
                                    .padding(.trailing, 8)
                                    .padding(.vertical, 5)
                                    .background(
                                        RoundedRectangle(cornerRadius: 7)
                                            .fill(store.activeFilter == .tag(tag) ? palette.accent.opacity(0.18) : Color.clear)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Divider().overlay(palette.border)

                    // Matching Notebooks
                    VStack(alignment: .leading, spacing: 6) {
                        Text("NOTEBOOKS (\(store.filteredNotebooks.count))")
                            .font(CPHFont.mono(10, weight: .bold))
                            .foregroundStyle(palette.textMuted)
                            .padding(.horizontal, 6)

                        ForEach(store.filteredNotebooks) { nb in
                            notebookCard(nb)
                        }
                    }

                    // Selected Notebook Tag Editor
                    if let current = store.currentNotebook {
                        Divider().overlay(palette.border)
                        tagEditorSection(for: current)
                    }
                }
                .padding(10)
            }
        }
        .background(palette.sidebarBackground)
        .sheet(isPresented: $isCreatingNotebook) {
            newNotebookSheet
        }
        .alert("New Folder", isPresented: $isCreatingFolder) {
            TextField("Folder name", text: $newFolderName)
            Button("Create") { store.createFolder(name: newFolderName) }
            Button("Cancel", role: .cancel) {}
        }
        .fileImporter(
            isPresented: $isPDFImporterPresented,
            allowedContentTypes: [.pdf],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                if store.importPDF(from: url) {
                    workspace.showToast("Imported PDF into new Notebook", kind: .success)
                } else {
                    workspace.showToast("Could not open PDF", kind: .error)
                }
            }
        }
    }

    private func filterRow(title: String, icon: String, count: Int, filter: NotebookFilter) -> some View {
        let active = store.activeFilter == filter
        return Button {
            store.activeFilter = filter
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(active ? palette.accent : palette.textSecondary)
                Text(title)
                    .font(.subheadline.weight(active ? .semibold : .regular))
                Spacer()
                Text("\(count)")
                    .font(CPHFont.mono(11))
                    .foregroundStyle(palette.textMuted)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(active ? palette.accent.opacity(0.18) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }

    private func notebookCard(_ nb: NotebookDocument) -> some View {
        let selected = store.selectedNotebookID == nb.id
        return Button {
            store.selectedNotebookID = nb.id
            store.selectedPageIndex = 0
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color(hex: nb.coverColorHex))
                        .frame(width: 5, height: 18)
                    Text(nb.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                    Spacer()
                    Button {
                        store.toggleFavorite(id: nb.id)
                    } label: {
                        Image(systemName: nb.isFavorite ? "star.fill" : "star")
                            .font(.caption2)
                            .foregroundStyle(nb.isFavorite ? Color(hex: "#FBBF24") : palette.textMuted)
                    }
                    .buttonStyle(.plain)
                }
                HStack(spacing: 6) {
                    Text("\(nb.pages.count) pg")
                        .font(CPHFont.mono(10))
                        .foregroundStyle(palette.textMuted)
                    ForEach(nb.tags.prefix(2), id: \.self) { t in
                        Text(t)
                            .font(CPHFont.mono(10))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(palette.surfaceElevated, in: Capsule())
                            .foregroundStyle(palette.textSecondary)
                    }
                }
            }
            .padding(9)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? palette.accent.opacity(0.16) : palette.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(selected ? palette.accent : palette.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(nb.isFavorite ? "Unfavorite" : "Favorite") {
                store.toggleFavorite(id: nb.id)
            }
            Button("Delete Notebook", role: .destructive) {
                store.deleteNotebook(id: nb.id)
            }
        }
    }

    private func tagEditorSection(for nb: NotebookDocument) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("ACTIVE NOTEBOOK TAGS")
                .font(CPHFont.mono(10, weight: .bold))
                .foregroundStyle(palette.textMuted)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(nb.tags, id: \.self) { tag in
                        HStack(spacing: 4) {
                            Text(tag)
                                .font(CPHFont.mono(11))
                            Button {
                                store.removeTag(tag, fromNotebook: nb.id)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .bold))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(palette.surfaceElevated, in: Capsule())
                    }
                }
            }

            HStack(spacing: 6) {
                TextField("#cp/dp or #icpc/geo", text: $newTagText)
                    .textFieldStyle(.roundedBorder)
                    .font(.caption)
                Button("Add") {
                    store.addTag(newTagText, toNotebook: nb.id)
                    newTagText = ""
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(.horizontal, 4)
    }

    private var newNotebookSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Create Notebook")
                .font(.headline)
            TextField("Notebook Title", text: $newNotebookTitle)
                .textFieldStyle(.roundedBorder)
            Picker("Paper Template", selection: $newNotebookTemplate) {
                ForEach(PaperTemplate.allCases) { tpl in
                    Label(tpl.displayName, systemImage: tpl.iconName).tag(tpl)
                }
            }
            .pickerStyle(.segmented)
            HStack {
                Spacer()
                Button("Cancel") { isCreatingNotebook = false }
                Button("Create") {
                    let title = newNotebookTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                    store.createNotebook(
                        title: title.isEmpty ? "Untitled Note" : title,
                        template: newNotebookTemplate,
                        tone: workspace.themeMode.isDark ? .obsidianDark : .crispWhite
                    )
                    isCreatingNotebook = false
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .frame(width: 380)
    }
}
