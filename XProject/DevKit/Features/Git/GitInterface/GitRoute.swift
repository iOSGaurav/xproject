import Foundation

/// The primary panes of the Git feature's content column.
public enum GitPane: String, Sendable, CaseIterable, Identifiable {
    case changes
    case history
    case branches
    case stashes
    case tags

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .changes: "Changes"
        case .history: "History"
        case .branches: "Branches"
        case .stashes: "Stashes"
        case .tags: "Tags"
        }
    }

    public var systemImage: String {
        switch self {
        case .changes: "pencil.and.list.clipboard"
        case .history: "clock.arrow.circlepath"
        case .branches: "arrow.triangle.branch"
        case .stashes: "tray.full"
        case .tags: "tag"
        }
    }
}

/// Destinations within the Git feature.
public enum GitRoute: NavigationDestination {
    case repository(GitRepositoryRef.ID)
    case commit(sha: String)
}

public extension GitRoute {
    static var sidebarSection: SidebarSection {
        SidebarSection(id: "git", title: "Git", systemImage: "arrow.triangle.branch", rank: 2)
    }
}
