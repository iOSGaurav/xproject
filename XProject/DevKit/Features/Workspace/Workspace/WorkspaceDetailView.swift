import SwiftUI

/// The content column for the Workspace feature: a full editor for the selected
/// workspace's repositories, notes, tasks, environment variables, scripts, and
/// bookmarks.
///
/// Edits are made against a local `draft` so SwiftUI can bind directly into the
/// nested collections; structural changes and field commits are persisted
/// through the store, which keeps the source of truth authoritative.
public struct WorkspaceDetailView: View {
    private let store: WorkspaceStore
    @State private var draft = Workspace(name: "")

    public init(store: WorkspaceStore) {
        self.store = store
    }

    public var body: some View {
        Group {
            if store.selectedWorkspace != nil {
                editor
            } else {
                EmptyStateView(
                    title: "No Workspace Selected",
                    systemImage: "square.stack.3d.up",
                    message: "Select a workspace from the sidebar, or create a new one."
                )
            }
        }
        .task(id: store.selectedWorkspaceID) { syncDraft() }
        .onChange(of: store.selectedWorkspace) { _, _ in syncDraft() }
    }

    private var editor: some View {
        Form {
            detailsSection
            repositoriesSection
            tasksSection
            notesSection
            environmentSection
            scriptsSection
            bookmarksSection
        }
        .formStyle(.grouped)
        .navigationTitle(draft.name.isEmpty ? "Workspace" : draft.name)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .help("Save changes to this workspace")
            }
        }
    }

    // MARK: Sections

    private var detailsSection: some View {
        Section("Details") {
            TextField("Name", text: $draft.name)
                .onSubmit(save)
            TextField("Summary", text: $draft.summary, axis: .vertical)
                .lineLimit(2...5)
                .onSubmit(save)
        }
    }

    private var repositoriesSection: some View {
        Section {
            ForEach($draft.repositories) { $repository in
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    TextField("Name", text: $repository.name).onSubmit(save)
                    TextField("Path", text: $repository.path).onSubmit(save)
                        .font(Typography.codeSmall)
                        .foregroundStyle(.secondary)
                }
            }
            .onDelete { remove(\.repositories, at: $0) }
        } header: {
            sectionHeader("Repositories", count: draft.repositories.count) {
                draft.repositories.append(RepositoryReference(name: "New Repository", path: ""))
                save()
            }
        }
    }

    private var tasksSection: some View {
        Section {
            ForEach($draft.tasks) { $task in
                HStack(spacing: Spacing.small) {
                    Button {
                        task.isCompleted.toggle()
                        save()
                    } label: {
                        Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(task.isCompleted ? Palette.success : Palette.neutral)
                    }
                    .buttonStyle(.plain)

                    TextField("Task", text: $task.title).onSubmit(save)
                        .strikethrough(task.isCompleted)

                    Picker("Priority", selection: $task.priority) {
                        ForEach(WorkspaceTask.Priority.allCases, id: \.self) { priority in
                            Text(priority.rawValue.capitalized).tag(priority)
                        }
                    }
                    .labelsHidden()
                    .fixedSize()
                    .onChange(of: task.priority) { _, _ in save() }
                }
            }
            .onDelete { remove(\.tasks, at: $0) }
        } header: {
            sectionHeader("Tasks", count: draft.tasks.count) {
                draft.tasks.append(WorkspaceTask(title: "New Task"))
                save()
            }
        }
    }

    private var notesSection: some View {
        Section {
            ForEach($draft.notes) { $note in
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    TextField("Title", text: $note.title).onSubmit(save)
                        .font(Typography.headline)
                    TextField("Note", text: $note.body, axis: .vertical)
                        .lineLimit(1...6)
                        .onSubmit(save)
                }
            }
            .onDelete { remove(\.notes, at: $0) }
        } header: {
            sectionHeader("Notes", count: draft.notes.count) {
                draft.notes.append(WorkspaceNote(title: "New Note"))
                save()
            }
        }
    }

    private var environmentSection: some View {
        Section {
            ForEach($draft.environmentVariables) { $variable in
                HStack(spacing: Spacing.small) {
                    TextField("KEY", text: $variable.key).onSubmit(save)
                        .font(Typography.codeSmall)
                    if variable.isSecret {
                        SecureField("value", text: $variable.value).onSubmit(save)
                    } else {
                        TextField("value", text: $variable.value).onSubmit(save)
                            .font(Typography.codeSmall)
                    }
                    Toggle("Secret", isOn: $variable.isSecret)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .onChange(of: variable.isSecret) { _, _ in save() }
                        .help("Mask this value")
                }
            }
            .onDelete { remove(\.environmentVariables, at: $0) }
        } header: {
            sectionHeader("Environment Variables", count: draft.environmentVariables.count) {
                draft.environmentVariables.append(EnvironmentVariable(key: "NEW_KEY", value: ""))
                save()
            }
        }
    }

    private var scriptsSection: some View {
        Section {
            ForEach($draft.scripts) { $script in
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    TextField("Name", text: $script.name).onSubmit(save)
                    TextField("Command", text: $script.command).onSubmit(save)
                        .font(Typography.codeSmall)
                }
            }
            .onDelete { remove(\.scripts, at: $0) }
        } header: {
            sectionHeader("Scripts", count: draft.scripts.count) {
                draft.scripts.append(WorkspaceScript(name: "New Script", command: ""))
                save()
            }
        }
    }

    private var bookmarksSection: some View {
        Section {
            ForEach($draft.bookmarks) { $bookmark in
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    TextField("Title", text: $bookmark.title).onSubmit(save)
                    TextField("URL", text: $bookmark.url).onSubmit(save)
                        .font(Typography.codeSmall)
                        .foregroundStyle(.secondary)
                }
            }
            .onDelete { remove(\.bookmarks, at: $0) }
        } header: {
            sectionHeader("Bookmarks", count: draft.bookmarks.count) {
                draft.bookmarks.append(Bookmark(title: "New Bookmark", url: ""))
                save()
            }
        }
    }

    // MARK: Helpers

    private func sectionHeader(
        _ title: String,
        count: Int,
        onAdd: @escaping () -> Void
    ) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text("\(count)")
                .foregroundStyle(.secondary)
            Button(action: onAdd) {
                Image(systemName: "plus")
            }
            .buttonStyle(.borderless)
            .help("Add \(title.lowercased())")
        }
    }

    private func remove<Element>(
        _ keyPath: WritableKeyPath<Workspace, [Element]>,
        at offsets: IndexSet
    ) {
        draft[keyPath: keyPath].remove(atOffsets: offsets)
        save()
    }

    private func syncDraft() {
        if let workspace = store.selectedWorkspace {
            draft = workspace
        }
    }

    private func save() {
        let snapshot = draft
        Task { await store.update(snapshot) }
    }
}
