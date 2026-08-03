import Foundation

/// An actor-isolated, in-memory ``Repository`` implementation.
///
/// The default repository for unit tests and SwiftUI previews: fast,
/// dependency-free, and deterministic. Because it is an actor, concurrent
/// access is serialized without any explicit locking.
public actor InMemoryRepository<Entity: Identifiable & Sendable>: Repository
    where Entity.ID: Sendable & Hashable {

    private var storage: [Entity.ID: Entity]

    public init(_ initialEntities: [Entity] = []) {
        self.storage = Dictionary(
            initialEntities.map { ($0.id, $0) },
            uniquingKeysWith: { _, latest in latest }
        )
    }

    public func all() async throws -> [Entity] {
        Array(storage.values)
    }

    public func fetch(id: Entity.ID) async throws -> Entity? {
        storage[id]
    }

    public func save(_ entity: Entity) async throws {
        storage[entity.id] = entity
    }

    public func delete(id: Entity.ID) async throws {
        storage[id] = nil
    }

    /// The current number of stored entities. Convenient for assertions.
    public var count: Int { storage.count }
}
