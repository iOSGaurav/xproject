import Foundation
import Observation

/// The observable state for the Plugins settings pane.
///
/// A thin management surface over the already-built ``PluginRegistry``: it lists
/// installed plugins, toggles their activation, and records capability grants.
/// It introduces no new plugin infrastructure — the registry remains the single
/// authority on lifecycle and permissions.
@MainActor
@Observable
public final class PluginsSettingsModel {
    public private(set) var plugins: Loadable<[InstalledPlugin]> = .idle

    private let registry: PluginRegistry
    private let logger = DevKitLogger(category: .plugin)

    public init(registry: PluginRegistry) {
        self.registry = registry
    }

    /// Loads installed plugins, sorted by display name for stable presentation.
    public func load() async {
        plugins = .loading
        let installed = await registry.allInstalled()
            .sorted { $0.manifest.name.localizedCaseInsensitiveCompare($1.manifest.name) == .orderedAscending }
        plugins = .loaded(installed)
    }

    /// Activates or deactivates a plugin, then refreshes the list.
    public func setEnabled(_ enabled: Bool, for id: String) async {
        if enabled {
            do {
                try await registry.activate(id: id)
            } catch {
                logger.error("Failed to activate plugin \(id): \(String(describing: error))")
            }
        } else {
            await registry.deactivate(id: id)
        }
        await load()
    }

    /// Toggles a single capability grant for a plugin, then refreshes.
    public func setCapability(
        _ capability: PluginCapability,
        granted: Bool,
        for plugin: InstalledPlugin
    ) async {
        var granted0 = plugin.grantedCapabilities
        if granted {
            granted0.insert(capability)
        } else {
            granted0.remove(capability)
        }
        await registry.grant(capabilities: granted0, to: plugin.id)
        await load()
    }

    /// Whether a plugin is currently active.
    public func isEnabled(_ plugin: InstalledPlugin) -> Bool {
        plugin.state == .active
    }
}
