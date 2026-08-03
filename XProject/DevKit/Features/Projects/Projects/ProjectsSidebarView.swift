import SwiftUI

/// The sidebar column for the Projects feature: a filter control plus a
/// selectable list of projects with health and favorite affordances.
public struct ProjectsSidebarView: View {
    @Bindable private var store: ProjectsStore
    @State private var isCreating = false
    @State private var newName = ""
    @State private var newKind: ProjectKind = .app

    public init(store: ProjectsStore) {
        self.store = store
    }

    public var body: some View {
        VStack(spacing: 0) {
            Picker("Filter", selection: $store.filter) {
                ForEach(ProjectFilter.allCases) { filter in
                    Label(filter.title, systemImage: filter.systemImage).tag(filter)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(Spacing.small)

            list
        }
        .navigationTitle("Projects")
        .toolbar {
            ToolbarItem {
                Button {
                    isCreating = true
                } label: {
                    Label("New Project", systemImage: "plus")
                }
                .help("Add a project")
            }
        }
        .sheet(isPresented: $isCreating) { createSheet }
    }

    private var list: some View {
        LoadableView(store.projects, retry: { Task { await store.load() } }) { _ in
            let projects = store.filteredProjects
            if projects.isEmpty {
                EmptyStateView(
                    title: "Nothing Here",
                    systemImage: store.filter.systemImage,
                    message: "No projects match the ‘\(store.filter.title)’ filter."
                )
            } else {
                List(selection: $store.selectedProjectID) {
                    ForEach(projects) { project in
                        row(for: project).tag(project.id)
                    }
                }
            }
        }
    }

    private func row(for project: Project) -> some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: project.kind.systemImage)
                .foregroundStyle(Palette.accent)
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 1) {
                Text(project.name).lineLimit(1)
                Text(project.kind.displayName)
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: project.health.systemImage)
                .foregroundStyle(healthColor(project.health))
                .accessibilityLabel("Health \(project.health.rawValue)")
            Button {
                Task { await store.toggleFavorite(id: project.id) }
            } label: {
                Image(systemName: project.isFavorite ? "star.fill" : "star")
                    .foregroundStyle(project.isFavorite ? Palette.warning : Palette.neutral)
            }
            .buttonStyle(.plain)
            .help(project.isFavorite ? "Remove from favorites" : "Add to favorites")
        }
    }

    private func healthColor(_ status: HealthStatus) -> Color {
        switch status {
        case .healthy: Palette.success
        case .warning: Palette.warning
        case .critical: Palette.danger
        case .unknown: Palette.neutral
        }
    }

    private var createSheet: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            Text("New Project").font(Typography.title)
            Form {
                TextField("Name", text: $newName)
                Picker("Kind", selection: $newKind) {
                    ForEach(ProjectKind.allCases) { kind in
                        Label(kind.displayName, systemImage: kind.systemImage).tag(kind)
                    }
                }
            }
            .formStyle(.grouped)
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { resetCreation() }
                Button("Create") {
                    let name = newName
                    let kind = newKind
                    Task { await store.createProject(name: name, kind: kind) }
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
        newKind = .app
    }
}
