import Foundation

/// The persistence boundary for projects, defined independently of any storage
/// engine so the store and views depend only on this contract.
public protocol ProjectsRepositoryProtocol: Sendable {
    func all() async throws -> [Project]
    func fetch(id: Project.ID) async throws -> Project?
    func save(_ project: Project) async throws
    func delete(id: Project.ID) async throws
}
