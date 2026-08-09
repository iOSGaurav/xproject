import Foundation
import SwiftData

/// The SwiftData persistence record for application settings.
///
/// Settings are a singleton, so exactly one record exists, pinned to
/// ``singletonID``. The aggregate ``AppSettings`` value is stored as a single
/// JSON `payload`: settings are always loaded and saved as a whole, never
/// queried by field, so a blob is both simpler and more robust than mirroring
/// every nested type as a composite SwiftData attribute — a new sub-setting
/// needs no schema migration. Encoding and decoding live in the repository.
@Model
final class SettingsRecordModel {
    @Attribute(.unique) var id: String
    var payload: Data

    init(id: String = SettingsRecordModel.singletonID, payload: Data) {
        self.id = id
        self.payload = payload
    }

    /// The fixed identifier of the one-and-only settings record.
    static let singletonID = "app.settings"
}

/// The persistence models this feature contributes to the app-wide schema.
public enum SettingsPersistence {
    public static let models: [any PersistentModel.Type] = [SettingsRecordModel.self]
}
