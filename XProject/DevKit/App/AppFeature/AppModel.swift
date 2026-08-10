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
    /// The app-wide settings store. Owned here rather than by the Settings scene
    /// because appearance and other preferences apply window-wide, whether or not
    /// the Settings section is on screen.
    public let settingsStore: SettingsStore
    /// The global ⌘K command palette. Owned here so a single surface spans every
    /// feature; its providers are wired in ``bootstrap()``.
    public let commandPalette = CommandPaletteStore()
    /// The app-wide in-app notification inbox.
    public let notificationCenter = NotificationCenterStore()
    /// The mock server store. Owned here so a running server and its request log
    /// survive navigating away from the Mock section.
    public let mockServerStore = MockEndpointStore()
    /// The app-wide transient toast presenter.
    public let toastCenter = ToastCenter()
    public var selectedSection: AppSection = .workspaces

    /// Non-nil when the on-disk store failed and an in-memory fallback is in use.
    public private(set) var storageWarning: String?

    private let logger = DevKitLogger(category: .app)

    public init() {
        if let container = try? AppSchema.makeContainer() {
            self.container = container
            storageWarning = nil
        } else {
            // Last-resort fallback so the app still launches; data won't persist.
            container = Self.makeInMemoryContainerOrCrash()
            storageWarning = "The on-disk data store could not be opened; changes will not be saved."
        }
        pluginRegistry = PluginRegistry(hostVersion: Self.hostVersion)
        settingsStore = SettingsStore(
            repository: SwiftDataSettingsRepository(modelContainer: container),
            secureStore: KeychainSecureStore()
        )
        logger.info("AppModel initialized (\(AppSchema.models.count) models).")
    }

    /// Loads persisted settings and activates plugins. Called once when the root
    /// view appears.
    public func bootstrap() async {
        await settingsStore.load()
        configureCommandPalette()
        if let storageWarning {
            notificationCenter.post(
                title: "Storage Unavailable",
                message: storageWarning,
                level: .warning,
                source: "Storage"
            )
        }
        await bootstrapPlugins()
        let pluginCount = await pluginRegistry.allInstalled().count
        if pluginCount > 0 {
            notificationCenter.post(
                title: "Plugins Ready",
                message: "\(pluginCount) plugin\(pluginCount == 1 ? "" : "s") loaded.",
                level: .success,
                source: "Plugins"
            )
        }
    }

    /// Wires the command palette's providers now that all dependencies exist.
    private func configureCommandPalette() {
        let projectsRepository = SwiftDataProjectsRepository(modelContainer: container)
        commandPalette.configure(providers: [
            NavigationCommandProvider { [weak self] section in self?.selectedSection = section },
            ProjectsCommandProvider(repository: projectsRepository) { [weak self] _ in
                self?.selectedSection = .projects
            },
            PluginCommandProvider(registry: pluginRegistry),
        ])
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
