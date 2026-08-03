import Foundation

/// A small ergonomic builder for assembling a plugin's commands.
///
/// Lets authors declare commands fluently in `activate`, then register them all
/// at once:
///
/// ```swift
/// let commands = CommandGroupBuilder(pluginID: metadata.id)
///     .command(named: "Say Hello", systemImage: "hand.wave") { context.info("Hello!") }
///     .build()
/// for command in commands { try await context.register(command: command) }
/// ```
public struct CommandGroupBuilder {
    private let pluginID: String
    private var commands: [PluginCommand] = []

    public init(pluginID: String) {
        self.pluginID = pluginID
    }

    /// Appends a command, deriving a stable id namespaced to the plugin.
    public func command(
        named title: String,
        subtitle: String? = nil,
        systemImage: String = "command",
        keywords: [String] = [],
        handler: @escaping @Sendable () async throws -> Void
    ) -> CommandGroupBuilder {
        var copy = self
        let slug = title.lowercased().replacingOccurrences(of: " ", with: "-")
        copy.commands.append(
            PluginCommand(
                id: "\(pluginID).\(slug)",
                title: title,
                subtitle: subtitle,
                systemImage: systemImage,
                keywords: keywords,
                handler: handler
            )
        )
        return copy
    }

    /// Returns the accumulated commands.
    public func build() -> [PluginCommand] {
        commands
    }
}
