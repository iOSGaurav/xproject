import Foundation
import Security

/// A ``SecureStore`` backed by the macOS Keychain.
///
/// Each value is a generic-password item scoped to a fixed service string, so
/// DevKit's secrets are namespaced away from other apps and from one another by
/// account (`key`). The type is an `actor` so concurrent callers are serialized
/// without the Keychain's own reentrancy concerns leaking into call sites.
///
/// Accessibility is `afterFirstUnlock`: secrets are readable while the Mac is
/// unlocked following a boot, which suits a foreground developer tool while
/// still keeping items encrypted at rest.
public actor KeychainSecureStore: SecureStore {
    private let service: String
    private let logger = DevKitLogger(category: .security)

    /// - Parameter service: The Keychain service namespace. Defaults to the app's
    ///   reverse-DNS subsystem so all DevKit secrets share one logical vault.
    public init(service: String = "\(DevKitLogger.subsystem).secrets") {
        self.service = service
    }

    public func string(forKey key: String) async throws -> String? {
        var query = baseQuery(for: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        switch status {
        case errSecSuccess:
            guard let data = item as? Data else { throw SecureStoreError.dataCorrupted }
            guard let value = String(data: data, encoding: .utf8) else {
                throw SecureStoreError.dataCorrupted
            }
            return value
        case errSecItemNotFound:
            return nil
        default:
            logger.error("Keychain read failed for account (status \(status)).")
            throw SecureStoreError.keychainFailure(status: status)
        }
    }

    public func set(_ value: String, forKey key: String) async throws {
        let data = Data(value.utf8)
        let query = baseQuery(for: key)

        // Prefer an in-place update; fall back to insertion when absent.
        let attributes = [kSecValueData as String: data] as CFDictionary
        let updateStatus = SecItemUpdate(query as CFDictionary, attributes)

        switch updateStatus {
        case errSecSuccess:
            return
        case errSecItemNotFound:
            var insert = query
            insert[kSecValueData as String] = data
            insert[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            let addStatus = SecItemAdd(insert as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                logger.error("Keychain insert failed (status \(addStatus)).")
                throw SecureStoreError.keychainFailure(status: addStatus)
            }
        default:
            logger.error("Keychain update failed (status \(updateStatus)).")
            throw SecureStoreError.keychainFailure(status: updateStatus)
        }
    }

    public func removeValue(forKey key: String) async throws {
        let status = SecItemDelete(baseQuery(for: key) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            logger.error("Keychain delete failed (status \(status)).")
            throw SecureStoreError.keychainFailure(status: status)
        }
    }

    private func baseQuery(for account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }
}
