import Foundation
import Observation
import SwiftUI
#if os(macOS)
import AppKit
#endif

public enum CPHModule: String, CaseIterable, Codable, Sendable, Identifiable {
    case notebooks
    case graph
    case matrix
    case points
    case chess

    public var id: String { rawValue }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        if raw == "geometry" {
            self = .points
        } else if let m = CPHModule(rawValue: raw) {
            self = m
        } else {
            self = .notebooks
        }
    }

    public var title: String {
        switch self {
        case .notebooks: return "Notebooks"
        case .graph: return "Graph"
        case .matrix: return "Matrix"
        case .points: return "Points"
        case .chess: return "Chess"
        }
    }

    public var fullTitle: String {
        switch self {
        case .notebooks: return "Noteful Notebooks"
        case .graph: return "Graph Editor"
        case .matrix: return "Matrix & Grid"
        case .points: return "Points & Geometry"
        case .chess: return "Chess & Boards"
        }
    }

    public var symbolName: String {
        switch self {
        case .notebooks: return "book.pages"
        case .graph: return "point.3.connected.trianglepath.dotted"
        case .matrix: return "square.grid.3x3"
        case .points: return "dot.scope"
        case .chess: return "checkerboard.rectangle"
        }
    }

    public var shortcutDigit: String {
        switch self {
        case .notebooks: return "1"
        case .graph: return "2"
        case .matrix: return "3"
        case .points: return "4"
        case .chess: return "5"
        }
    }
}

public enum CPHIndexingMode: String, Codable, Sendable {
    case zero
    case one
}

public struct CPHToastMessage: Identifiable, Equatable, Sendable {
    public let id = UUID()
    public let text: String
    public let kind: Kind

    public enum Kind: Sendable {
        case info, success, warning, error
    }
}

/// Snapshot payload sent from any visualizer directly onto a Notebook page.
public struct VisualizerSnapshotPayload: Identifiable, Codable, Sendable {
    public let id: UUID
    public let sourceModule: CPHModule
    public let title: String
    public let summary: String
    public let pngData: Data
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        sourceModule: CPHModule,
        title: String,
        summary: String,
        pngData: Data,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.sourceModule = sourceModule
        self.title = title
        self.summary = summary
        self.pngData = pngData
        self.createdAt = createdAt
    }
}

@Observable
public final class AppWorkspaceState {
    public var activeModule: CPHModule = .notebooks
    public var themeMode: CPHThemeMode = .obsidian
    public var indexingMode: CPHIndexingMode = .zero
    public var isReversedIndexing: Bool = false
    public var isSidebarVisible: Bool = true
    public var isFullDisplayMode: Bool = false
    public var isShortcutsHelpPresented: Bool = false
    private var sidebarBeforeFullDisplay: Bool = true

    /// Pending snapshot queued from a visualizer to embed into the active Notebook page.
    public var pendingSnapshot: VisualizerSnapshotPayload?

    /// Active toast banner displayed at bottom-center.
    public var toast: CPHToastMessage?

    public var palette: CPHPalette {
        CPHPalette.forTheme(themeMode)
    }

    public init() {}

    public func showToast(_ text: String, kind: CPHToastMessage.Kind = .info) {
        let msg = CPHToastMessage(text: text, kind: kind)
        toast = msg
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2.4))
            if self?.toast?.id == msg.id {
                self?.toast = nil
            }
        }
    }

    public func displayIndex(_ raw: Int, count: Int) -> Int {
        let base = isReversedIndexing ? max(0, count - 1 - raw) : raw
        return indexingMode == .one ? base + 1 : base
    }

    public func fromDisplayIndex(_ display: Int, count: Int) -> Int {
        let unshifted = indexingMode == .one ? display - 1 : display
        let mapped = isReversedIndexing ? (count - 1 - unshifted) : unshifted
        return min(max(0, mapped), max(0, count - 1))
    }

    public func toggleIndexingBase() {
        indexingMode = (indexingMode == .zero) ? .one : .zero
        showToast("Indexing switched to \(indexingMode == .zero ? "0-idx" : "1-idx")")
    }

    public func toggleFullDisplayMode() {
        if !isFullDisplayMode {
            sidebarBeforeFullDisplay = isSidebarVisible
            isSidebarVisible = false
            isFullDisplayMode = true
        } else {
            isFullDisplayMode = false
            isSidebarVisible = sidebarBeforeFullDisplay
        }
    }

    #if os(macOS)
    @MainActor
    public func toggleMacNativeFullScreen() {
        NSApplication.shared.keyWindow?.toggleFullScreen(nil)
    }
    #endif
}
