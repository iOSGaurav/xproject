import SwiftUI

/// The content column when a project is selected: a full editor for its
/// metadata, health, quick launch, repository, tags, and notes.
public struct ProjectDetailView: View {
    private let store: ProjectsStore
    @State private var draft = Project(name: "")
    @State private var newTagName = ""

    public init(store: ProjectsStore) {
        self.store = store
    }

    public var body: some View {
        Form {
            detailsSection
            healthSection
            quickLaunchSection
            repositorySection
            tagsSection
            metadataSection
            notesSection
        }
        .formStyle(.grouped)
        .navigationTitle(draft.name.isEmpty ? "Project" : draft.name)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }.help("Save changes")
            }
        }
        .task(id: store.selectedProjectID) { syncDraft() }
        .onChange(of: store.selectedProject) { _, _ in syncDraft() }
    }

    private var detailsSection: some View {
        Section("Details") {
            TextField("Name", text: $draft.name).onSubmit(save)
            TextField("Summary", text: $draft.summary, axis: .vertical)
                .lineLimit(2...4)
                .onSubmit(save)
            Picker("Kind", selection: $draft.kind) {
                ForEach(ProjectKind.allCases) { kind in
                    Label(kind.displayName, systemImage: kind.systemImage).tag(kind)
                }
            }
            .onChange(of: draft.kind) { _, _ in save() }
            HStack {
                TextField("Path", text: $draft.path).onSubmit(save)
                    .font(Typography.codeSmall)
                Button("Reveal") {
                    Task { await store.openInFinder(draft) }
                }
                .disabled(draft.path.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private var healthSection: some View {
        Section("Health") {
            Picker("Status", selection: $draft.health) {
                ForEach(HealthStatus.allCases, id: \.self) { status in
                    Label(status.rawValue.capitalized, systemImage: status.systemImage).tag(status)
                }
            }
            .onChange(of: draft.health) { _, _ in save() }
        }
    }

    private var quickLaunchSection: some View {
        Section("Quick Launch") {
            TextField(
                "Command (optional)",
                text: Binding(
                    get: { draft.quickLaunchCommand ?? "" },
                    set: { draft.quickLaunchCommand = $0.isEmpty ? nil : $0 }
                )
            )
            .font(Typography.codeSmall)
            .onSubmit(save)
        }
    }

    private var repositorySection: some View {
        Section("Repository") {
            TextField(
                "Remote URL (optional)",
                text: Binding(
                    get: { draft.repositoryURL ?? "" },
                    set: { draft.repositoryURL = $0.isEmpty ? nil : $0 }
                )
            )
            .font(Typography.codeSmall)
            .onSubmit(save)
        }
    }

    private var tagsSection: some View {
        Section("Tags") {
            if !draft.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.small) {
                        ForEach(draft.tags) { tag in
                            HStack(spacing: Spacing.xSmall) {
                                Text(tag.name)
                                Button {
                                    draft.tags.removeAll { $0.id == tag.id }
                                    save()
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                }
                                .buttonStyle(.plain)
                            }
                            .font(Typography.caption)
                            .padding(.horizontal, Spacing.small)
                            .padding(.vertical, Spacing.xxSmall)
                            .background(Palette.selection, in: Capsule())
                        }
                    }
                }
            }
            HStack {
                TextField("Add tag", text: $newTagName)
                    .onSubmit(addTag)
                Button("Add", action: addTag)
                    .disabled(newTagName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private var metadataSection: some View {
        Section {
            ForEach($draft.metadata) { $entry in
                HStack(spacing: Spacing.small) {
                    TextField("Key", text: $entry.key).onSubmit(save)
                        .font(Typography.codeSmall)
                    TextField("Value", text: $entry.value).onSubmit(save)
                }
            }
            .onDelete { offsets in
                draft.metadata.remove(atOffsets: offsets)
                save()
            }
        } header: {
            HStack {
                Text("Metadata")
                Spacer()
                Button {
                    draft.metadata.append(ProjectMetadataEntry(key: "key", value: ""))
                    save()
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(.borderless)
            }
        }
    }

    private var notesSection: some View {
        Section("Notes") {
            TextEditor(text: $draft.notes)
                .font(Typography.body)
                .frame(minHeight: 120)
        }
    }

    // MARK: Actions

    private func addTag() {
        let name = newTagName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        draft.tags.append(Tag(name: name))
        newTagName = ""
        save()
    }

    private func syncDraft() {
        if let project = store.selectedProject {
            draft = project
        }
    }

    private func save() {
        let snapshot = draft
        Task { await store.update(snapshot) }
    }
}
