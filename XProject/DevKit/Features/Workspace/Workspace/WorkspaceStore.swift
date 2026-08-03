import Foundation
import Observation

/// The observable state and behavior for the Workspace feature.
///
/// A main-actor `@Observable` view model exposing workspaces as a ``Loadable``
/// and mediating all mutations through the injected repository. Views read its
/// state and call its intent methods; they never touch persistence directly.
@MainActor
@Observable
public final class WorkspaceStore {
    public private(set) var workspaces: Loadable<[Workspace]> = .idle
    public var selectedWorkspaceID: Workspace.ID?

    private let repository: any WorkspaceRepositoryProtocol
    private let logger = DevKitLogger(category: .workspace)

    public init(repository: any WorkspaceRepositoryProtocol) {
        self.repository = repository
    }

    /// The currently-selected workspace, if any.
    public var selectedWorkspace: Workspace? {
        guard let selectedWorkspaceID, let all = workspaces.value else { return nil }
        return all.first { $0.id == selectedWorkspaceID }
    }

    // MARK: Loading

    /// Loads all workspaces, selecting the first if none is selected.
    public func load() async {
        workspaces = .loading
        do {
            let loaded = try await repository.all()
            workspaces = .loaded(loaded)
            if selectedWorkspaceID == nil {
                selectedWorkspaceID = loaded.first?.id
            }
            logger.info("Loaded \(loaded.count) workspaces.")
        } catch {
            workspaces = .failed(Self.wrap(error, code: "workspace.load.failed"))
            logger.error("Failed to load workspaces: \(String(describing: error))")
        }
    }

    // MARK: Mutations

    /// Creates a new, empty workspace and selects it.
    @discardableResult
    public func createWorkspace(name: String, summary: String = "") async -> Workspace? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let workspace = Workspace(name: trimmed, summary: summary)
        do {
            try await repository.save(workspace)
            await load()
            selectedWorkspaceID = workspace.id
            return workspace
        } catch {
            workspaces = .failed(Self.wrap(error, code: "workspace.create.failed"))
            return nil
        }
    }

    /// Persists edits to an existing workspace, bumping its `updatedAt`.
    public func update(_ workspace: Workspace) async {
        var updated = workspace
        updated.updatedAt = Date()
        do {
            try await repository.save(updated)
            await load()
        } catch {
            workspaces = .failed(Self.wrap(error, code: "workspace.update.failed"))
        }
    }

    /// Deletes a workspace, clearing the selection if it was selected.
    public func delete(id: Workspace.ID) async {
        do {
            try await repository.delete(id: id)
            if selectedWorkspaceID == id { selectedWorkspaceID = nil }
            await load()
        } catch {
            workspaces = .failed(Self.wrap(error, code: "workspace.delete.failed"))
        }
    }

    /// Applies a mutation to the selected workspace and persists it. A single
    /// funnel for the many small edits child views make (add note, toggle task…).
    public func mutateSelected(_ mutation: (inout Workspace) -> Void) async {
        guard var workspace = selectedWorkspace else { return }
        mutation(&workspace)
        await update(workspace)
    }

    // MARK: Helpers

    private static func wrap(_ error: any Error, code: String) -> any DevKitError {
        if let devKitError = error as? any DevKitError { return devKitError }
        return GenericError(code: code, wrapping: error)
    }
}
