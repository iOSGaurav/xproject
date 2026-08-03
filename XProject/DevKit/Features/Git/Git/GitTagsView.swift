import SwiftUI

/// The "Tags" pane: list of tags with create and delete.
public struct GitTagsView: View {
    private let store: GitStore
    @State private var isCreating = false
    @State private var newTagName = ""
    @State private var newTagMessage = ""

    public init(store: GitStore) {
        self.store = store
    }

    public var body: some View {
        LoadableView(store.tags, retry: { Task { await store.refresh() } }) { tags in
            if tags.isEmpty {
                EmptyStateView(
                    title: "No Tags",
                    systemImage: "tag",
                    message: "Tag a commit to mark a release.",
                    actionTitle: "New Tag",
                    action: { isCreating = true }
                )
            } else {
                List {
                    ForEach(tags) { tag in
                        row(for: tag)
                    }
                }
            }
        }
        .toolbar {
            ToolbarItem {
                Button { isCreating = true } label: { Label("New Tag", systemImage: "plus") }
            }
        }
        .sheet(isPresented: $isCreating) { createSheet }
    }

    private func row(for tag: GitTag) -> some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: "tag").foregroundStyle(Palette.accent)
            VStack(alignment: .leading, spacing: 1) {
                Text(tag.name).fontWeight(.medium)
                if let message = tag.message {
                    Text(message).font(Typography.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer()
            Text(tag.targetSHA.prefix(7))
                .font(Typography.codeSmall)
                .foregroundStyle(.tertiary)
        }
        .contextMenu {
            Button("Delete", role: .destructive) { Task { await store.deleteTag(tag) } }
        }
    }

    private var createSheet: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            Text("New Tag").font(Typography.title)
            Form {
                TextField("Name", text: $newTagName)
                TextField("Message (optional)", text: $newTagMessage)
            }
            .formStyle(.grouped)
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { reset() }
                Button("Create") {
                    let name = newTagName
                    let message = newTagMessage
                    Task { await store.createTag(name: name, message: message.isEmpty ? nil : message) }
                    reset()
                }
                .buttonStyle(.borderedProminent)
                .disabled(newTagName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(Spacing.xLarge)
        .frame(width: 400)
    }

    private func reset() {
        isCreating = false
        newTagName = ""
        newTagMessage = ""
    }
}
