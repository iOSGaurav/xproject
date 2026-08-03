import SwiftUI

/// The "History" pane: the commit list on the left and the selected commit's
/// diff on the right.
public struct GitHistoryView: View {
    @Bindable private var store: GitStore

    public init(store: GitStore) {
        self.store = store
    }

    public var body: some View {
        LoadableView(store.commits, retry: { Task { await store.refresh() } }) { commits in
            if commits.isEmpty {
                EmptyStateView(title: "No Commits", systemImage: "clock", message: "This repository has no history yet.")
            } else {
                HSplitView {
                    List(selection: $store.selectedCommitSHA) {
                        ForEach(commits) { commit in
                            row(for: commit).tag(commit.sha)
                        }
                    }
                    .frame(minWidth: 320, idealWidth: 380)

                    diffPane.frame(minWidth: 360)
                }
                .onChange(of: store.selectedCommitSHA) { _, newValue in
                    guard let newValue else { return }
                    Task { await store.selectCommit(newValue) }
                }
            }
        }
    }

    private func row(for commit: GitCommit) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: Spacing.small) {
                if commit.isMerge {
                    Image(systemName: "arrow.triangle.merge")
                        .foregroundStyle(Palette.info)
                        .help("Merge commit")
                }
                Text(commit.summary).lineLimit(1)
            }
            HStack(spacing: Spacing.small) {
                Text(commit.shortSHA)
                    .font(Typography.codeSmall)
                    .foregroundStyle(Palette.accent)
                Text(commit.authorName)
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(commit.date, format: .relative(presentation: .named))
                    .font(Typography.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .contextMenu {
            Button("Cherry-Pick") { runCherryPick(commit) }
            Button("Revert", role: .destructive) { runRevert(commit) }
        }
    }

    private var diffPane: some View {
        Group {
            if store.selectedCommitSHA == nil {
                EmptyStateView(title: "Select a Commit", systemImage: "sidebar.left",
                               message: "Choose a commit to view its changes.")
            } else {
                LoadableView(store.commitDiff) { DiffView(diff: $0) }
            }
        }
    }

    private func runCherryPick(_ commit: GitCommit) {
        Task { await store.cherryPick(sha: commit.sha) }
    }

    private func runRevert(_ commit: GitCommit) {
        Task { await store.revert(sha: commit.sha) }
    }
}
