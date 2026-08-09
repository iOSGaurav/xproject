import Foundation

/// Surfaces every command contributed by active plugins in the palette,
/// re-dispatching a selection to the owning plugin's handler.
@MainActor
public struct PluginCommandProvider: PaletteCommandProvider {
    private let registry: PluginRegistry

    public init(registry: PluginRegistry) {
        self.registry = registry
    }

    public func commands() async -> [PaletteCommand] {
        let pluginCommands = await registry.commands()
        return pluginCommands.map { command in
            PaletteCommand(
                id: "plugin.\(command.id)",
                title: command.title,
                subtitle: command.subtitle,
                systemImage: command.systemImage,
                group: .plugins,
                keywords: command.keywords
            ) {
                do {
                    try await command.handler()
                } catch {
                    DevKitLogger(category: .plugin)
                        .error("Palette command \(command.id) failed: \(String(describing: error))")
                }
            }
        }
    }
}
