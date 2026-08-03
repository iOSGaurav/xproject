import Foundation

/// A workspace: the developer's top-level organizational container.
///
/// A pure value type shared across module boundaries. The implementation module
/// persists it via SwiftData and maps to/from these structs, so no consumer is
/// ever coupled to the storage engine.
public struct Workspace: Identifiable, Sendable, Hashable, Codable {
    public let id: Identifier<Workspace>
    public var name: String
    public var summary: String
    public var colorHex: String?
    public var createdAt: Date
    public var updatedAt: Date

    public var repositories: [RepositoryReference]
    public var notes: [WorkspaceNote]
    public var tasks: [WorkspaceTask]
    public var environmentVariables: [EnvironmentVariable]
    public var scripts: [WorkspaceScript]
    public var bookmarks: [Bookmark]
    public var tags: [Tag]

    public init(
        id: Identifier<Workspace> = .generate(),
        name: String,
        summary: String = "",
        colorHex: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        repositories: [RepositoryReference] = [],
        notes: [WorkspaceNote] = [],
        tasks: [WorkspaceTask] = [],
        environmentVariables: [EnvironmentVariable] = [],
        scripts: [WorkspaceScript] = [],
        bookmarks: [Bookmark] = [],
        tags: [Tag] = []
    ) {
        self.id = id
        self.name = name
        self.summary = summary
        self.colorHex = colorHex
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.repositories = repositories
        self.notes = notes
        self.tasks = tasks
        self.environmentVariables = environmentVariables
        self.scripts = scripts
        self.bookmarks = bookmarks
        self.tags = tags
    }

    /// Number of open (incomplete) tasks — surfaced as a sidebar badge.
    public var openTaskCount: Int {
        tasks.filter { !$0.isCompleted }.count
    }
}

/// A reference to a git repository belonging to a workspace.
public struct RepositoryReference: Identifiable, Sendable, Hashable, Codable {
    public let id: Identifier<RepositoryReference>
    public var name: String
    /// Filesystem path to the repository's working directory.
    public var path: String
    public var remoteURL: String?

    public init(
        id: Identifier<RepositoryReference> = .generate(),
        name: String,
        path: String,
        remoteURL: String? = nil
    ) {
        self.id = id
        self.name = name
        self.path = path
        self.remoteURL = remoteURL
    }
}

/// A markdown note attached to a workspace.
public struct WorkspaceNote: Identifiable, Sendable, Hashable, Codable {
    public let id: Identifier<WorkspaceNote>
    public var title: String
    public var body: String
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: Identifier<WorkspaceNote> = .generate(),
        title: String,
        body: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

/// A to-do item within a workspace.
public struct WorkspaceTask: Identifiable, Sendable, Hashable, Codable {
    public enum Priority: String, Sendable, Codable, CaseIterable, Comparable {
        case low, medium, high

        public static func < (lhs: Priority, rhs: Priority) -> Bool {
            lhs.order < rhs.order
        }
        private var order: Int {
            switch self { case .low: 0; case .medium: 1; case .high: 2 }
        }
    }

    public let id: Identifier<WorkspaceTask>
    public var title: String
    public var isCompleted: Bool
    public var priority: Priority
    public var dueDate: Date?

    public init(
        id: Identifier<WorkspaceTask> = .generate(),
        title: String,
        isCompleted: Bool = false,
        priority: Priority = .medium,
        dueDate: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.priority = priority
        self.dueDate = dueDate
    }
}

/// An environment variable scoped to a workspace.
public struct EnvironmentVariable: Identifiable, Sendable, Hashable, Codable {
    public let id: Identifier<EnvironmentVariable>
    public var key: String
    public var value: String
    /// Secret values are masked in the UI and excluded from exports.
    public var isSecret: Bool

    public init(
        id: Identifier<EnvironmentVariable> = .generate(),
        key: String,
        value: String,
        isSecret: Bool = false
    ) {
        self.id = id
        self.key = key
        self.value = value
        self.isSecret = isSecret
    }
}

/// A reusable shell script associated with a workspace.
public struct WorkspaceScript: Identifiable, Sendable, Hashable, Codable {
    public let id: Identifier<WorkspaceScript>
    public var name: String
    public var command: String
    public var details: String

    public init(
        id: Identifier<WorkspaceScript> = .generate(),
        name: String,
        command: String,
        details: String = ""
    ) {
        self.id = id
        self.name = name
        self.command = command
        self.details = details
    }
}

/// A saved URL bookmark within a workspace.
public struct Bookmark: Identifiable, Sendable, Hashable, Codable {
    public let id: Identifier<Bookmark>
    public var title: String
    public var url: String

    public init(
        id: Identifier<Bookmark> = .generate(),
        title: String,
        url: String
    ) {
        self.id = id
        self.title = title
        self.url = url
    }
}
