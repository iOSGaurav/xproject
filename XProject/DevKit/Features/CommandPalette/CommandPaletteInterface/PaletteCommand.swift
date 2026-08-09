import Foundation

/// The category a palette command belongs to, used to group results.
///
/// `allCases` order is the display order of result sections in the palette.
public enum PaletteGroup: String, Sendable, CaseIterable, Identifiable {
    case navigation
    case projects
    case git
    case plugins
    case actions

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .navigation: "Navigation"
        case .projects: "Projects"
        case .git: "Git"
        case .plugins: "Plugins"
        case .actions: "Actions"
        }
    }

    public var systemImage: String {
        switch self {
        case .navigation: "arrow.right.circle"
        case .projects: "square.grid.2x2"
        case .git: "arrow.triangle.branch"
        case .plugins: "puzzlepiece.extension"
        case .actions: "bolt"
        }
    }
}

/// A single actionable entry in the command palette.
///
/// Its ``handler`` runs on the main actor when the user invokes the command. The
/// type is intentionally not `Sendable`: it is a UI-layer value assembled and
/// consumed on the main actor, and its handler mutates main-actor state
/// (navigation, presentation) or dispatches into actors via `await`.
@MainActor
public struct PaletteCommand: Identifiable {
    public let id: String
    public let title: String
    public let subtitle: String?
    public let systemImage: String
    public let group: PaletteGroup
    /// Extra terms that match this command beyond its title.
    public let keywords: [String]
    public let handler: @MainActor () async -> Void

    public init(
        id: String,
        title: String,
        subtitle: String? = nil,
        systemImage: String = "command",
        group: PaletteGroup,
        keywords: [String] = [],
        handler: @escaping @MainActor () async -> Void
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.group = group
        self.keywords = keywords
        self.handler = handler
    }

    /// The best fuzzy score of `query` against this command's searchable text,
    /// or `nil` when it does not match.
    public func score(for query: String) -> Int? {
        var candidates = [title]
        if let subtitle { candidates.append(subtitle) }
        candidates.append(contentsOf: keywords)
        return FuzzyMatcher.bestScore(query: query, candidates: candidates)
    }
}

/// A source of palette commands.
///
/// Providers are assembled at the composition root, where dependencies
/// (navigation, repositories, the plugin registry) are available. Each is polled
/// when the palette opens, so dynamic sources (plugins, projects) always reflect
/// current state.
@MainActor
public protocol PaletteCommandProvider {
    func commands() async -> [PaletteCommand]
}

/// A group of ranked commands sharing a ``PaletteGroup``, ready for display.
@MainActor
public struct PaletteResultGroup: Identifiable {
    public let group: PaletteGroup
    public let commands: [PaletteCommand]

    public var id: String { group.id }

    public init(group: PaletteGroup, commands: [PaletteCommand]) {
        self.group = group
        self.commands = commands
    }
}
