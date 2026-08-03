import Foundation

/// Immutable identity and presentation metadata for a plugin.
///
/// Derived from the plugin's manifest and exposed to the host for listing,
/// searching, and displaying plugins. The ``id`` is a reverse-DNS string that
/// uniquely and stably identifies the plugin across versions.
public struct PluginMetadata: Sendable, Hashable, Codable, Identifiable {
    public let id: String
    public let name: String
    public let version: SemanticVersion
    public let summary: String
    public let author: String
    public let iconSystemImage: String

    public init(
        id: String,
        name: String,
        version: SemanticVersion,
        summary: String,
        author: String,
        iconSystemImage: String = "puzzlepiece.extension"
    ) {
        self.id = id
        self.name = name
        self.version = version
        self.summary = summary
        self.author = author
        self.iconSystemImage = iconSystemImage
    }
}
