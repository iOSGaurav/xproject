import Foundation

/// A git repository the user has added to DevKit.
public struct GitRepositoryRef: Identifiable, Sendable, Hashable, Codable {
    public let id: Identifier<GitRepositoryRef>
    public var name: String
    /// Absolute path to the working-tree root.
    public var path: String
    public var addedAt: Date

    public init(
        id: Identifier<GitRepositoryRef> = .generate(),
        name: String,
        path: String,
        addedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.path = path
        self.addedAt = addedAt
    }
}

/// A branch, local or remote, with tracking information.
public struct GitBranch: Identifiable, Sendable, Hashable, Codable {
    public var id: String { name }
    public let name: String
    public let isCurrent: Bool
    public let isRemote: Bool
    public let upstream: String?
    public let ahead: Int
    public let behind: Int

    public init(
        name: String,
        isCurrent: Bool = false,
        isRemote: Bool = false,
        upstream: String? = nil,
        ahead: Int = 0,
        behind: Int = 0
    ) {
        self.name = name
        self.isCurrent = isCurrent
        self.isRemote = isRemote
        self.upstream = upstream
        self.ahead = ahead
        self.behind = behind
    }
}

/// A single commit in the history.
public struct GitCommit: Identifiable, Sendable, Hashable, Codable {
    public var id: String { sha }
    public let sha: String
    public let shortSHA: String
    public let summary: String
    public let body: String
    public let authorName: String
    public let authorEmail: String
    public let date: Date
    public let parentSHAs: [String]

    public var isMerge: Bool { parentSHAs.count > 1 }

    public init(
        sha: String,
        shortSHA: String,
        summary: String,
        body: String,
        authorName: String,
        authorEmail: String,
        date: Date,
        parentSHAs: [String]
    ) {
        self.sha = sha
        self.shortSHA = shortSHA
        self.summary = summary
        self.body = body
        self.authorName = authorName
        self.authorEmail = authorEmail
        self.date = date
        self.parentSHAs = parentSHAs
    }
}

/// The kind of change applied to a file in the working tree or index.
public enum GitChangeKind: String, Sendable, Codable, Hashable {
    case added
    case modified
    case deleted
    case renamed
    case copied
    case untracked
    case conflicted
    case typeChanged

    /// SF Symbol representing the change.
    public var systemImage: String {
        switch self {
        case .added, .untracked: "plus.circle"
        case .modified, .typeChanged: "pencil.circle"
        case .deleted: "minus.circle"
        case .renamed: "arrow.right.circle"
        case .copied: "doc.on.doc"
        case .conflicted: "exclamationmark.triangle"
        }
    }
}

/// A changed file, with independent staged and unstaged status.
public struct GitFileChange: Identifiable, Sendable, Hashable, Codable {
    public var id: String { path }
    public let path: String
    /// Non-nil when the file has changes in the index.
    public let stagedKind: GitChangeKind?
    /// Non-nil when the file has changes in the working tree.
    public let unstagedKind: GitChangeKind?

    public init(path: String, stagedKind: GitChangeKind?, unstagedKind: GitChangeKind?) {
        self.path = path
        self.stagedKind = stagedKind
        self.unstagedKind = unstagedKind
    }

    public var isStaged: Bool { stagedKind != nil }
    public var isConflicted: Bool { stagedKind == .conflicted || unstagedKind == .conflicted }
}

/// A snapshot of the working-tree status.
public struct GitStatus: Sendable, Hashable, Codable {
    public let branch: String?
    public let ahead: Int
    public let behind: Int
    public let changes: [GitFileChange]

    public init(branch: String?, ahead: Int, behind: Int, changes: [GitFileChange]) {
        self.branch = branch
        self.ahead = ahead
        self.behind = behind
        self.changes = changes
    }

    public var stagedChanges: [GitFileChange] { changes.filter { $0.stagedKind != nil } }
    public var unstagedChanges: [GitFileChange] { changes.filter { $0.unstagedKind != nil } }
    public var isClean: Bool { changes.isEmpty }
}

/// A stash entry.
public struct GitStash: Identifiable, Sendable, Hashable, Codable {
    public var id: Int { index }
    public let index: Int
    public let message: String
    public let branch: String?

    public init(index: Int, message: String, branch: String?) {
        self.index = index
        self.message = message
        self.branch = branch
    }
}

/// A tag pointing at a commit.
public struct GitTag: Identifiable, Sendable, Hashable, Codable {
    public var id: String { name }
    public let name: String
    public let targetSHA: String
    public let message: String?

    public init(name: String, targetSHA: String, message: String? = nil) {
        self.name = name
        self.targetSHA = targetSHA
        self.message = message
    }
}

/// A configured remote.
public struct GitRemote: Identifiable, Sendable, Hashable, Codable {
    public var id: String { name }
    public let name: String
    public let fetchURL: String
    public let pushURL: String

    public init(name: String, fetchURL: String, pushURL: String) {
        self.name = name
        self.fetchURL = fetchURL
        self.pushURL = pushURL
    }
}
