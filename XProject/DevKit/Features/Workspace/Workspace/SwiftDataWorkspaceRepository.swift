import Foundation
import SwiftData

/// A SwiftData-backed ``WorkspaceRepositoryProtocol``.
///
/// `@ModelActor` gives the repository its own `ModelContext` isolated to the
/// actor, so all persistence work happens off the main thread and is
/// serialized without manual locking.
@ModelActor
public actor SwiftDataWorkspaceRepository: WorkspaceRepositoryProtocol {
    public func all() async throws -> [Workspace] {
        let descriptor = FetchDescriptor<WorkspaceModel>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDomain() }
    }

    public func fetch(id: Workspace.ID) async throws -> Workspace? {
        try model(withID: id.rawValue)?.toDomain()
    }

    public func save(_ workspace: Workspace) async throws {
        if let existing = try model(withID: workspace.id.rawValue) {
            existing.update(from: workspace)
        } else {
            modelContext.insert(WorkspaceModel(workspace))
        }
        try persist()
    }

    public func delete(id: Workspace.ID) async throws {
        let rawID = id.rawValue
        try modelContext.delete(
            model: WorkspaceModel.self,
            where: #Predicate { $0.id == rawID }
        )
        try persist()
    }

    private func model(withID rawID: String) throws -> WorkspaceModel? {
        var descriptor = FetchDescriptor<WorkspaceModel>(
            predicate: #Predicate { $0.id == rawID }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    private func persist() throws {
        do {
            try modelContext.save()
        } catch {
            throw PersistenceFailure.saveFailed(String(describing: error))
        }
    }
}

/// A local error so the repository need not import the persistence layer's
/// error type across the interface seam.
private enum PersistenceFailure: DevKitError {
    case saveFailed(String)

    var code: String { "workspace.persistence.saveFailed" }
    var message: String { "The workspace could not be saved." }
    var underlyingDescription: String? {
        switch self { case let .saveFailed(reason): reason }
    }
}
