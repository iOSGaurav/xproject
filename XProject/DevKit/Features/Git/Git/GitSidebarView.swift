import SwiftUI
import AppKit

/// The sidebar column for the Git feature: the list of added repositories with
/// add (folder picker) and remove.
public struct GitSidebarView: View {
    @Bindable private var store: GitStore

    public init(store: GitStore) {
        self.store = store
    }

    public var body: some View {
        LoadableView(store.repositories, retry: { Task { await store.loadRepositories() } }) { repositories in
            if repositories.isEmpty {
                EmptyStateView(
                    title: "No Repositories",
                    systemImage: "arrow.triangle.branch",
                    message: "Add a local git repository to get started.",
                    actionTitle: "Add Repository",
                    action: chooseRepository
                )
            } else {
                List(selection: $store.selectedRepositoryID) {
                    ForEach(repositories) { repository in
                        row(for: repository).tag(repository.id)
                    }
                }
                .onChange(of: store.selectedRepositoryID) { _, newValue in
                    guard let newValue else { return }
                    Task { await store.select(id: newValue) }
                }
            }
        }
        .navigationTitle("Git")
        .toolbar {
            ToolbarItem {
                Button(action: chooseRepository) {
                    Label("Add Repository", systemImage: "plus")
                }
                .help("Add a local git repository")
            }
        }
    }

    private func row(for repository: GitRepositoryRef) -> some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: "folder.badge.gearshape").foregroundStyle(Palette.accent)
            VStack(alignment: .leading, spacing: 1) {
                Text(repository.name).lineLimit(1)
                Text(repository.path)
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.head)
            }
        }
        .contextMenu {
            Button("Remove", role: .destructive) {
                Task { await store.removeRepository(id: repository.id) }
            }
        }
        .help(repository.path)
    }

    private func chooseRepository() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Add"
        panel.message = "Choose a git repository folder"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        Task { await store.addRepository(path: url.path) }
    }
}
