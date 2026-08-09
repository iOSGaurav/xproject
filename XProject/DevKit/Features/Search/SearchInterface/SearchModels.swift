import Foundation

/// The kind of thing a search result represents, used to scope queries and group
/// results. `allCases` order is the display order of result sections.
public enum SearchCategory: String, Sendable, CaseIterable, Identifiable, Hashable {
    case projects
    case workspaces
    case plugins
    case files

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .projects: "Projects"
        case .workspaces: "Workspaces"
        case .plugins: "Plugins"
        case .files: "Files"
        }
    }

    public var systemImage: String {
        switch self {
        case .projects: "square.grid.2x2"
        case .workspaces: "square.stack.3d.up"
        case .plugins: "puzzlepiece.extension"
        case .files: "doc.text.magnifyingglass"
        }
    }
}

/// What happens when a search result is chosen.
///
/// Modeled as data rather than a closure so results stay `Sendable` and the
/// scene owns the actual side effects (navigation, revealing files).
public enum SearchAction: Sendable, Hashable {
    /// Switch to a top-level section.
    case navigate(AppSection)
    /// Reveal a file or folder in Finder.
    case revealInFinder(path: String)
    /// Open a URL in the default handler.
    case openURL(URL)
}

/// A single ranked search hit.
public struct SearchResult: Identifiable, Sendable, Hashable {
    public let id: String
    public let title: String
    public let subtitle: String?
    public let systemImage: String
    public let category: SearchCategory
    public let score: Int
    public let action: SearchAction

    public init(
        id: String,
        title: String,
        subtitle: String? = nil,
        systemImage: String,
        category: SearchCategory,
        score: Int,
        action: SearchAction
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.category = category
        self.score = score
        self.action = action
    }
}

/// A group of ranked results sharing a ``SearchCategory``.
public struct SearchResultGroup: Identifiable, Sendable, Hashable {
    public let category: SearchCategory
    public let results: [SearchResult]

    public var id: String { category.id }

    public init(category: SearchCategory, results: [SearchResult]) {
        self.category = category
        self.results = results
    }
}

/// A source of search results for one category.
///
/// Providers are assembled by the search scene from repositories and the plugin
/// registry, and polled for each query. Implementations must be cancellation-
/// aware for expensive work (see the file provider).
@MainActor
public protocol SearchProvider {
    var category: SearchCategory { get }
    func results(for query: String) async -> [SearchResult]
}
