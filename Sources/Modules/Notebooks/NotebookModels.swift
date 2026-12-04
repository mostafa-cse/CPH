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
    case charcoalStudio
    case midnightSlate
    case crispWhite
    case warmIvory

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .obsidianDark: return "Dark Black"
        case .charcoalStudio: return "Charcoal"
        case .midnightSlate: return "Slate"
        case .crispWhite: return "Soft White"
        case .warmIvory: return "Ivory"
        }
    }

    public var backgroundColor: Color {
        switch self {
        case .obsidianDark: return Color(hex: "#121216")
        case .charcoalStudio: return Color(hex: "#232321")
        case .midnightSlate: return Color(hex: "#181B22")
        case .crispWhite: return Color(hex: "#FFFFFF")
        case .warmIvory: return Color(hex: "#FAF7F0")
        }
    }

    public var rulingColor: Color {
        switch self {
        case .obsidianDark:
            return Color.white.opacity(0.09)
        case .charcoalStudio:
            return Color(hex: "#F2F0EC").opacity(0.09)
        case .midnightSlate:
            return Color.white.opacity(0.09)
        case .crispWhite, .warmIvory:
            return Color(hex: "#4B5563").opacity(0.16)
        }
    }

    public var isDark: Bool {
        self == .obsidianDark || self == .charcoalStudio || self == .midnightSlate
    }

    public static func defaultTone(for theme: CPHThemeMode) -> PaperTone {
        switch theme {
        case .obsidian: return .obsidianDark
        case .graphite: return .charcoalStudio
        case .paperLight: return .crispWhite
        }
    }
}

public enum PaperSizePreset: String, CaseIterable, Codable, Sendable, Identifiable {
    case a4Portrait
    case a4Landscape
    case widescreen16x9
    case square
    case largeBoard

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .a4Portrait: return "A4 Portrait"
        case .a4Landscape: return "A4 Landscape"
        case .widescreen16x9: return "Widescreen 16:9"
        case .square: return "Square 1:1"
        case .largeBoard: return "Large Whiteboard"
        }
    }

    public var dimensions: (width: Double, height: Double) {
        switch self {
        case .a4Portrait: return (960, 1280)
        case .a4Landscape: return (1280, 960)
        case .widescreen16x9: return (1440, 810)
        case .square: return (1080, 1080)
        case .largeBoard: return (1600, 1200)
        }
    }
}

public enum NotebookCPTemplate: String, CaseIterable, Sendable, Identifiable {
    case problemBreakdown
    case dpRecurrence
    case proofAndDryRun

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .problemBreakdown: return "Problem Breakdown"
        case .dpRecurrence: return "DP State & Transition"
        case .proofAndDryRun: return "Proof & Dry Run"
        }
    }

    public var iconName: String {
        switch self {
        case .problemBreakdown: return "list.bullet.rectangle"
        case .dpRecurrence: return "tablecells"
        case .proofAndDryRun: return "function"
        }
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
    public var rulingSpacing: Double?
    public var isSizeLocked: Bool?
    public var isBookmarked: Bool
    public var pdfAssetKey: String?
    public var pdfPageIndex: Int?
    public var layers: [NotebookLayer]
    public var activeLayerID: UUID
    public var textBoxes: [NotebookTextBox]
    public var snapshots: [NotebookSnapshotCard]

    public var effectiveRulingSpacing: Double {
        max(14, min(64, rulingSpacing ?? 28.0))
    }

    public var isPageSizeLocked: Bool {
        isSizeLocked ?? false
    }

    public init(
        id: UUID = UUID(),
        title: String = "Page",
        template: PaperTemplate = .dotted,
        paperTone: PaperTone = .obsidianDark,
        width: Double = 960,
        height: Double = 1280,
        rulingSpacing: Double? = nil,
        isSizeLocked: Bool? = nil,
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
        self.rulingSpacing = rulingSpacing
        self.isSizeLocked = isSizeLocked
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
    public var rootFolderName: String = "notebooks"
    public var folders: [NotebookFolder] = []
    public var notebooks: [NotebookDocument] = []
    public var selectedFolderID: UUID? = nil
    public var selectedNotebookID: UUID?
    public var selectedPageIndex: Int = 0
    public var activeFilter: NotebookFilter = .all
    public var searchQuery: String = ""
    public var useNativePencilKitOnIPad: Bool = false

    private let storeKey = "notebooks_library_v1"
    private var pdfCache: [String: PDFDocument] = [:]
    private var pdfRasterCache: [String: CGImage] = [:]
    private var pendingSaveTask: Task<Void, Never>?

    public init() {
        load()
        if notebooks.isEmpty {
            seedDefaultNotebook()
        }
        if selectedNotebookID == nil {
            selectedNotebookID = notebooks.first?.id
        }
        if let nb = currentNotebook {
            selectedFolderID = nb.folderID
        }
    }

    private struct LibrarySnapshot: Codable {
        var rootFolderName: String?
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

    @discardableResult
    public func createNotebook(
        title: String,
        template: PaperTemplate = .dotted,
        tone: PaperTone = .obsidianDark,
        sizePreset: PaperSizePreset = .a4Portrait,
        coverColorHex: String = "#3B82F6",
        folderID explicitFolderID: UUID?? = nil
    ) -> NotebookDocument {
        let resolvedFolderID: UUID? = {
            if let explicit = explicitFolderID { return explicit }
            if case .folder(let fid) = activeFilter { return fid }
            return selectedFolderID
        }()
        let dims = sizePreset.dimensions
        let nb = NotebookDocument(
            title: title,
            folderID: resolvedFolderID,
            tags: ["#cp/notes"],
            coverColorHex: coverColorHex,
            pages: [NotebookPage(template: template, paperTone: tone, width: dims.width, height: dims.height)]
        )
        notebooks.insert(nb, at: 0)
        selectedNotebookID = nb.id
        selectedFolderID = resolvedFolderID
        selectedPageIndex = 0
        save()
        return nb
    }

    public func renameNotebook(id: UUID, title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = notebooks.firstIndex(where: { $0.id == id }) else { return }
        notebooks[idx].title = trimmed
        notebooks[idx].updatedAt = Date()
        save()
    }

    public func setNotebookCoverColor(id: UUID, hex: String) {
        guard let idx = notebooks.firstIndex(where: { $0.id == id }) else { return }
        notebooks[idx].coverColorHex = hex
        notebooks[idx].updatedAt = Date()
        save()
    }

    public func moveNotebook(id: UUID, toFolder folderID: UUID?) {
        guard let idx = notebooks.firstIndex(where: { $0.id == id }) else { return }
        notebooks[idx].folderID = folderID
        notebooks[idx].updatedAt = Date()
        save()
    }

    public func renameRootFolder(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        rootFolderName = trimmed
        save()
    }

    @discardableResult
    public func createFolder(name: String, parentID: UUID? = nil) -> NotebookFolder? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let folder = NotebookFolder(name: trimmed, parentID: parentID)
        folders.append(folder)
        selectedFolderID = folder.id
        save()
        return folder
    }

    public func childFolders(of parentID: UUID?) -> [NotebookFolder] {
        folders
            .filter { $0.parentID == parentID }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    public func notebooks(in folderID: UUID?) -> [NotebookDocument] {
        notebooks
            .filter { $0.folderID == folderID }
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    public func descendantFolderIDs(of folderID: UUID) -> Set<UUID> {
        var result: Set<UUID> = []
        var stack: [UUID] = [folderID]
        while let cur = stack.popLast() {
            for child in folders where child.parentID == cur {
                if result.insert(child.id).inserted {
                    stack.append(child.id)
                }
            }
        }
        return result
    }

    public func renameFolder(id: UUID, name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = folders.firstIndex(where: { $0.id == id }) else { return }
        folders[idx].name = trimmed
        save()
    }

    public func deleteFolder(id: UUID) {
        let parentOfDeleted = folders.first(where: { $0.id == id })?.parentID
        let removedSet = descendantFolderIDs(of: id).union([id])
        folders.removeAll { removedSet.contains($0.id) }
        for i in notebooks.indices where notebooks[i].folderID.map({ removedSet.contains($0) }) ?? false {
            notebooks[i].folderID = parentOfDeleted
        }
        if let sel = selectedFolderID, removedSet.contains(sel) {
            selectedFolderID = parentOfDeleted
        }
        if case .folder(let fid) = activeFilter, removedSet.contains(fid) {
            activeFilter = .all
        }
        save()
    }

    public func deleteNotebook(id: UUID, ink: InkController? = nil) {
        if let doc = notebooks.first(where: { $0.id == id }) {
            for p in doc.pages {
                ink?.removeScope(p.scopeKey)
            }
        }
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

    public func addPage(template: PaperTemplate? = nil, tone: PaperTone? = nil, sizePreset: PaperSizePreset? = nil) {
        guard let nbIdx = currentNotebookIndex else { return }
        let cur = currentPage
        let w = sizePreset?.dimensions.width ?? cur?.width ?? 960
        let h = sizePreset?.dimensions.height ?? cur?.height ?? 1280
        let page = NotebookPage(
            title: "Page \(notebooks[nbIdx].pages.count + 1)",
            template: template ?? cur?.template ?? .dotted,
            paperTone: tone ?? cur?.paperTone ?? .obsidianDark,
            width: w,
            height: h,
            rulingSpacing: cur?.rulingSpacing,
            isSizeLocked: cur?.isSizeLocked
        )
        let insertAt = min(selectedPageIndex + 1, notebooks[nbIdx].pages.count)
        notebooks[nbIdx].pages.insert(page, at: insertAt)
        selectedPageIndex = insertAt
        notebooks[nbIdx].updatedAt = Date()
        save()
    }

    public func folderPath(for folderID: UUID?) -> String {
        guard var currentID = folderID else { return rootFolderName }
        var parts: [String] = []
        var visited: Set<UUID> = []
        while let folder = folders.first(where: { $0.id == currentID }), visited.insert(folder.id).inserted {
            parts.append(folder.name)
            guard let parent = folder.parentID else { break }
            currentID = parent
        }
        parts.append(rootFolderName)
        return parts.reversed().joined(separator: " / ")
    }

    public func movePage(from index: Int, offset: Int) {
        movePage(from: index, to: index + offset)
    }

    public func movePage(from index: Int, to destinationIndex: Int) {
        guard let nbIdx = currentNotebookIndex else { return }
        guard notebooks[nbIdx].pages.indices.contains(index),
              notebooks[nbIdx].pages.indices.contains(destinationIndex),
              index != destinationIndex else { return }
        let selectedPageID = notebooks[nbIdx].pages.indices.contains(selectedPageIndex)
            ? notebooks[nbIdx].pages[selectedPageIndex].id
            : nil
        let page = notebooks[nbIdx].pages.remove(at: index)
        notebooks[nbIdx].pages.insert(page, at: destinationIndex)
        if let selID = selectedPageID,
           let newSelIdx = notebooks[nbIdx].pages.firstIndex(where: { $0.id == selID }) {
            selectedPageIndex = newSelIdx
        } else {
            selectedPageIndex = destinationIndex
        }
        notebooks[nbIdx].updatedAt = Date()
        save()
    }

    @discardableResult
    public func movePage(at index: Int, toNotebook targetNotebookID: UUID) -> Bool {
        guard let srcIdx = currentNotebookIndex,
              let dstIdx = notebooks.firstIndex(where: { $0.id == targetNotebookID }),
              srcIdx != dstIdx,
              notebooks[srcIdx].pages.indices.contains(index) else { return false }

        let movedPage = notebooks[srcIdx].pages.remove(at: index)
        // Guarantee the source notebook always keeps at least one page.
        if notebooks[srcIdx].pages.isEmpty {
            let blank = NotebookPage(
                title: "Page 1",
                template: movedPage.template,
                paperTone: movedPage.paperTone,
                width: movedPage.width,
                height: movedPage.height,
                rulingSpacing: movedPage.rulingSpacing,
                isSizeLocked: movedPage.isSizeLocked
            )
            notebooks[srcIdx].pages.append(blank)
        }
        notebooks[dstIdx].pages.append(movedPage)
        notebooks[srcIdx].updatedAt = Date()
        notebooks[dstIdx].updatedAt = Date()
        selectedPageIndex = min(selectedPageIndex, notebooks[srcIdx].pages.count - 1)
        save()
        return true
    }

    @discardableResult
    public func setCurrentPageSize(_ preset: PaperSizePreset) -> Bool {
        guard let page = currentPage, !page.isPageSizeLocked else { return false }
        let dims = preset.dimensions
        updateCurrentPage(immediateSave: true) { p in
            p.width = dims.width
            p.height = dims.height
        }
        return true
    }

    @discardableResult
    public func setCurrentPageCustomSize(width: Double, height: Double) -> Bool {
        guard let page = currentPage, !page.isPageSizeLocked else { return false }
        let clampedW = max(320, min(2400, width.rounded()))
        let clampedH = max(320, min(2400, height.rounded()))
        updateCurrentPage(immediateSave: true) { p in
            p.width = clampedW
            p.height = clampedH
        }
        return true
    }

    public func toggleCurrentPageSizeLock() {
        updateCurrentPage(immediateSave: true) { p in
            p.isSizeLocked = !p.isPageSizeLocked
        }
    }

    public func applyCPTemplate(_ tpl: NotebookCPTemplate) {
        updateCurrentPage(immediateSave: true) { page in
            let lid = page.activeLayerID
            let w = min(380.0, max(240.0, page.width * 0.40))
            let rightX = min(page.width - w - 36, 48 + w + 28)
            switch tpl {
            case .problemBreakdown:
                page.template = .squareGrid
                page.textBoxes.append(contentsOf: [
                    NotebookTextBox(
                        layerId: lid, x: 40, y: 40, width: w,
                        text: "// Problem & Constraints\n// N ≤ 2e5 | TL: 2.0s | Target: O(N log N)\n",
                        fontSize: 13, isMonospace: true, colorHex: "#38BDF8"
                    ),
                    NotebookTextBox(
                        layerId: lid, x: rightX, y: 40, width: w,
                        text: "// Key Observations\n1. \n2. \n",
                        fontSize: 13, isMonospace: true, colorHex: "#10B981"
                    ),
                    NotebookTextBox(
                        layerId: lid, x: 40, y: 195, width: w,
                        text: "// Edge Cases & Stress Tests\n- N = 1, all equal, overflow (int64)\n",
                        fontSize: 13, isMonospace: true, colorHex: "#F59E0B"
                    ),
                ])
            case .dpRecurrence:
                page.template = .squareGrid
                page.textBoxes.append(contentsOf: [
                    NotebookTextBox(
                        layerId: lid, x: 40, y: 40, width: w,
                        text: "// DP State\ndp[i][j] = ...\n// Base: dp[0][0] = ...\n",
                        fontSize: 13, isMonospace: true, colorHex: "#A855F7"
                    ),
                    NotebookTextBox(
                        layerId: lid, x: rightX, y: 40, width: w,
                        text: "// Transition & Complexity\ndp[i][j] = min(dp[i-1][j], ...)\n// Time: O(N·M) | Space: O(M)\n",
                        fontSize: 13, isMonospace: true, colorHex: "#38BDF8"
                    ),
                ])
            case .proofAndDryRun:
                page.template = .dotted
                page.textBoxes.append(contentsOf: [
                    NotebookTextBox(
                        layerId: lid, x: 40, y: 40, width: w,
                        text: "// Claim / Invariant\n// Proof sketch (exchange / induction):\n",
                        fontSize: 13, isMonospace: true, colorHex: "#10B981"
                    ),
                    NotebookTextBox(
                        layerId: lid, x: rightX, y: 40, width: w,
                        text: "// Sample Dry Run\nInput:\nTrace:\n",
                        fontSize: 13, isMonospace: true, colorHex: "#F59E0B"
                    ),
                ])
            }
        }
    }

    public func duplicateCurrentPage(ink: InkController? = nil) {
        guard let nbIdx = currentNotebookIndex,
              notebooks[nbIdx].pages.indices.contains(selectedPageIndex) else { return }
        let originalScope = notebooks[nbIdx].pages[selectedPageIndex].scopeKey
        var copy = notebooks[nbIdx].pages[selectedPageIndex]
        copy.id = UUID()
        copy.title += " (Copy)"
        let insertAt = selectedPageIndex + 1
        notebooks[nbIdx].pages.insert(copy, at: insertAt)
        selectedPageIndex = insertAt
        ink?.duplicateScope(from: originalScope, to: copy.scopeKey)
        save()
    }

    public func deletePage(at index: Int, ink: InkController? = nil) {
        guard let nbIdx = currentNotebookIndex,
              notebooks[nbIdx].pages.count > 1,
              notebooks[nbIdx].pages.indices.contains(index) else { return }
        let removedScope = notebooks[nbIdx].pages[index].scopeKey
        notebooks[nbIdx].pages.remove(at: index)
        if index < selectedPageIndex {
            selectedPageIndex = max(0, selectedPageIndex - 1)
        } else {
            selectedPageIndex = min(selectedPageIndex, notebooks[nbIdx].pages.count - 1)
        }
        ink?.removeScope(removedScope)
        save()
    }

    public func updateCurrentPage(immediateSave: Bool = false, _ mutate: (inout NotebookPage) -> Void) {
        guard let nbIdx = currentNotebookIndex else { return }
        let pIdx = min(max(0, selectedPageIndex), notebooks[nbIdx].pages.count - 1)
        guard notebooks[nbIdx].pages.indices.contains(pIdx) else { return }
        mutate(&notebooks[nbIdx].pages[pIdx])
        notebooks[nbIdx].updatedAt = Date()
        if immediateSave {
            save()
        } else {
            scheduleSave()
        }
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
            ink.save()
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
            folderID: selectedFolderID,
            tags: ["#pdf", "#cp/problem"],
            coverColorHex: "#3B82F6",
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

    /// Renders and caches a crisp 2x CGImage of a PDF page so panning & zooming stays at 120fps.
    public func renderedPDFImage(for assetKey: String, index: Int, width: Double, height: Double) -> CGImage? {
        let cacheKey = "\(assetKey)#\(index)"
        if let existing = pdfRasterCache[cacheKey] {
            return existing
        }
        guard let page = pdfPage(for: assetKey, index: index) else { return nil }
        let bounds = page.bounds(for: .mediaBox)
        guard bounds.width > 0, bounds.height > 0 else { return nil }

        let scale: CGFloat = 2.0
        let pxW = max(1, Int((width * Double(scale)).rounded()))
        let pxH = max(1, Int((height * Double(scale)).rounded()))
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: pxW,
            height: pxH,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: pxW, height: pxH))
        ctx.scaleBy(x: CGFloat(pxW) / bounds.width, y: CGFloat(pxH) / bounds.height)
        ctx.translateBy(x: -bounds.minX, y: -bounds.minY)
        page.draw(with: .mediaBox, to: ctx)

        guard let img = ctx.makeImage() else { return nil }
        if pdfRasterCache.count > 24 {
            pdfRasterCache.removeAll()
        }
        pdfRasterCache[cacheKey] = img
        return img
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
        pendingSaveTask?.cancel()
        pendingSaveTask = nil
        WorkspaceStore.shared.saveCodable(
            LibrarySnapshot(rootFolderName: rootFolderName, folders: folders, notebooks: notebooks),
            key: storeKey
        )
    }

    public func scheduleSave() {
        let snapshot = LibrarySnapshot(rootFolderName: rootFolderName, folders: folders, notebooks: notebooks)
        let key = storeKey
        pendingSaveTask?.cancel()
        pendingSaveTask = Task.detached(priority: .utility) {
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            WorkspaceStore.shared.saveCodable(snapshot, key: key)
        }
    }

    public func load() {
        guard let snap = WorkspaceStore.shared.loadCodable(LibrarySnapshot.self, key: storeKey) else { return }
        if let root = snap.rootFolderName, !root.isEmpty {
            rootFolderName = root
        }
        folders = snap.folders
        notebooks = snap.notebooks
    }
}
