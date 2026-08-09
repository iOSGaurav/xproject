import Foundation

/// Destinations within the Settings feature.
///
/// Settings navigates by top-level pane rather than a deep stack, so the single
/// route case identifies the selected pane; the scene binds it to the sidebar
/// selection.
public enum SettingsRoute: NavigationDestination {
    case pane(String)
}

public extension SettingsRoute {
    /// The stable sidebar section this feature contributes. Ranked last so it
    /// settles at the bottom of the feature rail, matching platform convention.
    static var sidebarSection: SidebarSection {
        SidebarSection(
            id: "settings",
            title: "Settings",
            systemImage: "gearshape",
            rank: 900
        )
    }
}
