import Foundation

/// The persistence boundary for application settings.
///
/// Settings are a singleton record. `load` always yields a value — the stored
/// one, or ``AppSettings/default`` when nothing has been saved yet — so callers
/// never handle an "absent" case. Defined in the interface so the store and
/// views depend only on this contract; the implementation is SwiftData-backed
/// and tests use an in-memory conformer.
public protocol SettingsRepositoryProtocol: Sendable {
    func load() async throws -> AppSettings
    func save(_ settings: AppSettings) async throws
}
