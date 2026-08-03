import Foundation
import SwiftData

/// Owns the application's SwiftData `ModelContainer`.
///
/// A single controller is created at launch and injected wherever persistence
/// is needed. Feature `@ModelActor` repositories are constructed from its
/// ``container``. Passing `inMemory: true` yields an ephemeral store for tests
/// and previews.
public struct PersistenceController: Sendable {
    public let container: ModelContainer

    private static let logger = DevKitLogger(category: .persistence)

    /// Builds a controller for the given model types.
    ///
    /// - Parameters:
    ///   - models: The `PersistentModel` types comprising the schema. Each
    ///     feature contributes its own models, composed here at the root.
    ///   - inMemory: When `true`, data is not written to disk.
    public init(models: [any PersistentModel.Type], inMemory: Bool = false) throws {
        let schema = Schema(models)
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        do {
            self.container = try ModelContainer(
                for: schema,
                configurations: [configuration]
            )
            Self.logger.info(
                "Opened data store (\(models.count) models, inMemory: \(inMemory))."
            )
        } catch {
            Self.logger.error("Failed to open data store: \(String(describing: error))")
            throw PersistenceError.containerInitializationFailed(
                reason: String(describing: error)
            )
        }
    }
}
