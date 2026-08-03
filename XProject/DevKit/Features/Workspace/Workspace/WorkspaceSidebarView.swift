import SwiftUI

/// The sidebar column for the Workspace feature: a selectable list of
/// workspaces with an open-task badge, plus creation.
public struct WorkspaceSidebarView: View {
    @Bindable private var store: WorkspaceStore
    @State private var isCreating = false
    @State private var newName = ""
    @State private var newSummary = ""

    public init(store: WorkspaceStore) {
        self.store = store
    }

    public var body: some View {
        LoadableView(store.workspaces, retry: { Task { await store.load() } }) { workspaces in
            if workspaces.isEmpty {
                EmptyStateView(
                    title: "No Workspaces",
                    systemImage: "square.stack.3d.up",
                    message: "Create a workspace to organize repositories, notes, and tasks.",
                    actionTitle: "New Workspace",
                    action: { isCreating = true }
                )
            } else {
                List(selection: $store.selectedWorkspaceID) {
                    ForEach(workspaces) { workspace in
                        SidebarRow(
                            title: workspace.name,
                            systemImage: "square.stack.3d.up",
                            badgeCount: workspace.openTaskCount
                        )
                        .tag(workspace.id)
                    }
                }
            }
        }
        .navigationTitle("Workspaces")
        .toolbar {
            ToolbarItem {
                Button {
                    isCreating = true
                } label: {
                    Label("New Workspace", systemImage: "plus")
                }
                .help("Create a new workspace")
            }
        }
        .sheet(isPresented: $isCreating) {
            createSheet
        }
    }

    private var createSheet: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            Text("New Workspace")
                .font(Typography.title)

            Form {
                TextField("Name", text: $newName)
                TextField("Summary", text: $newSummary, axis: .vertical)
                    .lineLimit(2...4)
            }
            .formStyle(.grouped)

            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { resetCreation() }
                Button("Create") {
                    let name = newName
                    let summary = newSummary
                    Task { await store.createWorkspace(name: name, summary: summary) }
                    resetCreation()
                }
                .buttonStyle(.borderedProminent)
                .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(Spacing.xLarge)
        .frame(width: 420)
    }

    private func resetCreation() {
        isCreating = false
        newName = ""
        newSummary = ""
    }
}
