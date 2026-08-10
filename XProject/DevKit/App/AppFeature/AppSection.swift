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
    case api
    case mock
    case network
    case database
    case firebase
    case utilities
    case xcode
    case push
    case swiftui
    case assets
    case accessibility
    case search
    case reporting
    case analyzer
    case settings

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .workspaces: "Workspaces"
        case .projects: "Projects"
        case .git: "Git"
        case .json: "JSON"
        case .api: "API"
        case .mock: "Mock"
        case .network: "Network"
        case .database: "Database"
        case .firebase: "Firebase"
        case .utilities: "Utilities"
        case .xcode: "Xcode"
        case .push: "Push"
        case .swiftui: "SwiftUI"
        case .assets: "Assets"
        case .accessibility: "Access"
        case .search: "Search"
        case .reporting: "Reports"
        case .analyzer: "Analyzer"
        case .settings: "Settings"
        }
    }

    public var systemImage: String {
        switch self {
        case .workspaces: "square.stack.3d.up"
        case .projects: "square.grid.2x2"
        case .git: "arrow.triangle.branch"
        case .json: "curlybraces"
        case .api: "network"
        case .mock: "server.rack"
        case .network: "antenna.radiowaves.left.and.right"
        case .database: "cylinder.split.1x2"
        case .firebase: "flame"
        case .utilities: "wrench.and.screwdriver"
        case .xcode: "hammer"
        case .push: "bell.badge"
        case .swiftui: "swift"
        case .assets: "photo.stack"
        case .accessibility: "accessibility"
        case .search: "magnifyingglass"
        case .reporting: "doc.text"
        case .analyzer: "ladybug"
        case .settings: "gearshape"
        }
    }
}
