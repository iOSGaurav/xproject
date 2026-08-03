import SwiftUI

/// The Projects dashboard: favorite and recent projects as cards, shown when no
/// single project is selected.
public struct ProjectDashboardView: View {
    private let store: ProjectsStore

    private let columns = [GridItem(.adaptive(minimum: 260, maximum: 360), spacing: Spacing.large)]

    public init(store: ProjectsStore) {
        self.store = store
    }

    public var body: some View {
        LoadableView(store.projects, retry: { Task { await store.load() } }) { projects in
            if projects.isEmpty {
                EmptyStateView(
                    title: "No Projects",
                    systemImage: "square.grid.2x2",
                    message: "Add a project to track its health, notes, and quick launch."
                )
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.xLarge) {
                        section(title: "Favorites", systemImage: "star", projects: store.favoriteProjects)
                        section(title: "Recent", systemImage: "clock", projects: store.recentProjects)
                        section(title: "All Projects", systemImage: "square.grid.2x2", projects: projects)
                    }
                    .padding(Spacing.xLarge)
                }
            }
        }
        .navigationTitle("Dashboard")
    }

    @ViewBuilder
    private func section(title: String, systemImage: String, projects: [Project]) -> some View {
        if !projects.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                SectionHeader(title, systemImage: systemImage)
                LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.large) {
                    ForEach(projects) { project in
                        ProjectCard(project: project) {
                            store.selectedProjectID = project.id
                        }
                    }
                }
            }
        }
    }
}
