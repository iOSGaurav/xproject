import Foundation
import Observation

/// The observable state and behavior for the Git feature.
///
/// Owns the repository list and, for the selected repository, its status,
/// history, branches, stashes, and tags — plus all the intents the UI invokes.
/// Every git call is routed through the injected ``GitServiceProtocol``.
@MainActor
@Observable
public final class GitStore {
    // Repository list
    public private(set) var repositories: Loadable<[GitRepositoryRef]> = .idle
    public var selectedRepositoryID: GitRepositoryRef.ID?

    // Selected-repository state
    public var selectedPane: GitPane = .changes
    public private(set) var status: Loadable<GitStatus> = .idle
    public private(set) var commits: Loadable<[GitCommit]> = .idle
    public private(set) var branches: Loadable<[GitBranch]> = .idle
    public private(set) var stashes: Loadable<[GitStash]> = .idle
    public private(set) var tags: Loadable<[GitTag]> = .idle

    // Diff viewers
    public var selectedFilePath: String?
    public private(set) var fileDiff: Loadable<GitDiff> = .idle
    public var selectedCommitSHA: String?
    public private(set) var commitDiff: Loadable<GitDiff> = .idle

    // Commit composer
    public var useConventionalCommit = true
    public var conventionalCommit = ConventionalCommit()
    public var plainCommitMessage = ""

    // Transient
    public private(set) var isBusy = false
    public var actionError: (any DevKitError)?

    private let service: any GitServiceProtocol
    private let repositoryList: any GitRepositoryListStore
    private let logger = DevKitLogger(category: .git)

    init(service: any GitServiceProtocol, repositoryList: any GitRepositoryListStore) {
        self.service = service
        self.repositoryList = repositoryList
    }

    // MARK: Derived

    public var selectedRepository: GitRepositoryRef? {
        guard let selectedRepositoryID, let all = repositories.value else { return nil }
        return all.first { $0.id == selectedRepositoryID }
    }

    private var currentPath: String? { selectedRepository?.path }

    /// The message that will be committed, honoring the composer mode.
    public var effectiveCommitMessage: String {
        useConventionalCommit ? conventionalCommit.formatted() : plainCommitMessage
    }

    // MARK: Repository list

    public func loadRepositories() async {
        repositories = .loading
        do {
            let refs = try await repositoryList.all()
            repositories = .loaded(refs)
            if selectedRepositoryID == nil, let first = refs.first {
                await select(id: first.id)
            }
        } catch {
            repositories = .failed(Self.wrap(error, code: "git.repos.load.failed"))
        }
    }

    /// Validates and adds a repository at the given working-tree path.
    public func addRepository(path: String) async {
        let trimmed = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard await service.isRepository(at: trimmed) else {
            actionError = GitError.notARepository(path: trimmed)
            return
        }
        let name = URL(fileURLWithPath: trimmed).lastPathComponent
        let ref = GitRepositoryRef(name: name, path: trimmed)
        do {
            try await repositoryList.add(ref)
            await loadRepositories()
            await select(id: ref.id)
        } catch {
            actionError = Self.wrap(error, code: "git.repos.add.failed")
        }
    }

    public func removeRepository(id: GitRepositoryRef.ID) async {
        do {
            try await repositoryList.remove(id: id)
            if selectedRepositoryID == id { selectedRepositoryID = nil }
            await loadRepositories()
        } catch {
            actionError = Self.wrap(error, code: "git.repos.remove.failed")
        }
    }

    public func select(id: GitRepositoryRef.ID) async {
        selectedRepositoryID = id
        selectedFilePath = nil
        selectedCommitSHA = nil
        fileDiff = .idle
        commitDiff = .idle
        await refresh()
    }

    // MARK: Refresh

    /// Reloads all state for the selected repository concurrently.
    public func refresh() async {
        guard let path = currentPath else { return }
        status = .loading
        commits = .loading
        branches = .loading
        stashes = .loading
        tags = .loading

        async let statusResult = load { try await self.service.status(at: path) }
        async let commitsResult = load { try await self.service.log(maxCount: 200, at: path) }
        async let branchesResult = load { try await self.service.branches(at: path) }
        async let stashesResult = load { try await self.service.stashes(at: path) }
        async let tagsResult = load { try await self.service.tags(at: path) }

        status = await statusResult
        commits = await commitsResult
        branches = await branchesResult
        stashes = await stashesResult
        tags = await tagsResult
    }

    // MARK: Working copy

    public func stage(_ change: GitFileChange) async {
        await perform(code: "git.stage.failed") {
            try await self.service.stage(paths: [change.path], at: $0)
        }
    }

    public func unstage(_ change: GitFileChange) async {
        await perform(code: "git.unstage.failed") {
            try await self.service.unstage(paths: [change.path], at: $0)
        }
    }

    public func discard(_ change: GitFileChange) async {
        await perform(code: "git.discard.failed") {
            try await self.service.discard(paths: [change.path], at: $0)
        }
    }

    public func stageAll() async {
        await perform(code: "git.stageAll.failed") { try await self.service.stageAll(at: $0) }
    }

    public func commit() async {
        let message = effectiveCommitMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { return }
        await perform(code: "git.commit.failed") { try await self.service.commit(message: message, at: $0) }
        conventionalCommit = ConventionalCommit()
        plainCommitMessage = ""
    }

    // MARK: Diff selection

    public func selectFile(_ change: GitFileChange) async {
        selectedFilePath = change.path
        guard let path = currentPath else { return }
        fileDiff = .loading
        do {
            let staged = change.unstagedKind == nil && change.stagedKind != nil
            let diff = staged
                ? try await service.diffStaged(at: path)
                : try await service.diffUnstaged(at: path)
            fileDiff = .loaded(GitDiff(files: diff.files.filter { $0.displayPath == change.path }))
        } catch {
            fileDiff = .failed(Self.wrap(error, code: "git.diff.failed"))
        }
    }

    public func selectCommit(_ sha: String) async {
        selectedCommitSHA = sha
        guard let path = currentPath else { return }
        commitDiff = .loading
        do {
            commitDiff = .loaded(try await service.diff(commitSHA: sha, at: path))
        } catch {
            commitDiff = .failed(Self.wrap(error, code: "git.commitDiff.failed"))
        }
    }

    // MARK: Branches

    public func checkout(_ branch: GitBranch) async {
        await perform(code: "git.checkout.failed") { try await self.service.checkout(branch: branch.name, at: $0) }
    }

    public func createBranch(name: String, checkout: Bool) async {
        await perform(code: "git.branch.create.failed") {
            try await self.service.createBranch(name: name, checkout: checkout, at: $0)
        }
    }

    public func deleteBranch(_ branch: GitBranch, force: Bool) async {
        await perform(code: "git.branch.delete.failed") {
            try await self.service.deleteBranch(name: branch.name, force: force, at: $0)
        }
    }

    public func merge(_ branch: GitBranch) async {
        await perform(code: "git.merge.failed") { try await self.service.merge(branch: branch.name, at: $0) }
    }

    // MARK: Stashes

    public func stashPush(message: String?) async {
        await perform(code: "git.stash.push.failed") { try await self.service.stashPush(message: message, at: $0) }
    }

    public func stashApply(_ stash: GitStash, pop: Bool) async {
        await perform(code: "git.stash.apply.failed") {
            try await self.service.stashApply(index: stash.index, pop: pop, at: $0)
        }
    }

    public func stashDrop(_ stash: GitStash) async {
        await perform(code: "git.stash.drop.failed") { try await self.service.stashDrop(index: stash.index, at: $0) }
    }

    // MARK: Tags

    public func createTag(name: String, message: String?) async {
        await perform(code: "git.tag.create.failed") {
            try await self.service.createTag(name: name, message: message, at: $0)
        }
    }

    public func deleteTag(_ tag: GitTag) async {
        await perform(code: "git.tag.delete.failed") { try await self.service.deleteTag(name: tag.name, at: $0) }
    }

    // MARK: Sync

    public func fetch() async {
        await perform(code: "git.fetch.failed") { try await self.service.fetch(at: $0) }
    }

    public func pull() async {
        await perform(code: "git.pull.failed") { try await self.service.pull(at: $0) }
    }

    public func push() async {
        await perform(code: "git.push.failed") { try await self.service.push(at: $0) }
    }

    // MARK: History rewriting

    public func cherryPick(sha: String) async {
        await perform(code: "git.cherryPick.failed") { try await self.service.cherryPick(sha: sha, at: $0) }
    }

    public func revert(sha: String) async {
        await perform(code: "git.revert.failed") { try await self.service.revert(sha: sha, at: $0) }
    }

    // MARK: Helpers

    /// Runs a path-scoped git action, then refreshes; surfaces failures.
    private func perform(
        code: String,
        _ body: @escaping (String) async throws -> Void
    ) async {
        guard let path = currentPath else { return }
        isBusy = true
        do {
            try await body(path)
            await refresh()
        } catch {
            actionError = Self.wrap(error, code: code)
        }
        isBusy = false
    }

    /// Wraps a throwing producer into a ``Loadable`` result.
    private func load<T: Sendable>(_ body: () async throws -> T) async -> Loadable<T> {
        do {
            return .loaded(try await body())
        } catch {
            return .failed(Self.wrap(error, code: "git.load.failed"))
        }
    }

    private static func wrap(_ error: any Error, code: String) -> any DevKitError {
        if let devKitError = error as? any DevKitError { return devKitError }
        return GenericError(code: code, wrapping: error)
    }
}
