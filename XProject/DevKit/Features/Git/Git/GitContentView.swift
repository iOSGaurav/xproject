import SwiftUI

/// The content column for the Git feature: a pane selector plus the active pane
/// (changes, history, branches, stashes, tags) for the selected repository.
public struct GitContentView: View {
    @Bindable private var store: GitStore

    public init(store: GitStore) {
        self.store = store
    }

    public var body: some View {
        Group {
            if store.selectedRepository == nil {
                EmptyStateView(
                    title: "No Repository Selected",
                    systemImage: "arrow.triangle.branch",
                    message: "Select a repository from the sidebar."
                )
            } else {
                VStack(spacing: 0) {
                    Picker("Pane", selection: $store.selectedPane) {
                        ForEach(GitPane.allCases) { pane in
                            Label(pane.title, systemImage: pane.systemImage).tag(pane)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .padding(Spacing.small)

                    Divider()
                    pane
                }
            }
        }
        .navigationTitle(store.selectedRepository?.name ?? "Git")
    }

    @ViewBuilder
    private var pane: some View {
        switch store.selectedPane {
        case .changes: GitChangesView(store: store)
        case .history: GitHistoryView(store: store)
        case .branches: GitBranchesView(store: store)
        case .stashes: GitStashesView(store: store)
        case .tags: GitTagsView(store: store)
        }
    }
}
