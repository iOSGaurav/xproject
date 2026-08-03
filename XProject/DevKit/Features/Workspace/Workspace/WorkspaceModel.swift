import Foundation
import SwiftData

/// The SwiftData persistence model for a workspace.
///
/// The nested collections are stored as their `Codable` value types directly;
/// SwiftData persists them as composite attributes. Mapping to and from the
/// ``Workspace`` domain value keeps SwiftData confined to this module.
@Model
final class WorkspaceModel {
    @Attribute(.unique) var id: String
    var name: String
    var summary: String
    var colorHex: String?
    var createdAt: Date
    var updatedAt: Date

    var repositories: [RepositoryReference]
    var notes: [WorkspaceNote]
    var tasks: [WorkspaceTask]
    var environmentVariables: [EnvironmentVariable]
    var scripts: [WorkspaceScript]
    var bookmarks: [Bookmark]
    var tags: [Tag]

    init(_ workspace: Workspace) {
        self.id = workspace.id.rawValue
        self.name = workspace.name
        self.summary = workspace.summary
        self.colorHex = workspace.colorHex
        self.createdAt = workspace.createdAt
        self.updatedAt = workspace.updatedAt
        self.repositories = workspace.repositories
        self.notes = workspace.notes
        self.tasks = workspace.tasks
        self.environmentVariables = workspace.environmentVariables
        self.scripts = workspace.scripts
        self.bookmarks = workspace.bookmarks
        self.tags = workspace.tags
    }

    /// Applies the fields of a domain value onto this persisted record.
    func update(from workspace: Workspace) {
        name = workspace.name
        summary = workspace.summary
        colorHex = workspace.colorHex
        createdAt = workspace.createdAt
        updatedAt = workspace.updatedAt
        repositories = workspace.repositories
        notes = workspace.notes
        tasks = workspace.tasks
        environmentVariables = workspace.environmentVariables
        scripts = workspace.scripts
        bookmarks = workspace.bookmarks
        tags = workspace.tags
    }

    /// Projects this record back into its domain value.
    func toDomain() -> Workspace {
        Workspace(
            id: Identifier<Workspace>(id),
            name: name,
            summary: summary,
            colorHex: colorHex,
            createdAt: createdAt,
            updatedAt: updatedAt,
            repositories: repositories,
            notes: notes,
            tasks: tasks,
            environmentVariables: environmentVariables,
            scripts: scripts,
            bookmarks: bookmarks,
            tags: tags
        )
    }
}

/// The persistence models this feature contributes to the app-wide schema.
public enum WorkspacePersistence {
    public static let models: [any PersistentModel.Type] = [WorkspaceModel.self]
}
