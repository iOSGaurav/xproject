import SwiftUI

/// The "Changes" pane: staged/unstaged file list with staging controls and the
/// commit composer on the left, and the selected file's diff on the right.
public struct GitChangesView: View {
    @Bindable private var store: GitStore

    public init(store: GitStore) {
        self.store = store
    }

    public var body: some View {
        LoadableView(store.status, retry: { Task { await store.refresh() } }) { status in
            if status.isClean {
                EmptyStateView(
                    title: "Working Tree Clean",
                    systemImage: "checkmark.seal",
                    message: "There are no changes to commit."
                )
            } else {
                HSplitView {
                    left(status: status)
                        .frame(minWidth: 280, idealWidth: 340)
                    diffPane
                        .frame(minWidth: 360)
                }
            }
        }
    }

    private func left(status: GitStatus) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text("\(status.changes.count) changed")
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Stage All") { Task { await store.stageAll() } }
                    .controlSize(.small)
            }
            .padding(Spacing.small)

            List(selection: $store.selectedFilePath) {
                ForEach(status.changes) { change in
                    row(for: change).tag(change.path)
                }
            }

            Divider()
            CommitComposerView(store: store)
        }
        .onChange(of: store.selectedFilePath) { _, newValue in
            guard let newValue,
                  let change = store.status.value?.changes.first(where: { $0.path == newValue })
            else { return }
            Task { await store.selectFile(change) }
        }
    }

    private func row(for change: GitFileChange) -> some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: (change.unstagedKind ?? change.stagedKind)?.systemImage ?? "doc")
                .foregroundStyle(color(for: change))
                .frame(width: 16)
            Text(URL(fileURLWithPath: change.path).lastPathComponent)
                .lineLimit(1)
            Spacer()
            if change.stagedKind != nil {
                Button("Unstage") { Task { await store.unstage(change) } }
                    .controlSize(.small)
                    .buttonStyle(.borderless)
            }
            if change.unstagedKind != nil {
                Button("Stage") { Task { await store.stage(change) } }
                    .controlSize(.small)
                    .buttonStyle(.borderless)
            }
        }
        .contextMenu {
            if change.unstagedKind != nil {
                Button("Discard Changes", role: .destructive) {
                    Task { await store.discard(change) }
                }
            }
        }
        .help(change.path)
    }

    private var diffPane: some View {
        Group {
            if store.selectedFilePath == nil {
                EmptyStateView(
                    title: "Select a File",
                    systemImage: "sidebar.left",
                    message: "Choose a changed file to view its diff."
                )
            } else {
                LoadableView(store.fileDiff) { DiffView(diff: $0) }
            }
        }
    }

    private func color(for change: GitFileChange) -> Color {
        if change.isConflicted { return Palette.danger }
        switch change.unstagedKind ?? change.stagedKind {
        case .added, .untracked: return Palette.success
        case .deleted: return Palette.danger
        default: return Palette.info
        }
    }
}
