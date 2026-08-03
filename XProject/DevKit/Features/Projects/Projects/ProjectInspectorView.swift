import SwiftUI

/// The inspector column for the Projects feature: status, quick actions, and
/// metadata for the selected project.
public struct ProjectInspectorView: View {
    private let store: ProjectsStore
    @State private var isConfirmingDelete = false

    public init(store: ProjectsStore) {
        self.store = store
    }

    public var body: some View {
        Group {
            if let project = store.selectedProject {
                inspector(for: project)
            } else {
                ContentUnavailableView(
                    "No Selection",
                    systemImage: "sidebar.right",
                    description: Text("Select a project to see its details.")
                )
            }
        }
    }

    private func inspector(for project: Project) -> some View {
        Form {
            Section("Status") {
                LabeledContent("Health") { StatusBadge(project.health) }
                Toggle("Favorite", isOn: Binding(
                    get: { project.isFavorite },
                    set: { _ in Task { await store.toggleFavorite(id: project.id) } }
                ))
                LabeledContent("Kind") {
                    Label(project.kind.displayName, systemImage: project.kind.systemImage)
                }
            }

            Section("Timeline") {
                LabeledContent("Created", value: project.createdAt, format: .dateTime.day().month().year())
                if let lastOpenedAt = project.lastOpenedAt {
                    LabeledContent("Last Opened") {
                        Text(lastOpenedAt, format: .relative(presentation: .named))
                    }
                }
            }

            if !project.metadata.isEmpty {
                Section("Metadata") {
                    ForEach(project.metadata) { entry in
                        LabeledContent(entry.key, value: entry.value)
                    }
                }
            }

            Section {
                Button {
                    Task { await store.openInFinder(project) }
                } label: {
                    Label("Reveal in Finder", systemImage: "folder")
                }
                .disabled(project.path.trimmingCharacters(in: .whitespaces).isEmpty)

                Button(role: .destructive) {
                    isConfirmingDelete = true
                } label: {
                    Label("Delete Project", systemImage: "trash")
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog(
            "Delete “\(project.name)”?",
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                Task { await store.delete(id: project.id) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the project from DevKit. Files on disk are not affected.")
        }
    }
}
