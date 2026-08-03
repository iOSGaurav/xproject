import Foundation

/// The production ``GitServiceProtocol``, backed by the `git` command-line tool.
///
/// Each operation shells out via ``GitProcessRunner`` and parses the porcelain
/// output into the interface's value types. Field separators (`US`/`RS` control
/// characters) are used in `--format` strings for unambiguous parsing.
public actor GitCLIService: GitServiceProtocol {
    private let logger = DevKitLogger(category: .git)
    private let isoFormatter: ISO8601DateFormatter

    /// Unit separator, delimiting fields within a record.
    private static let fieldSeparator = "\u{1f}"
    /// Record separator, delimiting records (e.g. commits).
    private static let recordSeparator = "\u{1e}"

    public init() {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        self.isoFormatter = formatter
    }

    // MARK: - Command helpers

    @discardableResult
    private func git(_ arguments: [String], at path: String) async throws -> String {
        try await GitProcessRunner.run(["-C", path] + arguments)
    }

    // MARK: - Repository

    public func isRepository(at path: String) async -> Bool {
        do {
            let output = try await git(["rev-parse", "--is-inside-work-tree"], at: path)
            return output.trimmingCharacters(in: .whitespacesAndNewlines) == "true"
        } catch {
            return false
        }
    }

    public func currentBranch(at path: String) async throws -> String? {
        let branch = try await git(["rev-parse", "--abbrev-ref", "HEAD"], at: path)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return branch == "HEAD" ? nil : branch
    }

    public func clone(url: String, into destination: String) async throws {
        _ = try await GitProcessRunner.run(["clone", url, destination])
    }

    // MARK: - Status & diff

    public func status(at path: String) async throws -> GitStatus {
        let output = try await git(["status", "--porcelain=v1", "--branch"], at: path)
        return GitStatusParser.parse(output)
    }

    public func diffUnstaged(at path: String) async throws -> GitDiff {
        GitDiffParser.parse(try await git(["diff"], at: path))
    }

    public func diffStaged(at path: String) async throws -> GitDiff {
        GitDiffParser.parse(try await git(["diff", "--cached"], at: path))
    }

    public func diff(commitSHA: String, at path: String) async throws -> GitDiff {
        GitDiffParser.parse(try await git(["show", "--format=", "--patch", commitSHA], at: path))
    }

    // MARK: - Staging & commit

    public func stage(paths: [String], at path: String) async throws {
        try await git(["add", "--"] + paths, at: path)
    }

    public func unstage(paths: [String], at path: String) async throws {
        try await git(["restore", "--staged", "--"] + paths, at: path)
    }

    public func stageAll(at path: String) async throws {
        try await git(["add", "-A"], at: path)
    }

    public func discard(paths: [String], at path: String) async throws {
        try await git(["restore", "--"] + paths, at: path)
    }

    public func commit(message: String, at path: String) async throws {
        try await git(["commit", "-m", message], at: path)
    }

    // MARK: - History

    public func log(maxCount: Int, at path: String) async throws -> [GitCommit] {
        let format = [
            "%H", "%h", "%s", "%b", "%an", "%ae", "%aI", "%P",
        ].joined(separator: Self.fieldSeparator) + Self.recordSeparator

        let output = try await git(
            ["log", "-n", "\(maxCount)", "--pretty=format:\(format)"],
            at: path
        )

        return output
            .components(separatedBy: Self.recordSeparator)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .compactMap { record in
                let fields = record.components(separatedBy: Self.fieldSeparator)
                guard fields.count >= 8 else { return nil }
                let parents = fields[7]
                    .split(separator: " ")
                    .map(String.init)
                return GitCommit(
                    sha: fields[0],
                    shortSHA: fields[1],
                    summary: fields[2],
                    body: fields[3].trimmingCharacters(in: .whitespacesAndNewlines),
                    authorName: fields[4],
                    authorEmail: fields[5],
                    date: isoFormatter.date(from: fields[6]) ?? Date(timeIntervalSince1970: 0),
                    parentSHAs: parents
                )
            }
    }

    // MARK: - Branches

    public func branches(at path: String) async throws -> [GitBranch] {
        let format = [
            "%(HEAD)", "%(refname)", "%(refname:short)", "%(upstream:short)", "%(upstream:track)",
        ].joined(separator: Self.fieldSeparator)

        let output = try await git(
            ["for-each-ref", "--format=\(format)", "refs/heads", "refs/remotes"],
            at: path
        )

        return output
            .split(separator: "\n")
            .compactMap { line in
                let fields = line.components(separatedBy: Self.fieldSeparator)
                guard fields.count >= 5 else { return nil }
                let refnameFull = fields[1]
                let shortName = fields[2]
                if shortName.hasSuffix("/HEAD") { return nil }

                let (ahead, behind) = Self.parseTrack(fields[4])
                return GitBranch(
                    name: shortName,
                    isCurrent: fields[0] == "*",
                    isRemote: refnameFull.hasPrefix("refs/remotes/"),
                    upstream: fields[3].isEmpty ? nil : fields[3],
                    ahead: ahead,
                    behind: behind
                )
            }
    }

    public func checkout(branch: String, at path: String) async throws {
        try await git(["checkout", branch], at: path)
    }

    public func createBranch(name: String, checkout: Bool, at path: String) async throws {
        try await git(checkout ? ["checkout", "-b", name] : ["branch", name], at: path)
    }

    public func deleteBranch(name: String, force: Bool, at path: String) async throws {
        try await git(["branch", force ? "-D" : "-d", name], at: path)
    }

    public func merge(branch: String, at path: String) async throws {
        try await git(["merge", branch], at: path)
    }

    // MARK: - Stash

    public func stashes(at path: String) async throws -> [GitStash] {
        let format = ["%gd", "%gs"].joined(separator: Self.fieldSeparator)
        let output = try await git(["stash", "list", "--format=\(format)"], at: path)

        return output
            .split(separator: "\n")
            .compactMap { line in
                let fields = line.components(separatedBy: Self.fieldSeparator)
                guard fields.count >= 2, let index = Self.stashIndex(fields[0]) else { return nil }
                return GitStash(
                    index: index,
                    message: fields[1],
                    branch: Self.stashBranch(fields[1])
                )
            }
    }

    public func stashPush(message: String?, at path: String) async throws {
        if let message, !message.isEmpty {
            try await git(["stash", "push", "-m", message], at: path)
        } else {
            try await git(["stash", "push"], at: path)
        }
    }

    public func stashApply(index: Int, pop: Bool, at path: String) async throws {
        try await git(["stash", pop ? "pop" : "apply", "stash@{\(index)}"], at: path)
    }

    public func stashDrop(index: Int, at path: String) async throws {
        try await git(["stash", "drop", "stash@{\(index)}"], at: path)
    }

    // MARK: - Tags

    public func tags(at path: String) async throws -> [GitTag] {
        let format = [
            "%(refname:short)", "%(objectname)", "%(contents:subject)",
        ].joined(separator: Self.fieldSeparator)

        let output = try await git(["for-each-ref", "--format=\(format)", "refs/tags"], at: path)

        return output
            .split(separator: "\n")
            .compactMap { line in
                let fields = line.components(separatedBy: Self.fieldSeparator)
                guard fields.count >= 2 else { return nil }
                let message = fields.count >= 3 ? fields[2] : ""
                return GitTag(
                    name: fields[0],
                    targetSHA: fields[1],
                    message: message.isEmpty ? nil : message
                )
            }
    }

    public func createTag(name: String, message: String?, at path: String) async throws {
        if let message, !message.isEmpty {
            try await git(["tag", "-a", name, "-m", message], at: path)
        } else {
            try await git(["tag", name], at: path)
        }
    }

    public func deleteTag(name: String, at path: String) async throws {
        try await git(["tag", "-d", name], at: path)
    }

    // MARK: - Remotes & sync

    public func remotes(at path: String) async throws -> [GitRemote] {
        let output = try await git(["remote", "-v"], at: path)
        var fetchURLs: [String: String] = [:]
        var pushURLs: [String: String] = [:]

        for line in output.split(separator: "\n") {
            let parts = line.split(whereSeparator: { $0 == "\t" || $0 == " " }).map(String.init)
            guard parts.count >= 3 else { continue }
            let name = parts[0]
            let url = parts[1]
            if parts[2].contains("fetch") { fetchURLs[name] = url }
            if parts[2].contains("push") { pushURLs[name] = url }
        }

        return Set(fetchURLs.keys).union(pushURLs.keys).sorted().map { name in
            GitRemote(
                name: name,
                fetchURL: fetchURLs[name] ?? "",
                pushURL: pushURLs[name] ?? fetchURLs[name] ?? ""
            )
        }
    }

    public func fetch(at path: String) async throws {
        try await git(["fetch", "--all", "--prune"], at: path)
    }

    public func pull(at path: String) async throws {
        try await git(["pull"], at: path)
    }

    public func push(at path: String) async throws {
        try await git(["push"], at: path)
    }

    // MARK: - History rewriting

    public func cherryPick(sha: String, at path: String) async throws {
        try await git(["cherry-pick", sha], at: path)
    }

    public func revert(sha: String, at path: String) async throws {
        try await git(["revert", "--no-edit", sha], at: path)
    }

    // MARK: - Parsing helpers

    private static func parseTrack(_ track: String) -> (ahead: Int, behind: Int) {
        func value(after keyword: String) -> Int {
            guard let range = track.range(of: keyword) else { return 0 }
            let digits = track[range.upperBound...].prefix { $0.isNumber }
            return Int(digits) ?? 0
        }
        return (value(after: "ahead "), value(after: "behind "))
    }

    private static func stashIndex(_ gd: String) -> Int? {
        guard let open = gd.firstIndex(of: "{"), let close = gd.firstIndex(of: "}") else { return nil }
        return Int(gd[gd.index(after: open)..<close])
    }

    private static func stashBranch(_ subject: String) -> String? {
        // Subjects look like "WIP on main: 1234abc message" or "On main: ...".
        guard let onRange = subject.range(of: " on ") ?? subject.range(of: "On ") else { return nil }
        let afterOn = subject[onRange.upperBound...]
        guard let colon = afterOn.firstIndex(of: ":") else { return nil }
        let branch = afterOn[afterOn.startIndex..<colon].trimmingCharacters(in: .whitespaces)
        return branch.isEmpty ? nil : branch
    }
}
