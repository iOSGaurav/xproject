import SwiftUI

/// The "Branches" pane: local and remote branches with checkout, create,
/// delete, and merge actions.
public struct GitBranchesView: View {
    private let store: GitStore
    @State private var isCreating = false
    @State private var newBranchName = ""
    @State private var checkoutOnCreate = true

    public init(store: GitStore) {
        self.store = store
    }

    public var body: some View {
        LoadableView(store.branches, retry: { Task { await store.refresh() } }) { branches in
            List {
                Section("Local") {
                    ForEach(branches.filter { !$0.isRemote }) { branch in
                        row(for: branch)
                    }
                }
                let remotes = branches.filter(\.isRemote)
                if !remotes.isEmpty {
                    Section("Remote") {
                        ForEach(remotes) { branch in
                            row(for: branch)
                        }
                    }
                }
            }
        }
        .toolbar {
            ToolbarItem {
                Button { isCreating = true } label: { Label("New Branch", systemImage: "plus") }
            }
        }
        .sheet(isPresented: $isCreating) { createSheet }
    }

    private func row(for branch: GitBranch) -> some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: branch.isCurrent ? "checkmark.circle.fill" : "arrow.triangle.branch")
                .foregroundStyle(branch.isCurrent ? Palette.success : Palette.neutral)
            Text(branch.name)
                .fontWeight(branch.isCurrent ? .semibold : .regular)
                .lineLimit(1)
            Spacer()
            if branch.ahead > 0 { Badge("↑\(branch.ahead)", tint: Palette.success) }
            if branch.behind > 0 { Badge("↓\(branch.behind)", tint: Palette.warning) }
        }
        .contextMenu {
            if !branch.isCurrent {
                Button("Checkout") { Task { await store.checkout(branch) } }
                Button("Merge into Current") { Task { await store.merge(branch) } }
                if !branch.isRemote {
                    Divider()
                    Button("Delete", role: .destructive) { Task { await store.deleteBranch(branch, force: false) } }
                    Button("Force Delete", role: .destructive) { Task { await store.deleteBranch(branch, force: true) } }
                }
            }
        }
    }

    private var createSheet: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            Text("New Branch").font(Typography.title)
            Form {
                TextField("Branch name", text: $newBranchName)
                Toggle("Checkout after creating", isOn: $checkoutOnCreate)
            }
            .formStyle(.grouped)
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { reset() }
                Button("Create") {
                    let name = newBranchName
                    let checkout = checkoutOnCreate
                    Task { await store.createBranch(name: name, checkout: checkout) }
                    reset()
                }
                .buttonStyle(.borderedProminent)
                .disabled(newBranchName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(Spacing.xLarge)
        .frame(width: 400)
    }

    private func reset() {
        isCreating = false
        newBranchName = ""
        checkoutOnCreate = true
    }
}
