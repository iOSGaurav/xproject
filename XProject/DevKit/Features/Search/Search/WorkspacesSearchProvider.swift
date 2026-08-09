import Foundation

/// Searches workspaces, including their notes and tasks, so a query can find the
/// container by any of its contents.
@MainActor
public struct WorkspacesSearchProvider: SearchProvider {
    public let category = SearchCategory.workspaces
    private let repository: any WorkspaceRepositoryProtocol

    public init(repository: any WorkspaceRepositoryProtocol) {
        self.repository = repository
    }

    public func results(for query: String) async -> [SearchResult] {
        let workspaces = await (try? repository.all()) ?? []
        return workspaces.compactMap { workspace in
            var candidates = [workspace.name, workspace.summary]
            candidates.append(contentsOf: workspace.notes.map(\.title))
            candidates.append(contentsOf: workspace.tasks.map(\.title))
            candidates.append(contentsOf: workspace.tags.map(\.name))
            guard let score = FuzzyMatcher.bestScore(query: query, candidates: candidates) else { return nil }

            let taskCount = workspace.tasks.count
            let noteCount = workspace.notes.count
            return SearchResult(
                id: "workspace.\(workspace.id.rawValue)",
                title: workspace.name,
                subtitle: "\(noteCount) notes · \(taskCount) tasks",
                systemImage: "square.stack.3d.up",
                category: .workspaces,
                score: score,
                action: .navigate(.workspaces)
            )
        }
    }
}
