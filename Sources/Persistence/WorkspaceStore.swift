import Foundation

/// Lightweight, atomic JSON & binary persistence in Application Support/CPH.
public final class WorkspaceStore: Sendable {
    public static let shared = WorkspaceStore()

    public let rootDirectory: URL

    public init(directory: URL? = nil) {
        if let directory {
            self.rootDirectory = directory
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            self.rootDirectory = appSupport.appendingPathComponent("CPH", isDirectory: true)
        }
        try? FileManager.default.createDirectory(at: rootDirectory, withIntermediateDirectories: true)
    }

    public func fileURL(for key: String) -> URL {
        let safe = key.replacingOccurrences(of: "/", with: "_")
        return rootDirectory.appendingPathComponent(safe)
    }

    public func saveCodable<T: Encodable>(_ value: T, key: String) {
        let url = fileURL(for: "\(key).json")
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(value) else { return }
        try? data.write(to: url, options: .atomic)
    }

    public func loadCodable<T: Decodable>(_ type: T.Type, key: String) -> T? {
        let url = fileURL(for: "\(key).json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    public func saveData(_ data: Data, key: String) {
        let url = fileURL(for: key)
        try? data.write(to: url, options: .atomic)
    }

    public func loadData(key: String) -> Data? {
        try? Data(contentsOf: fileURL(for: key))
    }

    public func delete(key: String) {
        try? FileManager.default.removeItem(at: fileURL(for: key))
    }
}
