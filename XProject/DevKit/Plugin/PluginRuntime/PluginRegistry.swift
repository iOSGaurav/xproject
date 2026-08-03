import Foundation

/// The central authority that owns the plugin lifecycle.
///
/// Responsibilities:
/// - track installed plugins and their state,
/// - register built-in providers and install on-disk bundles,
/// - record capability grants and forward them to the ``PermissionBroker``,
/// - resolve dependency order, and
/// - activate/deactivate plugins, wiring each a permission-gated context.
///
/// As an actor, all mutation is serialized; plugins (being `@MainActor` and
/// therefore `Sendable`) are driven via `await` hops to the main actor.
public actor PluginRegistry {
    private var installed: [String: InstalledPlugin] = [:]
    private var providers: [String: any PluginProvider] = [:]
    private var activeInstances: [String: any Plugin] = [:]

    private let broker: PermissionBroker
    private let storage: PluginStorage
    private let commandCenter: PluginCommandCenter
    private let httpClient: any HTTPClient
    private let loader: PluginLoader
    private let resolver = DependencyResolver()
    private let logger = DevKitLogger(category: .plugin)

    public init(
        hostVersion: SemanticVersion,
        broker: PermissionBroker = PermissionBroker(),
        storage: PluginStorage = PluginStorage(),
        commandCenter: PluginCommandCenter = PluginCommandCenter(),
        httpClient: any HTTPClient = URLSessionHTTPClient()
    ) {
        self.broker = broker
        self.storage = storage
        self.commandCenter = commandCenter
        self.httpClient = httpClient
        self.loader = PluginLoader(hostVersion: hostVersion)
    }

    // MARK: Installation

    /// Registers a built-in provider and installs its plugin record.
    public func register(provider: any PluginProvider) {
        providers[provider.manifest.id] = provider
        install(manifest: provider.manifest, bundleURL: nil)
    }

    /// Installs a plugin from its manifest (and optional bundle location).
    @discardableResult
    public func install(manifest: PluginManifest, bundleURL: URL?) -> InstalledPlugin {
        let record = InstalledPlugin(manifest: manifest, bundleURL: bundleURL)
        installed[manifest.id] = record
        return record
    }

    /// Discovers and installs every valid bundle in the given directories.
    public func discoverAndInstall(in directories: [URL]) {
        for discovered in loader.discover(in: directories) {
            install(manifest: discovered.manifest, bundleURL: discovered.bundleURL)
        }
    }

    // MARK: Permissions

    /// Records the user's capability grants for a plugin.
    public func grant(capabilities: Set<PluginCapability>, to id: String) async {
        guard var record = installed[id] else { return }
        record.grantedCapabilities = capabilities
        installed[id] = record
        await broker.setGrants(capabilities, for: id)
    }

    // MARK: Resolution

    /// Returns plugin ids in a safe activation order (dependencies first).
    public func resolveActivationOrder() throws -> [String] {
        let nodes = installed.values.map { record in
            DependencyResolver.Node(
                id: record.manifest.id,
                version: record.manifest.version,
                dependencies: record.manifest.dependencies.compactMap { dependency in
                    VersionRequirement(dependency.versionRequirement).map {
                        DependencyResolver.Requirement(id: dependency.id, requirement: $0)
                    }
                }
            )
        }
        return try resolver.resolve(Array(nodes))
    }

    // MARK: Activation

    /// Activates a single plugin, instantiating it and handing it a context.
    public func activate(id: String) async throws {
        guard let record = installed[id] else { throw PluginError.notFound(id: id) }
        guard activeInstances[id] == nil else { return }

        let plugin = try await instantiate(record)
        let context = makeContext(for: record)

        do {
            try await plugin.activate(context: context)
        } catch {
            update(id, state: .failed, reason: String(describing: error))
            throw PluginError.activationFailed(reason: String(describing: error))
        }

        activeInstances[id] = plugin
        update(id, state: .active, reason: nil)
        logger.info("Activated plugin \(id).")
    }

    /// Activates every installed plugin in dependency order.
    public func activateAll() async throws {
        for id in try resolveActivationOrder() {
            try await activate(id: id)
        }
    }

    /// Deactivates a plugin and withdraws its commands.
    public func deactivate(id: String) async {
        guard let plugin = activeInstances[id] else { return }
        await plugin.deactivate()
        activeInstances[id] = nil
        await commandCenter.removeCommands(for: id)
        update(id, state: .inactive, reason: nil)
        logger.info("Deactivated plugin \(id).")
    }

    /// Deactivates and removes a plugin entirely.
    public func uninstall(id: String) async {
        await deactivate(id: id)
        installed[id] = nil
        providers[id] = nil
        await broker.revokeAll(for: id)
    }

    // MARK: Queries

    public func allInstalled() -> [InstalledPlugin] {
        Array(installed.values)
    }

    public func plugin(id: String) -> InstalledPlugin? {
        installed[id]
    }

    /// Every command currently contributed by active plugins.
    public func commands() async -> [PluginCommand] {
        await commandCenter.allCommands()
    }

    // MARK: Internals

    private func instantiate(_ record: InstalledPlugin) async throws -> any Plugin {
        if let provider = providers[record.id] {
            return await provider.makePlugin()
        }
        if let bundleURL = record.bundleURL {
            let discovered = PluginLoader.Discovered(
                manifest: record.manifest,
                bundleURL: bundleURL
            )
            return try await loader.instantiate(discovered)
        }
        throw PluginError.loadFailed(reason: "No provider or bundle for \(record.id).")
    }

    private func makeContext(for record: InstalledPlugin) -> PluginContextLive {
        let readScopes = record.manifest.permissions
            .filter { $0.capability == .fileSystemRead }
            .compactMap(\.scope)
        let writeScopes = record.manifest.permissions
            .filter { $0.capability == .fileSystemWrite }
            .compactMap(\.scope)

        return PluginContextLive(
            pluginID: record.id,
            broker: broker,
            storage: storage,
            commandCenter: commandCenter,
            httpClient: httpClient,
            readScopes: readScopes,
            writeScopes: writeScopes
        )
    }

    private func update(_ id: String, state: PluginState, reason: String?) {
        guard var record = installed[id] else { return }
        record.state = state
        record.failureReason = reason
        installed[id] = record
    }
}
