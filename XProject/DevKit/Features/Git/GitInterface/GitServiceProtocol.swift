import Foundation

/// The full surface of git operations DevKit exposes.
///
/// Defined in the interface module so the store, views, and any AI/plugin
/// consumers depend on the contract rather than the CLI implementation. All
/// paths are absolute working-tree roots.
public protocol GitServiceProtocol: Sendable {
    // Repository
    func isRepository(at path: String) async -> Bool
    func currentBranch(at path: String) async throws -> String?
    func clone(url: String, into destination: String) async throws

    // Status & diff
    func status(at path: String) async throws -> GitStatus
    func diffUnstaged(at path: String) async throws -> GitDiff
    func diffStaged(at path: String) async throws -> GitDiff
    func diff(commitSHA: String, at path: String) async throws -> GitDiff

    // Staging & commit
    func stage(paths: [String], at path: String) async throws
    func unstage(paths: [String], at path: String) async throws
    func stageAll(at path: String) async throws
    func discard(paths: [String], at path: String) async throws
    func commit(message: String, at path: String) async throws

    // History
    func log(maxCount: Int, at path: String) async throws -> [GitCommit]

    // Branches
    func branches(at path: String) async throws -> [GitBranch]
    func checkout(branch: String, at path: String) async throws
    func createBranch(name: String, checkout: Bool, at path: String) async throws
    func deleteBranch(name: String, force: Bool, at path: String) async throws
    func merge(branch: String, at path: String) async throws

    // Stash
    func stashes(at path: String) async throws -> [GitStash]
    func stashPush(message: String?, at path: String) async throws
    func stashApply(index: Int, pop: Bool, at path: String) async throws
    func stashDrop(index: Int, at path: String) async throws

    // Tags
    func tags(at path: String) async throws -> [GitTag]
    func createTag(name: String, message: String?, at path: String) async throws
    func deleteTag(name: String, at path: String) async throws

    // Remotes & sync
    func remotes(at path: String) async throws -> [GitRemote]
    func fetch(at path: String) async throws
    func pull(at path: String) async throws
    func push(at path: String) async throws

    // History rewriting helpers
    func cherryPick(sha: String, at path: String) async throws
    func revert(sha: String, at path: String) async throws
}
