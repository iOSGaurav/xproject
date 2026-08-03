import Foundation
import Observation
import SwiftData

/// The application composition root.
///
/// Owns the shared `ModelContainer`, the plugin registry, and the selected
/// section. Constructed once at launch and injected into the root view.
@MainActor
@Observable
public final class AppModel {
    /// The app's version, advertised to plugins for compatibility checks.
    public static let hostVersion = SemanticVersion(major: 1, minor: 0, patch: 0)

    public let container: ModelContainer
    public let pluginRegistry: PluginRegistry
    public var selectedSection: AppSection = .workspaces

    /// Non-nil when the on-disk store failed and an in-memory fallback is in use.
    public private(set) var storageWarning: String?

    private let logger = DevKitLogger(category: .app)

    public init() {
        if let container = try? AppSchema.makeContainer() {
            self.container = container
            self.storageWarning = nil
        } else {
            // Last-resort fallback so the app still launches; data won't persist.
            self.container = Self.makeInMemoryContainerOrCrash()
            self.storageWarning = "The on-disk data store could not be opened; changes will not be saved."
        }
        self.pluginRegistry = PluginRegistry(hostVersion: Self.hostVersion)
        logger.info("AppModel initialized (\(AppSchema.models.count) models).")
    }

    /// Discovers and activates plugins from the standard plugins directory.
    /// A no-op when the directory is absent, which is the common case today.
    public func bootstrapPlugins() async {
        let directories = Self.pluginDirectories()
        await pluginRegistry.discoverAndInstall(in: directories)
        do {
            try await pluginRegistry.activateAll()
        } catch {
            logger.error("Plugin activation failed: \(String(describing: error))")
        }
    }

    private static func pluginDirectories() -> [URL] {
        let support = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first
        guard let support else { return [] }
        return [support.appendingPathComponent("DevKit/Plugins", isDirectory: true)]
    }

    private static func makeInMemoryContainerOrCrash() -> ModelContainer {
        do {
            return try AppSchema.makeContainer(inMemory: true)
        } catch {
            // An in-memory container has no external dependencies; failure here
            // indicates a fundamentally broken schema, which must be fixed in code.
            preconditionFailure("Failed to build in-memory container: \(error)")
        }
    }
}
