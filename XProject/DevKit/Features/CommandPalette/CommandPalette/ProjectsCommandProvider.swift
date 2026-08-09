import Foundation

/// Contributes a palette command for each tracked project, jumping to the
/// Projects section when selected.
@MainActor
public struct ProjectsCommandProvider: PaletteCommandProvider {
    private let repository: any ProjectsRepositoryProtocol
    private let onOpen: @MainActor (Project) -> Void

    public init(
        repository: any ProjectsRepositoryProtocol,
        onOpen: @escaping @MainActor (Project) -> Void
    ) {
        self.repository = repository
        self.onOpen = onOpen
    }

    public func commands() async -> [PaletteCommand] {
        let projects = await (try? repository.all()) ?? []
        return projects.map { project in
            PaletteCommand(
                id: "project.\(project.id.rawValue)",
                title: project.name,
                subtitle: project.path.isEmpty ? "Open in Projects" : project.path,
                systemImage: project.kind.systemImage,
                group: .projects,
                keywords: ["project", project.kind.displayName]
            ) {
                onOpen(project)
            }
        }
    }
}
