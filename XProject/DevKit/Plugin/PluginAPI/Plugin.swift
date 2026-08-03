import Foundation

/// The contract every plugin implements.
///
/// Conformers are reference types isolated to the main actor — annotate the
/// class `@MainActor`, which also makes it `Sendable` so the host registry can
/// hold and drive it across isolation boundaries safely.
///
/// ```swift
/// @MainActor
/// final class MyPlugin: Plugin {
///     let metadata = PluginMetadata(id: "dev.example.hello", name: "Hello",
///                                   version: SemanticVersion(major: 1, minor: 0, patch: 0),
///                                   summary: "Says hello.", author: "Example")
///     func activate(context: any PluginContext) async throws { /* register commands */ }
///     func deactivate() async { /* tear down */ }
/// }
/// ```
public protocol Plugin: AnyObject, Sendable {
    /// Identity and presentation metadata. Safe to read from any isolation.
    nonisolated var metadata: PluginMetadata { get }

    /// Called once when the plugin becomes active. Register commands, start
    /// observers, and prepare state here. Throwing marks the plugin failed.
    @MainActor func activate(context: any PluginContext) async throws

    /// Called when the plugin is deactivated or uninstalled. Release resources
    /// and stop any ongoing work.
    @MainActor func deactivate() async
}
