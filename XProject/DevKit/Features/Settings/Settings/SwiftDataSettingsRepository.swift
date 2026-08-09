import Foundation
import SwiftData

/// A SwiftData-backed ``SettingsRepositoryProtocol``.
///
/// `@ModelActor` isolates a `ModelContext` to this actor, keeping persistence
/// off the main thread. The singleton record is upserted on save; on load a
/// missing or unreadable record yields ``AppSettings/default`` rather than an
/// error, since settings must always be available.
@ModelActor
public actor SwiftDataSettingsRepository: SettingsRepositoryProtocol {
    public func load() async throws -> AppSettings {
        guard let record = try fetchRecord() else { return .default }
        do {
            return try JSONDecoder().decode(AppSettings.self, from: record.payload)
        } catch {
            // A settings record that fails to decode (e.g. a corrupt store)
            // should not brick the app; fall back to defaults and log.
            DevKitLogger(category: .settings)
                .error("Settings payload was unreadable; using defaults: \(String(describing: error))")
            return .default
        }
    }

    public func save(_ settings: AppSettings) async throws {
        let data: Data
        do {
            data = try JSONEncoder().encode(settings)
        } catch {
            throw SettingsPersistenceFailure.encodingFailed(String(describing: error))
        }

        if let record = try fetchRecord() {
            record.payload = data
        } else {
            modelContext.insert(SettingsRecordModel(payload: data))
        }

        do {
            try modelContext.save()
        } catch {
            throw SettingsPersistenceFailure.saveFailed(String(describing: error))
        }
    }

    private func fetchRecord() throws -> SettingsRecordModel? {
        let id = SettingsRecordModel.singletonID
        var descriptor = FetchDescriptor<SettingsRecordModel>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }
}

/// A local error so the repository need not import the persistence layer's error
/// type across the interface seam.
private enum SettingsPersistenceFailure: DevKitError {
    case encodingFailed(String)
    case saveFailed(String)

    var code: String {
        switch self {
        case .encodingFailed: "settings.persistence.encodingFailed"
        case .saveFailed: "settings.persistence.saveFailed"
        }
    }

    var message: String { "Your settings could not be saved." }

    var underlyingDescription: String? {
        switch self {
        case let .encodingFailed(reason), let .saveFailed(reason): reason
        }
    }
}
