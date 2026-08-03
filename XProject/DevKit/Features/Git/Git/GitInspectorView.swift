import SwiftUI

/// The inspector column for the Git feature: repository status and sync actions.
public struct GitInspectorView: View {
    private let store: GitStore

    public init(store: GitStore) {
        self.store = store
    }

    public var body: some View {
        Group {
            if let repository = store.selectedRepository {
                inspector(for: repository)
            } else {
                ContentUnavailableView(
                    "No Selection",
                    systemImage: "sidebar.right",
                    description: Text("Select a repository to see its status.")
                )
            }
        }
    }

    private func inspector(for repository: GitRepositoryRef) -> some View {
        Form {
            Section("Repository") {
                LabeledContent("Name", value: repository.name)
                LabeledContent("Branch", value: store.status.value?.branch ?? "—")
                if let status = store.status.value {
                    if status.ahead > 0 { LabeledContent("Ahead", value: "\(status.ahead)") }
                    if status.behind > 0 { LabeledContent("Behind", value: "\(status.behind)") }
                    LabeledContent("Changes", value: "\(status.changes.count)")
                }
            }

            Section("Sync") {
                Button { Task { await store.fetch() } } label: {
                    Label("Fetch", systemImage: "arrow.down.circle")
                }
                Button { Task { await store.pull() } } label: {
                    Label("Pull", systemImage: "arrow.down.to.line")
                }
                Button { Task { await store.push() } } label: {
                    Label("Push", systemImage: "arrow.up.to.line")
                }
            }
            .disabled(store.isBusy)

            Section {
                if store.isBusy {
                    HStack(spacing: Spacing.small) {
                        ProgressView().controlSize(.small)
                        Text("Working…").foregroundStyle(.secondary)
                    }
                }
                Button(role: .destructive) {
                    Task { await store.removeRepository(id: repository.id) }
                } label: {
                    Label("Remove Repository", systemImage: "trash")
                }
            }
        }
        .formStyle(.grouped)
    }
}
