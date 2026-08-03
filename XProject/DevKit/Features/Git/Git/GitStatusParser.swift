import Foundation

/// Parses `git status --porcelain=v1 --branch` output into a ``GitStatus``.
enum GitStatusParser {
    static func parse(_ output: String) -> GitStatus {
        var branch: String?
        var ahead = 0
        var behind = 0
        var changes: [GitFileChange] = []

        for rawLine in output.split(separator: "\n", omittingEmptySubsequences: true) {
            let line = String(rawLine)
            if line.hasPrefix("## ") {
                (branch, ahead, behind) = parseBranchLine(String(line.dropFirst(3)))
            } else if line.count >= 3 {
                if let change = parseChangeLine(line) {
                    changes.append(change)
                }
            }
        }

        return GitStatus(branch: branch, ahead: ahead, behind: behind, changes: changes)
    }

    private static func parseBranchLine(_ line: String) -> (String?, Int, Int) {
        // e.g. "main...origin/main [ahead 1, behind 2]", "main", "HEAD (no branch)"
        var ahead = 0
        var behind = 0

        var head = line
        if let bracket = line.firstIndex(of: "[") {
            head = String(line[line.startIndex..<bracket])
            let track = line[bracket...]
            ahead = value(after: "ahead ", in: track)
            behind = value(after: "behind ", in: track)
        }

        let branchName = head
            .components(separatedBy: "...").first?
            .trimmingCharacters(in: .whitespaces)

        if let branchName, branchName.hasPrefix("No commits yet on ") {
            return (String(branchName.dropFirst("No commits yet on ".count)), ahead, behind)
        }
        if branchName == "HEAD (no branch)" || branchName?.isEmpty == true {
            return (nil, ahead, behind)
        }
        return (branchName, ahead, behind)
    }

    private static func parseChangeLine(_ line: String) -> GitFileChange? {
        let indexStatus = line[line.startIndex]
        let workingStatus = line[line.index(after: line.startIndex)]
        var path = String(line.dropFirst(3))

        // Renames/copies are formatted "orig -> new"; track the destination.
        if let arrowRange = path.range(of: " -> ") {
            path = String(path[arrowRange.upperBound...])
        }
        path = path.trimmingCharacters(in: .whitespaces)
        guard !path.isEmpty else { return nil }

        if indexStatus == "?" && workingStatus == "?" {
            return GitFileChange(path: path, stagedKind: nil, unstagedKind: .untracked)
        }
        if indexStatus == "!" && workingStatus == "!" {
            return nil // ignored
        }
        if isConflict(index: indexStatus, working: workingStatus) {
            return GitFileChange(path: path, stagedKind: .conflicted, unstagedKind: .conflicted)
        }
        return GitFileChange(
            path: path,
            stagedKind: kind(for: indexStatus),
            unstagedKind: kind(for: workingStatus)
        )
    }

    private static func isConflict(index: Character, working: Character) -> Bool {
        index == "U" || working == "U"
            || (index == "A" && working == "A")
            || (index == "D" && working == "D")
    }

    private static func kind(for code: Character) -> GitChangeKind? {
        switch code {
        case "M": .modified
        case "A": .added
        case "D": .deleted
        case "R": .renamed
        case "C": .copied
        case "T": .typeChanged
        case "U": .conflicted
        default: nil
        }
    }

    private static func value(after keyword: String, in text: Substring) -> Int {
        guard let range = text.range(of: keyword) else { return 0 }
        let digits = text[range.upperBound...].prefix { $0.isNumber }
        return Int(digits) ?? 0
    }
}
