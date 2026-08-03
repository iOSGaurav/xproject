import Foundation

/// Destinations within the Workspace feature, pushed onto the content stack.
public enum WorkspaceRoute: NavigationDestination {
    /// The detail view for a specific workspace.
    case detail(Workspace.ID)
    /// A focused editor for a single note.
    case note(workspace: Workspace.ID, note: WorkspaceNote.ID)
}

public extension WorkspaceRoute {
    /// The stable sidebar section this feature contributes.
    static var sidebarSection: SidebarSection {
        SidebarSection(
            id: "workspace",
            title: "Workspaces",
            systemImage: "square.stack.3d.up",
            rank: 0
        )
    }
}
