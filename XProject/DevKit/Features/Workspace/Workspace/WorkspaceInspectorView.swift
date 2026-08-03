import SwiftUI

/// The inspector column for the Workspace feature: at-a-glance metadata and
/// destructive actions for the selected workspace.
public struct WorkspaceInspectorView: View {
    private let store: WorkspaceStore
    @State private var isConfirmingDelete = false

    public init(store: WorkspaceStore) {
        self.store = store
    }

    public var body: some View {
        Group {
            if let workspace = store.selectedWorkspace {
                inspector(for: workspace)
            } else {
                ContentUnavailableView(
                    "No Selection",
                    systemImage: "sidebar.right",
                    description: Text("Select a workspace to see its details.")
                )
            }
        }
    }

    private func inspector(for workspace: Workspace) -> some View {
        Form {
            Section("Overview") {
                LabeledContent("Name", value: workspace.name)
                if !workspace.summary.isEmpty {
                    LabeledContent("Summary", value: workspace.summary)
                }
                LabeledContent("Created", value: workspace.createdAt, format: .dateTime.day().month().year())
                LabeledContent("Updated", value: workspace.updatedAt, format: .dateTime.day().month().year())
            }

            Section("Contents") {
                metric("Repositories", workspace.repositories.count, "folder")
                metric("Notes", workspace.notes.count, "note.text")
                metric("Open Tasks", workspace.openTaskCount, "checklist")
                metric("Environment", workspace.environmentVariables.count, "key")
                metric("Scripts", workspace.scripts.count, "terminal")
                metric("Bookmarks", workspace.bookmarks.count, "bookmark")
            }

            if !workspace.tags.isEmpty {
                Section("Tags") {
                    ForEach(workspace.tags) { tag in
                        Label(tag.name, systemImage: "tag")
                    }
                }
            }

            Section {
                Button(role: .destructive) {
                    isConfirmingDelete = true
                } label: {
                    Label("Delete Workspace", systemImage: "trash")
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog(
            "Delete “\(workspace.name)”?",
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                Task { await store.delete(id: workspace.id) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently removes the workspace and all of its contents.")
        }
    }

    private func metric(_ title: String, _ count: Int, _ systemImage: String) -> some View {
        LabeledContent {
            Text("\(count)")
                .monospacedDigit()
                .foregroundStyle(.secondary)
        } label: {
            Label(title, systemImage: systemImage)
        }
    }
}
