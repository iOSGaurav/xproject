import Foundation

/// Searches tracked projects by name, summary, path, and tags.
@MainActor
public struct ProjectsSearchProvider: SearchProvider {
    public let category = SearchCategory.projects
    private let repository: any ProjectsRepositoryProtocol

    public init(repository: any ProjectsRepositoryProtocol) {
        self.repository = repository
    }

    public func results(for query: String) async -> [SearchResult] {
        let projects = await (try? repository.all()) ?? []
        return projects.compactMap { project in
            let candidates = [project.name, project.summary, project.path] + project.tags.map(\.name)
            guard let score = FuzzyMatcher.bestScore(query: query, candidates: candidates) else { return nil }
            return SearchResult(
                id: "project.\(project.id.rawValue)",
                title: project.name,
                subtitle: project.path.isEmpty ? project.summary : project.path,
                systemImage: project.kind.systemImage,
                category: .projects,
                score: score,
                action: .navigate(.projects)
            )
        }
    }
}
