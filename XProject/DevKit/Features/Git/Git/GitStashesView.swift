import SwiftUI

/// The "Stashes" pane: list of stashes with apply/pop/drop, plus a push action.
public struct GitStashesView: View {
    private let store: GitStore
    @State private var isPushing = false
    @State private var stashMessage = ""

    public init(store: GitStore) {
        self.store = store
    }

    public var body: some View {
        LoadableView(store.stashes, retry: { Task { await store.refresh() } }) { stashes in
            if stashes.isEmpty {
                EmptyStateView(
                    title: "No Stashes",
                    systemImage: "tray",
                    message: "Stash your working changes to set them aside.",
                    actionTitle: "Stash Changes",
                    action: { isPushing = true }
                )
            } else {
                List {
                    ForEach(stashes) { stash in
                        row(for: stash)
                    }
                }
            }
        }
        .toolbar {
            ToolbarItem {
                Button { isPushing = true } label: { Label("Stash", systemImage: "tray.and.arrow.down") }
            }
        }
        .sheet(isPresented: $isPushing) { pushSheet }
    }

    private func row(for stash: GitStash) -> some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: "tray.full").foregroundStyle(Palette.info)
            VStack(alignment: .leading, spacing: 1) {
                Text(stash.message).lineLimit(1)
                if let branch = stash.branch {
                    Text(branch).font(Typography.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Menu {
                Button("Apply") { Task { await store.stashApply(stash, pop: false) } }
                Button("Pop") { Task { await store.stashApply(stash, pop: true) } }
                Divider()
                Button("Drop", role: .destructive) { Task { await store.stashDrop(stash) } }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
    }

    private var pushSheet: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            Text("Stash Changes").font(Typography.title)
            Form {
                TextField("Message (optional)", text: $stashMessage)
            }
            .formStyle(.grouped)
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { reset() }
                Button("Stash") {
                    let message = stashMessage
                    Task { await store.stashPush(message: message.isEmpty ? nil : message) }
                    reset()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(Spacing.xLarge)
        .frame(width: 400)
    }

    private func reset() {
        isPushing = false
        stashMessage = ""
    }
}
