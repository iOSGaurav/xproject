import Foundation
import SwiftData

/// The SwiftData persistence model for a project.
@Model
final class ProjectModel {
    @Attribute(.unique) var id: String
    var name: String
    var summary: String
    var path: String
    var kind: ProjectKind
    var health: HealthStatus
    var isFavorite: Bool
    var tags: [Tag]
    var notes: String
    var quickLaunchCommand: String?
    var repositoryURL: String?
    var metadata: [ProjectMetadataEntry]
    var createdAt: Date
    var lastOpenedAt: Date?

    init(_ project: Project) {
        self.id = project.id.rawValue
        self.name = project.name
        self.summary = project.summary
        self.path = project.path
        self.kind = project.kind
        self.health = project.health
        self.isFavorite = project.isFavorite
        self.tags = project.tags
        self.notes = project.notes
        self.quickLaunchCommand = project.quickLaunchCommand
        self.repositoryURL = project.repositoryURL
        self.metadata = project.metadata
        self.createdAt = project.createdAt
        self.lastOpenedAt = project.lastOpenedAt
    }

    func update(from project: Project) {
        name = project.name
        summary = project.summary
        path = project.path
        kind = project.kind
        health = project.health
        isFavorite = project.isFavorite
        tags = project.tags
        notes = project.notes
        quickLaunchCommand = project.quickLaunchCommand
        repositoryURL = project.repositoryURL
        metadata = project.metadata
        createdAt = project.createdAt
        lastOpenedAt = project.lastOpenedAt
    }

    func toDomain() -> Project {
        Project(
            id: Identifier<Project>(id),
            name: name,
            summary: summary,
            path: path,
            kind: kind,
            health: health,
            isFavorite: isFavorite,
            tags: tags,
            notes: notes,
            quickLaunchCommand: quickLaunchCommand,
            repositoryURL: repositoryURL,
            metadata: metadata,
            createdAt: createdAt,
            lastOpenedAt: lastOpenedAt
        )
    }
}

/// The persistence models this feature contributes to the app-wide schema.
public enum ProjectsPersistence {
    public static let models: [any PersistentModel.Type] = [ProjectModel.self]
}
