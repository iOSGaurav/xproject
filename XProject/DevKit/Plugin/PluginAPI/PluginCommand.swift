import Foundation

/// An action a plugin contributes to the host.
///
/// Commands surface in the command palette and menus. Each carries display
/// metadata plus an async, `Sendable` handler the host invokes when the user
/// selects it. Contributing commands requires the ``PluginCapability/commands``
/// capability.
public struct PluginCommand: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String?
    public let systemImage: String
    /// Extra terms that match this command in search, beyond its title.
    public let keywords: [String]
    /// The work performed when the command is invoked.
    public let handler: @Sendable () async throws -> Void

    public init(
        id: String,
        title: String,
        subtitle: String? = nil,
        systemImage: String = "command",
        keywords: [String] = [],
        handler: @escaping @Sendable () async throws -> Void
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.keywords = keywords
        self.handler = handler
    }
}
