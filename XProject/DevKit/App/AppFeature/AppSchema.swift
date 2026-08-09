import Foundation
import SwiftData

/// Assembles the application-wide SwiftData schema from every feature's
/// contributed models.
///
/// The composition root is the one place that knows the full model set; each
/// feature exposes only its own `*Persistence.models`, keeping the schema
/// decoupled and additive — a new feature contributes its models here and
/// nowhere else.
public enum AppSchema {
    /// All persistent model types across the app.
    public static var models: [any PersistentModel.Type] {
        WorkspacePersistence.models
            + ProjectsPersistence.models
            + GitPersistence.models
            + SettingsPersistence.models
    }

    /// Builds the shared `ModelContainer`.
    public static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(models)
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
