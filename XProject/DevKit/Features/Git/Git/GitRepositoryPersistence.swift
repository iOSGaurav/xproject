import Foundation
import SwiftData

/// SwiftData persistence for the list of repositories the user has added.
@Model
final class GitRepositoryModel {
    @Attribute(.unique) var id: String
    var name: String
    var path: String
    var addedAt: Date

    init(_ ref: GitRepositoryRef) {
        self.id = ref.id.rawValue
        self.name = ref.name
        self.path = ref.path
        self.addedAt = ref.addedAt
    }

    func toDomain() -> GitRepositoryRef {
        GitRepositoryRef(
            id: Identifier<GitRepositoryRef>(id),
            name: name,
            path: path,
            addedAt: addedAt
        )
    }
}

/// The persistence models the Git feature contributes to the app-wide schema.
public enum GitPersistence {
    public static let models: [any PersistentModel.Type] = [GitRepositoryModel.self]
}

/// The persistence boundary for the repository list.
protocol GitRepositoryListStore: Sendable {
    func all() async throws -> [GitRepositoryRef]
    func add(_ ref: GitRepositoryRef) async throws
    func remove(id: GitRepositoryRef.ID) async throws
}

/// SwiftData-backed repository-list store.
@ModelActor
actor SwiftDataGitRepositoryListStore: GitRepositoryListStore {
    func all() async throws -> [GitRepositoryRef] {
        let descriptor = FetchDescriptor<GitRepositoryModel>(
            sortBy: [SortDescriptor(\.addedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDomain() }
    }

    func add(_ ref: GitRepositoryRef) async throws {
        modelContext.insert(GitRepositoryModel(ref))
        try modelContext.save()
    }

    func remove(id: GitRepositoryRef.ID) async throws {
        let rawID = id.rawValue
        try modelContext.delete(
            model: GitRepositoryModel.self,
            where: #Predicate { $0.id == rawID }
        )
        try modelContext.save()
    }
}
