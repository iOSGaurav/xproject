import Foundation

/// The registry of commands contributed by plugins.
///
/// Plugins register commands through their context; this actor aggregates them
/// so the command palette can present a unified list and re-dispatch selections
/// to the owning plugin. Commands are keyed by plugin so they can be withdrawn
/// wholesale when a plugin deactivates.
public actor PluginCommandCenter {
    private var commandsByPlugin: [String: [PluginCommand]] = [:]

    public init() {}

    /// Registers (or replaces, by id) a command for a plugin.
    public func register(_ command: PluginCommand, for pluginID: String) {
        var commands = commandsByPlugin[pluginID] ?? []
        commands.removeAll { $0.id == command.id }
        commands.append(command)
        commandsByPlugin[pluginID] = commands
    }

    /// Removes all commands contributed by a plugin.
    public func removeCommands(for pluginID: String) {
        commandsByPlugin[pluginID] = nil
    }

    /// Every currently-registered command across all plugins.
    public func allCommands() -> [PluginCommand] {
        commandsByPlugin.values.flatMap { $0 }
    }

    /// The commands contributed by a specific plugin.
    public func commands(for pluginID: String) -> [PluginCommand] {
        commandsByPlugin[pluginID] ?? []
    }
}
