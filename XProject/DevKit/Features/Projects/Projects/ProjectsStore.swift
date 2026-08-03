import Foundation
import AppKit
import Observation

/// The observable state and behavior for the Projects feature.
@MainActor
@Observable
public final class ProjectsStore {
    public private(set) var projects: Loadable<[Project]> = .idle
    public var selectedProjectID: Project.ID?
    public var filter: ProjectFilter = .all

    private let repository: any ProjectsRepositoryProtocol
    private let logger = DevKitLogger(category: .projects)

    public init(repository: any ProjectsRepositoryProtocol) {
        self.repository = repository
    }

    // MARK: Derived collections

    public var selectedProject: Project? {
        guard let selectedProjectID, let all = projects.value else { return nil }
        return all.first { $0.id == selectedProjectID }
    }

    /// Projects matching the active sidebar filter, in a sensible order.
    public var filteredProjects: [Project] {
        guard let all = projects.value else { return [] }
        switch filter {
        case .all:
            return all.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .favorites:
            return all.filter(\.isFavorite)
                .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .recent:
            return recentProjects
        }
    }

    public var favoriteProjects: [Project] {
        (projects.value ?? []).filter(\.isFavorite)
    }

    /// Recently-opened projects, most recent first (limited to a useful count).
    public var recentProjects: [Project] {
        (projects.value ?? [])
            .filter { $0.lastOpenedAt != nil }
            .sorted { ($0.lastOpenedAt ?? .distantPast) > ($1.lastOpenedAt ?? .distantPast) }
    }

    // MARK: Loading

    public func load() async {
        projects = .loading
        do {
            let loaded = try await repository.all()
            projects = .loaded(loaded)
            logger.info("Loaded \(loaded.count) projects.")
        } catch {
            projects = .failed(Self.wrap(error, code: "projects.load.failed"))
            logger.error("Failed to load projects: \(String(describing: error))")
        }
    }

    // MARK: Mutations

    @discardableResult
    public func createProject(name: String, kind: ProjectKind = .app) async -> Project? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let project = Project(name: trimmed, kind: kind)
        return await persist(project, code: "projects.create.failed") { self.selectedProjectID = project.id }
    }

    public func update(_ project: Project) async {
        _ = await persist(project, code: "projects.update.failed")
    }

    public func delete(id: Project.ID) async {
        do {
            try await repository.delete(id: id)
            if selectedProjectID == id { selectedProjectID = nil }
            await load()
        } catch {
            projects = .failed(Self.wrap(error, code: "projects.delete.failed"))
        }
    }

    public func toggleFavorite(id: Project.ID) async {
        guard var project = (projects.value ?? []).first(where: { $0.id == id }) else { return }
        project.isFavorite.toggle()
        await update(project)
    }

    /// Records that a project was opened, updating its recency.
    public func markOpened(id: Project.ID) async {
        guard var project = (projects.value ?? []).first(where: { $0.id == id }) else { return }
        project.lastOpenedAt = Date()
        await update(project)
    }

    /// Reveals the project's directory in Finder and records the open.
    public func openInFinder(_ project: Project) async {
        let trimmed = project.path.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: trimmed)])
        }
        await markOpened(id: project.id)
    }

    // MARK: Helpers

    @discardableResult
    private func persist(
        _ project: Project,
        code: String,
        onSuccess: () -> Void = {}
    ) async -> Project? {
        do {
            try await repository.save(project)
            await load()
            onSuccess()
            return project
        } catch {
            projects = .failed(Self.wrap(error, code: code))
            return nil
        }
    }

    private static func wrap(_ error: any Error, code: String) -> any DevKitError {
        if let devKitError = error as? any DevKitError { return devKitError }
        return GenericError(code: code, wrapping: error)
    }
}
