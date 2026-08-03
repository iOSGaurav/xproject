import Foundation

/// The persistence boundary for workspaces.
///
/// Defined in the interface module (independent of any storage engine) so the
/// store and views depend only on this contract. The implementation provides a
/// SwiftData-backed conformer; tests use an in-memory one.
public protocol WorkspaceRepositoryProtocol: Sendable {
    func all() async throws -> [Workspace]
    func fetch(id: Workspace.ID) async throws -> Workspace?
    func save(_ workspace: Workspace) async throws
    func delete(id: Workspace.ID) async throws
}
