import Foundation

/// Searches installed plugins by name, summary, author, and id; selecting a
/// result opens the Plugins settings pane.
@MainActor
public struct PluginsSearchProvider: SearchProvider {
    public let category = SearchCategory.plugins
    private let registry: PluginRegistry

    public init(registry: PluginRegistry) {
        self.registry = registry
    }

    public func results(for query: String) async -> [SearchResult] {
        let installed = await registry.allInstalled()
        return installed.compactMap { plugin in
            let manifest = plugin.manifest
            let candidates = [manifest.name, manifest.summary, manifest.author, manifest.id]
            guard let score = FuzzyMatcher.bestScore(query: query, candidates: candidates) else { return nil }
            return SearchResult(
                id: "plugin.\(manifest.id)",
                title: manifest.name,
                subtitle: "\(manifest.author) · v\(manifest.version)",
                systemImage: manifest.iconSystemImage,
                category: .plugins,
                score: score,
                action: .navigate(.settings)
            )
        }
    }
}
