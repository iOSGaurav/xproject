import Foundation

/// A developer project tracked on the dashboard.
///
/// A pure value type; the implementation persists it via SwiftData and maps to
/// and from these structs.
public struct Project: Identifiable, Sendable, Hashable, Codable {
    public let id: Identifier<Project>
    public var name: String
    public var summary: String
    /// Filesystem path to the project's root directory.
    public var path: String
    public var kind: ProjectKind
    public var health: HealthStatus
    public var isFavorite: Bool
    public var tags: [Tag]
    /// Free-form markdown notes.
    public var notes: String
    /// A command to run to launch/open the project, if configured.
    public var quickLaunchCommand: String?
    public var repositoryURL: String?
    public var metadata: [ProjectMetadataEntry]
    public var createdAt: Date
    public var lastOpenedAt: Date?

    public init(
        id: Identifier<Project> = .generate(),
        name: String,
        summary: String = "",
        path: String = "",
        kind: ProjectKind = .app,
        health: HealthStatus = .unknown,
        isFavorite: Bool = false,
        tags: [Tag] = [],
        notes: String = "",
        quickLaunchCommand: String? = nil,
        repositoryURL: String? = nil,
        metadata: [ProjectMetadataEntry] = [],
        createdAt: Date = Date(),
        lastOpenedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.summary = summary
        self.path = path
        self.kind = kind
        self.health = health
        self.isFavorite = isFavorite
        self.tags = tags
        self.notes = notes
        self.quickLaunchCommand = quickLaunchCommand
        self.repositoryURL = repositoryURL
        self.metadata = metadata
        self.createdAt = createdAt
        self.lastOpenedAt = lastOpenedAt
    }
}

/// The category of a project, driving iconography and default behaviors.
public enum ProjectKind: String, Sendable, Codable, CaseIterable, Identifiable, Symbolic {
    case app
    case package
    case framework
    case script
    case website
    case other

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .app: "Application"
        case .package: "Swift Package"
        case .framework: "Framework"
        case .script: "Script"
        case .website: "Website"
        case .other: "Other"
        }
    }

    public var systemImage: String {
        switch self {
        case .app: "app.badge"
        case .package: "shippingbox"
        case .framework: "square.stack.3d.up"
        case .script: "terminal"
        case .website: "globe"
        case .other: "folder"
        }
    }
}

/// A single key/value metadata entry attached to a project.
public struct ProjectMetadataEntry: Identifiable, Sendable, Hashable, Codable {
    public let id: Identifier<ProjectMetadataEntry>
    public var key: String
    public var value: String

    public init(
        id: Identifier<ProjectMetadataEntry> = .generate(),
        key: String,
        value: String
    ) {
        self.id = id
        self.key = key
        self.value = value
    }
}
