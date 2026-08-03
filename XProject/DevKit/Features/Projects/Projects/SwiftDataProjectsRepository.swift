import Foundation
import SwiftData

/// A SwiftData-backed ``ProjectsRepositoryProtocol``.
@ModelActor
public actor SwiftDataProjectsRepository: ProjectsRepositoryProtocol {
    public func all() async throws -> [Project] {
        let descriptor = FetchDescriptor<ProjectModel>(
            sortBy: [SortDescriptor(\.name, order: .forward)]
        )
        return try modelContext.fetch(descriptor).map { $0.toDomain() }
    }

    public func fetch(id: Project.ID) async throws -> Project? {
        try model(withID: id.rawValue)?.toDomain()
    }

    public func save(_ project: Project) async throws {
        if let existing = try model(withID: project.id.rawValue) {
            existing.update(from: project)
        } else {
            modelContext.insert(ProjectModel(project))
        }
        try persist()
    }

    public func delete(id: Project.ID) async throws {
        let rawID = id.rawValue
        try modelContext.delete(
            model: ProjectModel.self,
            where: #Predicate { $0.id == rawID }
        )
        try persist()
    }

    private func model(withID rawID: String) throws -> ProjectModel? {
        var descriptor = FetchDescriptor<ProjectModel>(
            predicate: #Predicate { $0.id == rawID }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    private func persist() throws {
        do {
            try modelContext.save()
        } catch {
            throw ProjectsPersistenceFailure.saveFailed(String(describing: error))
        }
    }
}

private enum ProjectsPersistenceFailure: DevKitError {
    case saveFailed(String)

    var code: String { "projects.persistence.saveFailed" }
    var message: String { "The project could not be saved." }
    var underlyingDescription: String? {
        switch self { case let .saveFailed(reason): reason }
    }
}
