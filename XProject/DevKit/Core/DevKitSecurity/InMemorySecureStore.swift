import Foundation

/// An in-memory ``SecureStore`` for tests and SwiftUI previews.
///
/// Keeps values in an actor-isolated dictionary so behavior matches the real
/// Keychain store (async, serialized) without touching the system Keychain,
/// which is unavailable or undesirable in those contexts.
public actor InMemorySecureStore: SecureStore {
    private var storage: [String: String]

    public init(seed: [String: String] = [:]) {
        storage = seed
    }

    public func string(forKey key: String) async throws -> String? {
        storage[key]
    }

    public func set(_ value: String, forKey key: String) async throws {
        storage[key] = value
    }

    public func removeValue(forKey key: String) async throws {
        storage[key] = nil
    }
}
