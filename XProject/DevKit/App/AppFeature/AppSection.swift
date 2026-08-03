import Foundation

/// A top-level section of the application, selected from the feature rail.
///
/// Each case maps to a self-contained feature scene. New feature modules add a
/// case here and a branch in the root view — the only two edits needed to
/// surface a feature in the shell.
public enum AppSection: String, Sendable, CaseIterable, Identifiable {
    case workspaces
    case projects
    case git
    case json
    case utilities

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .workspaces: "Workspaces"
        case .projects: "Projects"
        case .git: "Git"
        case .json: "JSON"
        case .utilities: "Utilities"
        }
    }

    public var systemImage: String {
        switch self {
        case .workspaces: "square.stack.3d.up"
        case .projects: "square.grid.2x2"
        case .git: "arrow.triangle.branch"
        case .json: "curlybraces"
        case .utilities: "wrench.and.screwdriver"
        }
    }
}
