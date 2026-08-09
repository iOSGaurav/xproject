import Foundation

/// A secure key–value store for small, sensitive strings such as API keys and
/// tokens.
///
/// The abstraction exists so callers depend on a capability, not on the Keychain
/// specifically: production uses ``KeychainSecureStore``; tests and previews use
/// ``InMemorySecureStore``. Values are always strings — this store is for
/// credentials, never for bulk data. Never route secrets through
/// ``DevKitLogger``; keep them confined to conformers of this protocol.
public protocol SecureStore: Sendable {
    /// Returns the value stored for `key`, or `nil` if none exists.
    func string(forKey key: String) async throws -> String?

    /// Stores `value` for `key`, replacing any existing value.
    func set(_ value: String, forKey key: String) async throws

    /// Removes any value stored for `key`. A no-op when the key is absent.
    func removeValue(forKey key: String) async throws

    /// Whether a non-empty value exists for `key`.
    func contains(_ key: String) async throws -> Bool
}

public extension SecureStore {
    func contains(_ key: String) async throws -> Bool {
        try await string(forKey: key)?.isEmpty == false
    }
}

/// Failures raised by a ``SecureStore``.
public enum SecureStoreError: DevKitError {
    /// The underlying Keychain call failed with the given OSStatus.
    case keychainFailure(status: Int32)
    /// A stored value could not be decoded as UTF-8 text.
    case dataCorrupted

    public var code: String {
        switch self {
        case .keychainFailure: "security.keychain.failure"
        case .dataCorrupted: "security.keychain.dataCorrupted"
        }
    }

    public var message: String {
        switch self {
        case .keychainFailure: "A secure value could not be stored or retrieved."
        case .dataCorrupted: "A stored secure value was unreadable."
        }
    }

    public var underlyingDescription: String? {
        switch self {
        case let .keychainFailure(status): "OSStatus \(status)"
        case .dataCorrupted: nil
        }
    }
}
