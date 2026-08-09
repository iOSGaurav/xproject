import AppKit
import Foundation
import Observation

/// The observable state and behavior of the global Search section.
///
/// Aggregates results from category providers against a debounced query,
/// honoring the active scope filters, and dispatches the action of a chosen
/// result. Navigation is delegated to the app shell via ``onNavigate``; reveal
/// and open actions are handled directly through `NSWorkspace`.
@MainActor
@Observable
public final class SearchStore {
    public var query = ""
    public var activeScopes: Set<SearchCategory> = Set(SearchCategory.allCases)
    public private(set) var results: [SearchResultGroup] = []
    public private(set) var isSearching = false
    public private(set) var recentQueries: [String] = []

    private let providers: [any SearchProvider]
    private let onNavigate: @MainActor (AppSection) -> Void
    private let logger = DevKitLogger(category: .search)
    private var searchTask: Task<Void, Never>?

    /// Milliseconds to wait after the last keystroke before searching.
    private static let debounceMilliseconds: UInt64 = 200
    private static let maxRecents = 8

    public init(
        providers: [any SearchProvider],
        onNavigate: @escaping @MainActor (AppSection) -> Void
    ) {
        self.providers = providers
        self.onNavigate = onNavigate
    }

    /// The total number of results currently shown.
    public var totalResultCount: Int {
        results.reduce(0) { $0 + $1.results.count }
    }

    public var hasQuery: Bool {
        !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: Scopes

    public func isScopeActive(_ category: SearchCategory) -> Bool {
        activeScopes.contains(category)
    }

    public func toggleScope(_ category: SearchCategory) {
        if activeScopes.contains(category) {
            activeScopes.remove(category)
        } else {
            activeScopes.insert(category)
        }
        scheduleSearch()
    }

    // MARK: Searching

    /// Debounces and runs the search; safe to call on every keystroke.
    public func scheduleSearch() {
        searchTask?.cancel()
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            results = []
            isSearching = false
            return
        }
        searchTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: Self.debounceMilliseconds * 1_000_000)
            guard !Task.isCancelled else { return }
            await self?.run(query: trimmed)
        }
    }

    private func run(query trimmed: String) async {
        isSearching = true
        defer { isSearching = false }

        let scopedProviders = providers.filter { activeScopes.contains($0.category) }
        var groups: [SearchResultGroup] = []

        for provider in scopedProviders {
            if Task.isCancelled { return }
            let hits = await provider.results(for: trimmed)
            guard !hits.isEmpty else { continue }
            let ranked = hits.sorted { lhs, rhs in
                lhs.score != rhs.score
                    ? lhs.score > rhs.score
                    : lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
            }
            groups.append(SearchResultGroup(category: provider.category, results: ranked))
        }

        if Task.isCancelled { return }
        results = groups.sorted { lhs, rhs in
            categoryOrder(lhs.category) < categoryOrder(rhs.category)
        }
        recordRecent(trimmed)
        logger.info("Search '\(trimmed)' → \(totalResultCount) results.")
    }

    // MARK: Recents

    public func applyRecent(_ recent: String) {
        query = recent
        scheduleSearch()
    }

    private func recordRecent(_ term: String) {
        recentQueries.removeAll { $0.caseInsensitiveCompare(term) == .orderedSame }
        recentQueries.insert(term, at: 0)
        if recentQueries.count > Self.maxRecents {
            recentQueries.removeLast(recentQueries.count - Self.maxRecents)
        }
    }

    // MARK: Execution

    public func execute(_ result: SearchResult) {
        switch result.action {
        case let .navigate(section):
            onNavigate(section)
        case let .revealInFinder(path):
            NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
        case let .openURL(url):
            NSWorkspace.shared.open(url)
        }
    }

    private func categoryOrder(_ category: SearchCategory) -> Int {
        SearchCategory.allCases.firstIndex(of: category) ?? .max
    }
}
