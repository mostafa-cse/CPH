import Foundation
import Observation
import PDFKit
import SwiftUI

public enum PaperTemplate: String, CaseIterable, Codable, Sendable, Identifiable {
    case dotted
    case squareGrid
    case collegeLined
    case isometric
    case blank

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .dotted: return "Dotted"
        case .squareGrid: return "Grid"
        case .collegeLined: return "Lined"
        case .isometric: return "Isometric"
        case .blank: return "Blank"
        }
    }

    public var iconName: String {
        switch self {
        case .dotted: return "circle.grid.3x3"
        case .squareGrid: return "grid"
        case .collegeLined: return "line.3.horizontal"
        case .isometric: return "hexagon"
        case .blank: return "doc"
        }
    }
}

public enum PaperTone: String, CaseIterable, Codable, Sendable, Identifiable {
    case obsidianDark
    case midnightSlate
    case crispWhite
    case warmIvory

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .obsidianDark: return "Obsidian"
        case .midnightSlate: return "Slate"
        case .crispWhite: return "White"
        case .warmIvory: return "Ivory"
        }
    }

    public var backgroundColor: Color {
        switch self {
        case .obsidianDark: return Color(hex: "#080B12")
        case .midnightSlate: return Color(hex: "#131722")
        case .crispWhite: return Color(hex: "#FFFFFF")
        case .warmIvory: return Color(hex: "#FBF8F1")
        }
    }

    public var rulingColor: Color {
        switch self {
        case .obsidianDark, .midnightSlate:
            return Color.white.opacity(0.11)
        case .crispWhite, .warmIvory:
            return Color(hex: "#64748B").opacity(0.22)
        }
    }

    public var isDark: Bool {
        self == .obsidianDark || self == .midnightSlate
    }
}

public struct NotebookFolder: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var parentID: UUID?

    public init(id: UUID = UUID(), name: String, parentID: UUID? = nil) {
        self.id = id
        self.name = name
        self.parentID = parentID
    }
}

public struct NotebookLayer: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var isVisible: Bool
    public var isLocked: Bool
    public var opacity: Double
    /// Binary `PKDrawing` representation for native iPadOS PencilKit ink.
    public var pkDrawingData: Data

    public init(
        id: UUID = UUID(),
        name: String,
        isVisible: Bool = true,
        isLocked: Bool = false,
        opacity: Double = 1.0,
        pkDrawingData: Data = Data()
    ) {
        self.id = id
        self.name = name
        self.isVisible = isVisible
        self.isLocked = isLocked
        self.opacity = opacity
        self.pkDrawingData = pkDrawingData
    }
}

public struct NotebookTextBox: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var layerId: UUID
    public var x: Double
    public var y: Double
    public var width: Double
    public var text: String
    public var fontSize: Double
    public var isMonospace: Bool
    public var colorHex: String

    public init(
        id: UUID = UUID(),
        layerId: UUID,
        x: Double,
        y: Double,
        width: Double = 260,
        text: String = "// Trace notes",
        fontSize: Double = 14,
        isMonospace: Bool = true,
        colorHex: String = "#38BDF8"
    ) {
        self.id = id
        self.layerId = layerId
        self.x = x
        self.y = y
        self.width = width
        self.text = text
        self.fontSize = fontSize
        self.isMonospace = isMonospace
        self.colorHex = colorHex
    }
}

public struct NotebookSnapshotCard: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var layerId: UUID
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
    public var sourceModule: CPHModule
    public var title: String
    public var summary: String
    public var pngData: Data

    public init(
        id: UUID = UUID(),
        layerId: UUID,
        x: Double,
        y: Double,
        width: Double = 320,
        height: Double = 220,
        sourceModule: CPHModule,
        title: String,
        summary: String,
        pngData: Data
    ) {
        self.id = id
        self.layerId = layerId
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.sourceModule = sourceModule
        self.title = title
        self.summary = summary
        self.pngData = pngData
    }
}

public struct NotebookPage: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var template: PaperTemplate
    public var paperTone: PaperTone
    public var width: Double
    public var height: Double
    public var isBookmarked: Bool
    public var pdfAssetKey: String?
    public var pdfPageIndex: Int?
    public var layers: [NotebookLayer]
    public var activeLayerID: UUID
    public var textBoxes: [NotebookTextBox]
    public var snapshots: [NotebookSnapshotCard]

    public init(
        id: UUID = UUID(),
        title: String = "Page",
        template: PaperTemplate = .dotted,
        paperTone: PaperTone = .obsidianDark,
        width: Double = 960,
        height: Double = 1280,
        isBookmarked: Bool = false,
        pdfAssetKey: String? = nil,
        pdfPageIndex: Int? = nil,
        layers: [NotebookLayer]? = nil,
        textBoxes: [NotebookTextBox] = [],
        snapshots: [NotebookSnapshotCard] = []
    ) {
        self.id = id
        self.title = title
        self.template = template
        self.paperTone = paperTone
        self.width = width
        self.height = height
        self.isBookmarked = isBookmarked
        self.pdfAssetKey = pdfAssetKey
        self.pdfPageIndex = pdfPageIndex
        let resolvedLayers = layers ?? [
            NotebookLayer(name: "Base Ink"),
            NotebookLayer(name: "Dry Run & Proofs")
        ]
        self.layers = resolvedLayers
        self.activeLayerID = resolvedLayers[0].id
        self.textBoxes = textBoxes
        self.snapshots = snapshots
    }

    public var scopeKey: String { "nb_page_\(id.uuidString)" }
}

public struct NotebookDocument: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var folderID: UUID?
    public var tags: [String]
    public var isFavorite: Bool
    public var coverColorHex: String
    public var pages: [NotebookPage]
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        folderID: UUID? = nil,
        tags: [String] = [],
        isFavorite: Bool = false,
        coverColorHex: String = "#155DFC",
        pages: [NotebookPage] = [NotebookPage()],
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.folderID = folderID
        self.tags = tags
        self.isFavorite = isFavorite
        self.coverColorHex = coverColorHex
        self.pages = pages
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public enum NotebookFilter: Hashable, Sendable {
    case all
    case favorites
    case folder(UUID)
    case tag(String)
}

@Observable
public final class NotebookStore {
    public var folders: [NotebookFolder] = []
    public var notebooks: [NotebookDocument] = []
    public var selectedNotebookID: UUID?
    public var selectedPageIndex: Int = 0
    public var activeFilter: NotebookFilter = .all
    public var searchQuery: String = ""
    public var useNativePencilKitOnIPad: Bool = false

    private let storeKey = "notebooks_library_v1"
    private var pdfCache: [String: PDFDocument] = [:]

    public init() {
        load()
        if notebooks.isEmpty {
            seedDefaultNotebook()
        }
        if selectedNotebookID == nil {
            selectedNotebookID = notebooks.first?.id
        }
    }

    private struct LibrarySnapshot: Codable {
        var folders: [NotebookFolder]
        var notebooks: [NotebookDocument]
    }

    private func seedDefaultNotebook() {
        let cpFolder = NotebookFolder(name: "Contest Scratchpads")
        folders = [cpFolder]
        let page1 = NotebookPage(
            title: "DP & Graph Dry Run",
            template: .squareGrid,
            paperTone: .obsidianDark,
            textBoxes: [
                NotebookTextBox(
                    layerId: UUID(), // Reassigned below to layer 0
                    x: 48,
                    y: 44,
                    width: 420,
                    text: "// Contest Notes — Toggle Layers, Tape, Fountain Pen, Pencil & Laser\n// Tip: Use Tape strips over recurrence steps for active recall!",
                    fontSize: 13,
                    isMonospace: true,
                    colorHex: "#38BDF8"
                )
            ]
        )
        var fixedPage1 = page1
        fixedPage1.textBoxes[0].layerId = fixedPage1.layers[0].id

        let starter = NotebookDocument(
            title: "ICPC / Codeforces Scratchpad",
            folderID: cpFolder.id,
            tags: ["#cp/graphs", "#cp/dp", "#contest/practice"],
            isFavorite: true,
            coverColorHex: "#155DFC",
            pages: [fixedPage1]
        )
        notebooks = [starter]
        selectedNotebookID = starter.id
        save()
    }

    public var filteredNotebooks: [NotebookDocument] {
        notebooks.filter { doc in
            switch activeFilter {
            case .all:
                break
            case .favorites:
                if !doc.isFavorite { return false }
            case .folder(let fid):
                if doc.folderID != fid { return false }
            case .tag(let tagPrefix):
                if !doc.tags.contains(where: { $0 == tagPrefix || $0.hasPrefix(tagPrefix + "/") }) {
                    return false
                }
            }

            let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !q.isEmpty else { return true }
            if doc.title.lowercased().contains(q) { return true }
            if doc.tags.contains(where: { $0.lowercased().contains(q) }) { return true }
            return doc.pages.contains { page in
                page.title.lowercased().contains(q) ||
                page.textBoxes.contains(where: { $0.text.lowercased().contains(q) })
            }
        }
    }

    /// Unique sorted tag hierarchy (including parent prefixes like `#cp` from `#cp/dp`).
    public var allTags: [String] {
        var set = Set<String>()
        for doc in notebooks {
            for tag in doc.tags {
                let normalized = tag.hasPrefix("#") ? tag : "#\(tag)"
                let parts = normalized.split(separator: "/")
                var running = ""
                for (i, part) in parts.enumerated() {
                    running += (i == 0 ? String(part) : "/\(part)")
                    set.insert(running)
                }
            }
        }
        return set.sorted()
    }

    public var currentNotebookIndex: Int? {
        notebooks.firstIndex(where: { $0.id == selectedNotebookID })
    }

    public var currentNotebook: NotebookDocument? {
        guard let idx = currentNotebookIndex else { return nil }
        return notebooks[idx]
    }

    public var currentPage: NotebookPage? {
        guard let nb = currentNotebook, !nb.pages.isEmpty else { return nil }
        let safeIdx = min(max(0, selectedPageIndex), nb.pages.count - 1)
        return nb.pages[safeIdx]
    }

    // MARK: - CRUD Operations

    public func createNotebook(title: String, template: PaperTemplate = .dotted, tone: PaperTone = .obsidianDark) {
        let folderID: UUID? = {
            if case .folder(let fid) = activeFilter { return fid }
            return nil
        }()
        let nb = NotebookDocument(
            title: title,
            folderID: folderID,
            tags: ["#cp/notes"],
            pages: [NotebookPage(template: template, paperTone: tone)]
        )
        notebooks.insert(nb, at: 0)
        selectedNotebookID = nb.id
        selectedPageIndex = 0
        save()
    }

    public func createFolder(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        folders.append(NotebookFolder(name: trimmed))
        save()
    }

    public func deleteNotebook(id: UUID) {
        notebooks.removeAll { $0.id == id }
        if selectedNotebookID == id {
            selectedNotebookID = notebooks.first?.id
            selectedPageIndex = 0
        }
        save()
    }

    public func toggleFavorite(id: UUID) {
        guard let idx = notebooks.firstIndex(where: { $0.id == id }) else { return }
        notebooks[idx].isFavorite.toggle()
        save()
    }

    public func addTag(_ rawTag: String, toNotebook id: UUID) {
        guard let idx = notebooks.firstIndex(where: { $0.id == id }) else { return }
        let clean = rawTag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let formatted = clean.hasPrefix("#") ? clean : "#\(clean)"
        if !notebooks[idx].tags.contains(formatted) {
            notebooks[idx].tags.append(formatted)
            notebooks[idx].updatedAt = Date()
            save()
        }
    }

    public func removeTag(_ tag: String, fromNotebook id: UUID) {
        guard let idx = notebooks.firstIndex(where: { $0.id == id }) else { return }
        notebooks[idx].tags.removeAll { $0 == tag }
        save()
    }

    // MARK: - Page Management

    public func addPage(template: PaperTemplate? = nil, tone: PaperTone? = nil) {
        guard let nbIdx = currentNotebookIndex else { return }
        let cur = currentPage
        let page = NotebookPage(
            title: "Page \(notebooks[nbIdx].pages.count + 1)",
            template: template ?? cur?.template ?? .dotted,
            paperTone: tone ?? cur?.paperTone ?? .obsidianDark
        )
        let insertAt = min(selectedPageIndex + 1, notebooks[nbIdx].pages.count)
        notebooks[nbIdx].pages.insert(page, at: insertAt)
        selectedPageIndex = insertAt
        notebooks[nbIdx].updatedAt = Date()
        save()
    }

    public func duplicateCurrentPage() {
        guard let nbIdx = currentNotebookIndex,
              notebooks[nbIdx].pages.indices.contains(selectedPageIndex) else { return }
        var copy = notebooks[nbIdx].pages[selectedPageIndex]
        copy.id = UUID()
        copy.title += " (Copy)"
        let insertAt = selectedPageIndex + 1
        notebooks[nbIdx].pages.insert(copy, at: insertAt)
        selectedPageIndex = insertAt
        save()
    }

    public func deletePage(at index: Int) {
        guard let nbIdx = currentNotebookIndex,
              notebooks[nbIdx].pages.count > 1,
              notebooks[nbIdx].pages.indices.contains(index) else { return }
        notebooks[nbIdx].pages.remove(at: index)
        selectedPageIndex = min(selectedPageIndex, notebooks[nbIdx].pages.count - 1)
        save()
    }

    public func updateCurrentPage(_ mutate: (inout NotebookPage) -> Void) {
        guard let nbIdx = currentNotebookIndex else { return }
        let pIdx = min(max(0, selectedPageIndex), notebooks[nbIdx].pages.count - 1)
        guard notebooks[nbIdx].pages.indices.contains(pIdx) else { return }
        mutate(&notebooks[nbIdx].pages[pIdx])
        notebooks[nbIdx].updatedAt = Date()
        save()
    }

    // MARK: - Layers Management (Noteful Core)

    public func addLayer(name: String? = nil) {
        updateCurrentPage { page in
            let layerName = name ?? "Layer \(page.layers.count + 1)"
            let layer = NotebookLayer(name: layerName)
            page.layers.append(layer)
            page.activeLayerID = layer.id
        }
    }

    public func toggleLayerVisibility(id: UUID) {
        updateCurrentPage { page in
            if let idx = page.layers.firstIndex(where: { $0.id == id }) {
                page.layers[idx].isVisible.toggle()
            }
        }
    }

    public func toggleLayerLock(id: UUID) {
        updateCurrentPage { page in
            if let idx = page.layers.firstIndex(where: { $0.id == id }) {
                page.layers[idx].isLocked.toggle()
            }
        }
    }

    public func setLayerOpacity(id: UUID, opacity: Double) {
        updateCurrentPage { page in
            if let idx = page.layers.firstIndex(where: { $0.id == id }) {
                page.layers[idx].opacity = min(1.0, max(0.05, opacity))
            }
        }
    }

    public func renameLayer(id: UUID, name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        updateCurrentPage { page in
            if let idx = page.layers.firstIndex(where: { $0.id == id }) {
                page.layers[idx].name = trimmed
            }
        }
    }

    public func moveLayer(id: UUID, offset: Int) {
        updateCurrentPage { page in
            guard let idx = page.layers.firstIndex(where: { $0.id == id }) else { return }
            let target = idx + offset
            guard page.layers.indices.contains(target) else { return }
            page.layers.swapAt(idx, target)
        }
    }

    public func deleteLayer(id: UUID, ink: InkController) {
        updateCurrentPage { page in
            guard page.layers.count > 1 else { return }
            page.layers.removeAll { $0.id == id }
            if page.activeLayerID == id, let first = page.layers.first {
                page.activeLayerID = first.id
            }
            page.textBoxes.removeAll { $0.layerId == id }
            page.snapshots.removeAll { $0.layerId == id }
            let scope = page.scopeKey
            ink.strokesByScope[scope]?.removeAll { $0.layerId == id }
            ink.tapesByScope[scope]?.removeAll { $0.layerId == id }
        }
    }

    // MARK: - PDF Import & Embedded Snapshots

    public func importPDF(from url: URL) -> Bool {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer { if didAccess { url.stopAccessingSecurityScopedResource() } }

        guard let data = try? Data(contentsOf: url), let pdf = PDFDocument(data: data), pdf.pageCount > 0 else {
            return false
        }

        let assetKey = "pdf_\(UUID().uuidString).pdf"
        WorkspaceStore.shared.saveData(data, key: assetKey)
        pdfCache[assetKey] = pdf

        var pages: [NotebookPage] = []
        let maxPages = min(pdf.pageCount, 80)
        for i in 0..<maxPages {
            let bounds = pdf.page(at: i)?.bounds(for: .mediaBox) ?? CGRect(x: 0, y: 0, width: 612, height: 792)
            let scale = 960.0 / max(1.0, bounds.width)
            pages.append(
                NotebookPage(
                    title: "Page \(i + 1)",
                    template: .blank,
                    paperTone: .crispWhite,
                    width: 960.0,
                    height: max(400.0, bounds.height * scale),
                    pdfAssetKey: assetKey,
                    pdfPageIndex: i
                )
            )
        }

        let doc = NotebookDocument(
            title: url.deletingPathExtension().lastPathComponent,
            tags: ["#pdf", "#cp/problem"],
            coverColorHex: "#10B981",
            pages: pages
        )
        notebooks.insert(doc, at: 0)
        selectedNotebookID = doc.id
        selectedPageIndex = 0
        save()
        return true
    }

    public func pdfPage(for assetKey: String, index: Int) -> PDFPage? {
        if let cached = pdfCache[assetKey] {
            return cached.page(at: index)
        }
        guard let data = WorkspaceStore.shared.loadData(key: assetKey),
              let doc = PDFDocument(data: data) else {
            return nil
        }
        pdfCache[assetKey] = doc
        return doc.page(at: index)
    }

    public func embedSnapshot(_ payload: VisualizerSnapshotPayload) {
        updateCurrentPage { page in
            let card = NotebookSnapshotCard(
                layerId: page.activeLayerID,
                x: 80 + Double((page.snapshots.count % 3) * 40),
                y: 90 + Double((page.snapshots.count % 3) * 40),
                width: 360,
                height: 240,
                sourceModule: payload.sourceModule,
                title: payload.title,
                summary: payload.summary,
                pngData: payload.pngData
            )
            page.snapshots.append(card)
        }
    }

    public func save() {
        WorkspaceStore.shared.saveCodable(LibrarySnapshot(folders: folders, notebooks: notebooks), key: storeKey)
    }

    public func load() {
        guard let snap = WorkspaceStore.shared.loadCodable(LibrarySnapshot.self, key: storeKey) else { return }
        folders = snap.folders
        notebooks = snap.notebooks
    }
}
