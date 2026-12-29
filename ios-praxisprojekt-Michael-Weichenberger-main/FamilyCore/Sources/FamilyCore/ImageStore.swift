import Foundation

/// Holt Bilddaten und merkt sie sich. Fragen zwei Stellen gleichzeitig nach demselben Bild,
/// wird es nur einmal geladen.
public actor ImageStore {
    private let backend: any FamilyBackend
    private let cache = NSCache<NSString, NSData>()
    private var running: [String: Task<Data, Error>] = [:]

    public init(backend: any FamilyBackend, memoryLimitBytes: Int = 96 * 1024 * 1024) {
        self.backend = backend
        cache.totalCostLimit = memoryLimitBytes
    }

    public func data(for path: String) async throws -> Data {
        if let hit = cache.object(forKey: path as NSString) { return hit as Data }
        if let task = running[path] { return try await task.value }
        let task = Task { [backend] in try await backend.imageData(path: path) }
        running[path] = task
        defer { running[path] = nil }
        let data = try await task.value
        cache.setObject(data as NSData, forKey: path as NSString, cost: data.count)
        return data
    }

    public func store(_ data: Data, for path: String) {
        cache.setObject(data as NSData, forKey: path as NSString, cost: data.count)
    }

    public func forget(_ paths: [String]) {
        for path in paths { cache.removeObject(forKey: path as NSString) }
    }
}
