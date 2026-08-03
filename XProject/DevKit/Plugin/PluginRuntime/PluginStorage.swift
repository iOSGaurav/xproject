import Foundation

/// Per-plugin, file-backed key-value storage.
///
/// Each plugin gets an isolated JSON document under Application Support, so one
/// plugin can never read or clobber another's data. Access is serialized by the
/// actor and cached in memory for fast reads.
public actor PluginStorage {
    private let baseURL: URL
    private var caches: [String: [String: String]] = [:]
    private let logger = DevKitLogger(category: .plugin)

    public init(baseURL: URL? = nil) {
        if let baseURL {
            self.baseURL = baseURL
        } else {
            let support = FileManager.default
                .urls(for: .applicationSupportDirectory, in: .userDomainMask)
                .first ?? FileManager.default.temporaryDirectory
            self.baseURL = support.appendingPathComponent("DevKit/PluginStorage", isDirectory: true)
        }
    }

    public func value(forKey key: String, pluginID: String) -> String? {
        load(pluginID)[key]
    }

    public func setValue(_ value: String?, forKey key: String, pluginID: String) throws {
        var document = load(pluginID)
        document[key] = value
        caches[pluginID] = document
        try persist(document, pluginID: pluginID)
    }

    private func load(_ pluginID: String) -> [String: String] {
        if let cached = caches[pluginID] { return cached }
        let url = fileURL(for: pluginID)
        guard let data = try? Data(contentsOf: url),
              let document = try? JSONDecoder().decode([String: String].self, from: data) else {
            caches[pluginID] = [:]
            return [:]
        }
        caches[pluginID] = document
        return document
    }

    private func persist(_ document: [String: String], pluginID: String) throws {
        try FileManager.default.createDirectory(
            at: baseURL,
            withIntermediateDirectories: true
        )
        let data = try JSONEncoder().encode(document)
        try data.write(to: fileURL(for: pluginID), options: .atomic)
        logger.debug("Persisted storage for plugin \(pluginID).")
    }

    private func fileURL(for pluginID: String) -> URL {
        baseURL.appendingPathComponent("\(pluginID).json")
    }
}
