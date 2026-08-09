import Foundation
import Observation

/// The observable state and behavior for application settings.
///
/// A main-actor `@Observable` view model that holds the live ``AppSettings`` and
/// mediates every mutation through the injected repository (for persistence) and
/// secure store (for secrets). Unlike other feature stores it is owned by the
/// app composition root, because appearance and other preferences apply
/// window-wide regardless of which section is on screen.
///
/// Settings always have a value — defaults until the first load completes — so
/// state is a plain ``AppSettings`` rather than a ``Loadable``.
@MainActor
@Observable
public final class SettingsStore {
    public private(set) var settings: AppSettings

    private let repository: any SettingsRepositoryProtocol
    private let secureStore: any SecureStore
    private let logger = DevKitLogger(category: .settings)

    public init(
        repository: any SettingsRepositoryProtocol,
        secureStore: any SecureStore,
        initial: AppSettings = .default
    ) {
        self.repository = repository
        self.secureStore = secureStore
        settings = initial
    }

    /// The live theme derived from appearance settings, projected into the
    /// environment by the app shell.
    public var theme: Theme {
        Theme(
            appearance: Self.themeAppearance(settings.appearance.preference),
            accentColorHex: settings.appearance.accentColorHex,
            prefersLiquidGlass: settings.appearance.prefersLiquidGlass
        )
    }

    // MARK: Loading

    /// Loads persisted settings and reconciles secret-presence flags with the
    /// secure store, so the UI reflects the true state of stored API keys.
    public func load() async {
        do {
            var loaded = try await repository.load()
            loaded.ai.providers = await reconcileKeyPresence(loaded.ai.providers)
            settings = loaded
            logger.info("Loaded settings (\(loaded.ai.providers.count) AI providers).")
        } catch {
            logger.error("Failed to load settings; using defaults: \(String(describing: error))")
        }
    }

    // MARK: Appearance

    public func setAppearancePreference(_ preference: AppearancePreference) {
        settings.appearance.preference = preference
        persist()
    }

    public func setAccentColor(hex: String) {
        settings.appearance.accentColorHex = hex
        persist()
    }

    public func setLiquidGlassEnabled(_ enabled: Bool) {
        settings.appearance.prefersLiquidGlass = enabled
        persist()
    }

    // MARK: AI providers

    /// Adds a provider of the given kind, making it the default if none is set.
    @discardableResult
    public func addProvider(kind: AIProviderKind) -> AIProviderConfiguration {
        let configuration = AIProviderConfiguration(kind: kind)
        settings.ai.providers.append(configuration)
        if settings.ai.defaultProviderID == nil {
            settings.ai.defaultProviderID = configuration.id
        }
        persist()
        return configuration
    }

    /// Persists edited non-secret fields of an existing provider.
    public func updateProvider(_ configuration: AIProviderConfiguration) {
        guard let index = settings.ai.providers.firstIndex(where: { $0.id == configuration.id }) else { return }
        // Preserve the authoritative key-presence flag; edits never fabricate it.
        var updated = configuration
        updated.hasAPIKey = settings.ai.providers[index].hasAPIKey
        settings.ai.providers[index] = updated
        persist()
    }

    /// Removes a provider and deletes its stored API key.
    public func removeProvider(id: AIProviderConfiguration.ID) async {
        guard let index = settings.ai.providers.firstIndex(where: { $0.id == id }) else { return }
        let configuration = settings.ai.providers[index]
        do {
            try await secureStore.removeValue(forKey: configuration.secureStoreKey)
        } catch {
            logger.error("Failed to delete API key for provider \(id): \(String(describing: error))")
        }
        settings.ai.providers.remove(at: index)
        if settings.ai.defaultProviderID == id {
            settings.ai.defaultProviderID = settings.ai.providers.first?.id
        }
        persist()
    }

    public func setDefaultProvider(id: AIProviderConfiguration.ID) {
        guard settings.ai.providers.contains(where: { $0.id == id }) else { return }
        settings.ai.defaultProviderID = id
        persist()
    }

    /// Stores (or, with `nil`/empty, clears) a provider's API key in the secure
    /// store and updates the mirrored presence flag.
    public func setAPIKey(_ key: String?, for id: AIProviderConfiguration.ID) async {
        guard let index = settings.ai.providers.firstIndex(where: { $0.id == id }) else { return }
        let configuration = settings.ai.providers[index]
        let trimmed = key?.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            if let trimmed, !trimmed.isEmpty {
                try await secureStore.set(trimmed, forKey: configuration.secureStoreKey)
                settings.ai.providers[index].hasAPIKey = true
            } else {
                try await secureStore.removeValue(forKey: configuration.secureStoreKey)
                settings.ai.providers[index].hasAPIKey = false
            }
            persist()
        } catch {
            logger.error("Failed to store API key for provider \(id): \(String(describing: error))")
        }
    }

    /// Retrieves a provider's API key from the secure store, if present.
    public func apiKey(for id: AIProviderConfiguration.ID) async -> String? {
        guard let configuration = settings.ai.providers.first(where: { $0.id == id }) else { return nil }
        do {
            return try await secureStore.string(forKey: configuration.secureStoreKey)
        } catch {
            logger.error("Failed to read API key for provider \(id): \(String(describing: error))")
            return nil
        }
    }

    // MARK: Keyboard shortcuts

    /// The effective shortcut for a command: the user's override, or the default.
    public func shortcut(for command: ShortcutCommand) -> KeyboardShortcut {
        settings.shortcutOverrides.first { $0.commandID == command.id } ?? command.defaultShortcut
    }

    public func isOverridden(_ command: ShortcutCommand) -> Bool {
        settings.shortcutOverrides.contains { $0.commandID == command.id }
    }

    /// Records a user override for a command's shortcut.
    public func setShortcut(_ shortcut: KeyboardShortcut) {
        settings.shortcutOverrides.removeAll { $0.commandID == shortcut.commandID }
        settings.shortcutOverrides.append(shortcut)
        persist()
    }

    /// Clears a command's override, restoring its default.
    public func resetShortcut(commandID: String) {
        let countBefore = settings.shortcutOverrides.count
        settings.shortcutOverrides.removeAll { $0.commandID == commandID }
        if settings.shortcutOverrides.count != countBefore { persist() }
    }

    // MARK: Developer & updates

    public func updateDeveloper(_ mutate: (inout DeveloperSettings) -> Void) {
        mutate(&settings.developer)
        persist()
    }

    public func updateUpdates(_ mutate: (inout UpdateSettings) -> Void) {
        mutate(&settings.updates)
        persist()
    }

    /// Stamps the last-checked time; the actual update check is performed by the
    /// updates subsystem when that module lands.
    public func recordUpdateCheck(at date: Date = Date()) {
        settings.updates.lastCheckedAt = date
        persist()
    }

    // MARK: Persistence

    /// Schedules an asynchronous save of the current settings snapshot. Failures
    /// are logged, not surfaced, since a transient save failure must not block
    /// the user from continuing to change preferences.
    private func persist() {
        let snapshot = settings
        let repository = repository
        let logger = logger
        Task {
            do {
                try await repository.save(snapshot)
            } catch {
                logger.error("Failed to persist settings: \(String(describing: error))")
            }
        }
    }

    private func reconcileKeyPresence(
        _ providers: [AIProviderConfiguration]
    ) async -> [AIProviderConfiguration] {
        var result = providers
        for index in result.indices where result[index].kind.requiresAPIKey {
            let present = await (try? secureStore.contains(result[index].secureStoreKey)) ?? result[index].hasAPIKey
            result[index].hasAPIKey = present
        }
        return result
    }

    private static func themeAppearance(_ preference: AppearancePreference) -> Theme.Appearance {
        switch preference {
        case .system: .system
        case .light: .light
        case .dark: .dark
        }
    }
}
