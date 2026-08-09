import SwiftData
import SwiftUI

/// The global Search feature: a scope sidebar beside grouped, actionable results.
///
/// Builds its providers from the shared container and plugin registry. Selecting
/// a result either switches sections (via the injected navigation closure) or
/// reveals a file in Finder.
public struct SearchScene: View {
    @State private var store: SearchStore

    public init(
        container: ModelContainer,
        pluginRegistry: PluginRegistry,
        onNavigate: @escaping @MainActor (AppSection) -> Void
    ) {
        let projectsRepository = SwiftDataProjectsRepository(modelContainer: container)
        let workspaceRepository = SwiftDataWorkspaceRepository(modelContainer: container)
        let providers: [any SearchProvider] = [
            ProjectsSearchProvider(repository: projectsRepository),
            WorkspacesSearchProvider(repository: workspaceRepository),
            PluginsSearchProvider(registry: pluginRegistry),
            FilesSearchProvider(repository: projectsRepository),
        ]
        _store = State(initialValue: SearchStore(providers: providers, onNavigate: onNavigate))
    }

    public var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 280)
        } detail: {
            detail
        }
    }

    private var sidebar: some View {
        List {
            Section("Scopes") {
                ForEach(SearchCategory.allCases) { category in
                    Toggle(isOn: scopeBinding(category)) {
                        Label(category.title, systemImage: category.systemImage)
                    }
                }
            }

            if !store.recentQueries.isEmpty {
                Section("Recent") {
                    ForEach(store.recentQueries, id: \.self) { recent in
                        Button {
                            store.applyRecent(recent)
                        } label: {
                            Label(recent, systemImage: "clock.arrow.circlepath")
                                .lineLimit(1)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .navigationTitle("Search")
    }

    @ViewBuilder
    private var detail: some View {
        Group {
            if !store.hasQuery {
                EmptyStateView(
                    title: "Search Everything",
                    systemImage: "magnifyingglass",
                    message: "Find projects, workspaces, plugins, and files across DevKit."
                )
            } else if store.results.isEmpty {
                if store.isSearching {
                    ProgressView("Searching…")
                } else {
                    EmptyStateView(
                        title: "No Results",
                        systemImage: "magnifyingglass",
                        message: "Nothing matches “\(store.query)”. Try a different term or widen the scopes."
                    )
                }
            } else {
                resultsList
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .searchable(text: $store.query, placement: .toolbar, prompt: "Search projects, workspaces, files…")
        .onChange(of: store.query) { _, _ in store.scheduleSearch() }
    }

    private var resultsList: some View {
        List {
            ForEach(store.results) { group in
                Section {
                    ForEach(group.results) { result in
                        SearchResultRow(result: result) { store.execute(result) }
                    }
                } header: {
                    HStack {
                        Label(group.category.title, systemImage: group.category.systemImage)
                        Spacer()
                        Text("\(group.results.count)")
                            .foregroundStyle(Palette.tertiaryText)
                    }
                }
            }
        }
    }

    private func scopeBinding(_ category: SearchCategory) -> Binding<Bool> {
        Binding(
            get: { store.isScopeActive(category) },
            set: { _ in store.toggleScope(category) }
        )
    }
}

/// A single search result row; the trailing glyph hints at what selecting it does.
private struct SearchResultRow: View {
    let result: SearchResult
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.medium) {
                Image(systemName: result.systemImage)
                    .frame(width: 22)
                    .foregroundStyle(Palette.accent)
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    Text(result.title)
                        .foregroundStyle(Palette.primaryText)
                    if let subtitle = result.subtitle {
                        Text(subtitle)
                            .font(Typography.footnote)
                            .foregroundStyle(Palette.secondaryText)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
                Spacer()
                Image(systemName: trailingGlyph)
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.tertiaryText)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, Spacing.xxSmall)
    }

    private var trailingGlyph: String {
        switch result.action {
        case .navigate: "chevron.right"
        case .revealInFinder: "arrow.up.forward.app"
        case .openURL: "arrow.up.right.square"
        }
    }
}

#Preview {
    let container = try! ModelContainer(
        for: ProjectModel.self, WorkspaceModel.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    SearchScene(
        container: container,
        pluginRegistry: PluginRegistry(hostVersion: AppModel.hostVersion),
        onNavigate: { _ in }
    )
    .frame(width: 1000, height: 680)
}
