import Foundation

/// The abstract persistence boundary for a single entity type.
///
/// Features depend on `Repository` rather than on SwiftData directly, so their
/// business logic is storage-agnostic and trivially testable against
/// ``InMemoryRepository``. Concrete SwiftData-backed repositories are provided
/// per feature via `@ModelActor` implementations.
public protocol Repository<Entity>: Sendable {
    associatedtype Entity: Identifiable & Sendable where Entity.ID: Sendable

    /// Returns every stored entity.
    func all() async throws -> [Entity]

    /// Returns the entity with the given identifier, or `nil` if absent.
    func fetch(id: Entity.ID) async throws -> Entity?

    /// Inserts a new entity or updates the existing one with the same id.
    func save(_ entity: Entity) async throws

    /// Removes the entity with the given identifier. A no-op if it is absent.
    func delete(id: Entity.ID) async throws
}

public extension Repository {
    /// Convenience for persisting several entities in sequence.
    func save(_ entities: [Entity]) async throws {
        for entity in entities {
            try await save(entity)
        }
    }
}
