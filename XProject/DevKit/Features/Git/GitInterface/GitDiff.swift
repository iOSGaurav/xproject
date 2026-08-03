import Foundation

/// A parsed unified diff across one or more files.
public struct GitDiff: Sendable, Hashable, Codable {
    public let files: [GitFileDiff]

    public init(files: [GitFileDiff]) {
        self.files = files
    }

    public var isEmpty: Bool { files.isEmpty }
}

/// The diff for a single file.
public struct GitFileDiff: Identifiable, Sendable, Hashable, Codable {
    public var id: String { displayPath }
    public let oldPath: String?
    public let newPath: String?
    public let hunks: [GitHunk]
    public let isBinary: Bool

    public init(oldPath: String?, newPath: String?, hunks: [GitHunk], isBinary: Bool) {
        self.oldPath = oldPath
        self.newPath = newPath
        self.hunks = hunks
        self.isBinary = isBinary
    }

    public var displayPath: String {
        newPath ?? oldPath ?? "unknown"
    }

    /// Total added and removed line counts, for a compact summary.
    public var additions: Int {
        hunks.reduce(0) { $0 + $1.lines.filter { $0.kind == .addition }.count }
    }

    public var deletions: Int {
        hunks.reduce(0) { $0 + $1.lines.filter { $0.kind == .deletion }.count }
    }
}

/// A contiguous block of changes within a file diff.
public struct GitHunk: Identifiable, Sendable, Hashable, Codable {
    public let id: Int
    public let header: String
    public let lines: [GitLine]

    public init(id: Int, header: String, lines: [GitLine]) {
        self.id = id
        self.header = header
        self.lines = lines
    }
}

/// The role of a single line within a hunk.
public enum GitLineKind: String, Sendable, Codable, Hashable {
    case context
    case addition
    case deletion
}

/// A single line of a diff, with its old/new line numbers where applicable.
public struct GitLine: Identifiable, Sendable, Hashable, Codable {
    public let id: Int
    public let kind: GitLineKind
    public let content: String
    public let oldLineNumber: Int?
    public let newLineNumber: Int?

    public init(
        id: Int,
        kind: GitLineKind,
        content: String,
        oldLineNumber: Int?,
        newLineNumber: Int?
    ) {
        self.id = id
        self.kind = kind
        self.content = content
        self.oldLineNumber = oldLineNumber
        self.newLineNumber = newLineNumber
    }
}
