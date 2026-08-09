import Foundation

/// An in-memory ``SettingsRepositoryProtocol`` for tests and SwiftUI previews.
///
/// Holds settings in an actor-isolated value so behavior matches the SwiftData
/// repository (async, serialized) without a `ModelContainer`. Preferred in
/// previews, which cannot construct the `@ModelActor` SwiftData repository
/// inside the `#Preview` macro expansion.
public actor InMemorySettingsRepository: SettingsRepositoryProtocol {
    private var stored: AppSettings

    public init(_ initial: AppSettings = .default) {
        stored = initial
    }

    public func load() async throws -> AppSettings {
        stored
    }

    public func save(_ settings: AppSettings) async throws {
        stored = settings
    }
}
