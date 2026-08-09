import Foundation

/// Searches file names under the roots of tracked projects, revealing matches in
/// Finder when chosen.
///
/// The enumeration is bounded (visit and match caps) and prunes well-known heavy
/// directories, then runs on a detached task so a large tree never blocks the
/// main actor. Requires a query of at least two characters to avoid scanning on
/// a single keystroke. If the app lacks filesystem access to a root, that root
/// simply yields nothing.
@MainActor
public struct FilesSearchProvider: SearchProvider {
    public let category = SearchCategory.files
    private let repository: any ProjectsRepositoryProtocol

    /// Upper bound on filesystem entries visited per search, across all roots.
    private nonisolated static let visitLimit = 20000
    /// Upper bound on matches returned.
    private nonisolated static let matchLimit = 60

    public init(repository: any ProjectsRepositoryProtocol) {
        self.repository = repository
    }

    public func results(for query: String) async -> [SearchResult] {
        guard query.count >= 2 else { return [] }
        let projects = await (try? repository.all()) ?? []
        let roots = projects
            .filter { !$0.path.isEmpty }
            .map { URL(fileURLWithPath: $0.path, isDirectory: true) }
        guard !roots.isEmpty else { return [] }

        return await Task.detached(priority: .userInitiated) {
            Self.search(query: query, roots: roots)
        }.value
    }

    /// Directory names never descended into during a file search.
    private nonisolated static let prunedDirectories: Set<String> = [
        ".git", "node_modules", ".build", "build", "dist", "DerivedData",
        "Pods", ".swiftpm", ".next", "vendor", "target", ".venv",
    ]

    private nonisolated static func search(query: String, roots: [URL]) -> [SearchResult] {
        let fileManager = FileManager.default
        let keys: [URLResourceKey] = [.isDirectoryKey, .nameKey]
        var scored: [SearchResult] = []
        var visited = 0

        for root in roots {
            guard visited < visitLimit else { break }
            guard let enumerator = fileManager.enumerator(
                at: root,
                includingPropertiesForKeys: keys,
                options: [.skipsHiddenFiles, .skipsPackageDescendants]
            ) else { continue }

            for case let url as URL in enumerator {
                guard visited < visitLimit else { break }
                visited += 1

                let values = try? url.resourceValues(forKeys: Set(keys))
                let name = values?.name ?? url.lastPathComponent

                if values?.isDirectory == true {
                    if prunedDirectories.contains(name) { enumerator.skipDescendants() }
                    continue
                }

                guard let score = FuzzyMatcher.score(query: query, candidate: name) else { continue }
                scored.append(SearchResult(
                    id: "file.\(url.path)",
                    title: name,
                    subtitle: url.deletingLastPathComponent().path,
                    systemImage: icon(forExtension: url.pathExtension),
                    category: .files,
                    score: score,
                    action: .revealInFinder(path: url.path)
                ))
            }
        }

        return Array(scored.sorted { $0.score > $1.score }.prefix(matchLimit))
    }

    private nonisolated static func icon(forExtension pathExtension: String) -> String {
        switch pathExtension.lowercased() {
        case "swift": "swift"
        case "json": "curlybraces"
        case "md", "markdown": "doc.richtext"
        case "png", "jpg", "jpeg", "gif", "heic", "svg", "pdf": "photo"
        case "yml", "yaml", "toml", "plist", "xml": "list.bullet.rectangle"
        case "sh", "bash", "zsh", "rb", "py", "js", "ts": "terminal"
        default: "doc"
        }
    }
}
