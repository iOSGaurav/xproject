import Foundation

/// Supplies a built-in, in-process plugin.
///
/// First-party plugins and tests register a `PluginProvider` with the
/// ``PluginRegistry`` instead of shipping a loadable bundle. This exercises the
/// entire lifecycle — permissions, activation, commands — without `dlopen`, and
/// is the recommended way to bundle plugins with the app itself.
public protocol PluginProvider: Sendable {
    /// The manifest describing the built-in plugin.
    var manifest: PluginManifest { get }

    /// Constructs the plugin instance on the main actor.
    @MainActor func makePlugin() -> any Plugin
}
