import Foundation

/// Destinations within the Projects feature.
public enum ProjectsRoute: NavigationDestination {
    case dashboard
    case detail(Project.ID)
}

/// How the project list is filtered in the sidebar.
public enum ProjectFilter: String, Sendable, CaseIterable, Identifiable {
    case all
    case favorites
    case recent

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .all: "All"
        case .favorites: "Favorites"
        case .recent: "Recent"
        }
    }

    public var systemImage: String {
        switch self {
        case .all: "square.grid.2x2"
        case .favorites: "star"
        case .recent: "clock"
        }
    }
}

public extension ProjectsRoute {
    static var sidebarSection: SidebarSection {
        SidebarSection(id: "projects", title: "Projects", systemImage: "square.grid.2x2", rank: 1)
    }
}
