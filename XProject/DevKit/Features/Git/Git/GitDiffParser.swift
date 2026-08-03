import Foundation

/// Parses `git diff` / `git show` unified-diff output into a ``GitDiff``.
///
/// Handles multi-file diffs, added/deleted/renamed files, binary files, and
/// per-line old/new line numbering derived from the hunk headers.
enum GitDiffParser {
    static func parse(_ text: String) -> GitDiff {
        var files: [GitFileDiff] = []
        var lineID = 0

        // Accumulators for the file currently being parsed.
        var oldPath: String?
        var newPath: String?
        var isBinary = false
        var hunks: [GitHunk] = []

        // Accumulators for the hunk currently being parsed.
        var hunkHeader: String?
        var hunkLines: [GitLine] = []
        var oldLineNumber = 0
        var newLineNumber = 0

        func flushHunk() {
            if let header = hunkHeader {
                hunks.append(GitHunk(id: hunks.count, header: header, lines: hunkLines))
            }
            hunkHeader = nil
            hunkLines = []
        }

        func flushFile() {
            flushHunk()
            if oldPath != nil || newPath != nil || isBinary {
                files.append(
                    GitFileDiff(oldPath: oldPath, newPath: newPath, hunks: hunks, isBinary: isBinary)
                )
            }
            oldPath = nil
            newPath = nil
            isBinary = false
            hunks = []
        }

        for rawLine in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(rawLine)

            if line.hasPrefix("diff --git ") {
                flushFile()
                let components = line.split(separator: " ")
                if components.count >= 4 {
                    oldPath = String(components[components.count - 2].dropFirst(2))
                    newPath = String(components[components.count - 1].dropFirst(2))
                }
            } else if line.hasPrefix("--- ") {
                let path = String(line.dropFirst(4))
                oldPath = path == "/dev/null" ? nil : stripPrefix(path)
            } else if line.hasPrefix("+++ ") {
                let path = String(line.dropFirst(4))
                newPath = path == "/dev/null" ? nil : stripPrefix(path)
            } else if line.hasPrefix("rename from ") {
                oldPath = String(line.dropFirst("rename from ".count))
            } else if line.hasPrefix("rename to ") {
                newPath = String(line.dropFirst("rename to ".count))
            } else if line.hasPrefix("Binary files ") || line.hasPrefix("GIT binary patch") {
                isBinary = true
            } else if line.hasPrefix("@@") {
                flushHunk()
                hunkHeader = line
                let (oldStart, newStart) = parseHunkHeader(line)
                oldLineNumber = oldStart
                newLineNumber = newStart
            } else if hunkHeader != nil {
                if line.hasPrefix("+") {
                    hunkLines.append(GitLine(id: lineID, kind: .addition, content: String(line.dropFirst()),
                                             oldLineNumber: nil, newLineNumber: newLineNumber))
                    newLineNumber += 1
                } else if line.hasPrefix("-") {
                    hunkLines.append(GitLine(id: lineID, kind: .deletion, content: String(line.dropFirst()),
                                             oldLineNumber: oldLineNumber, newLineNumber: nil))
                    oldLineNumber += 1
                } else if line.hasPrefix("\\") {
                    // "\ No newline at end of file" — not a content line.
                    continue
                } else {
                    let content = line.hasPrefix(" ") ? String(line.dropFirst()) : line
                    hunkLines.append(GitLine(id: lineID, kind: .context, content: content,
                                             oldLineNumber: oldLineNumber, newLineNumber: newLineNumber))
                    oldLineNumber += 1
                    newLineNumber += 1
                }
                lineID += 1
            }
        }

        flushFile()
        return GitDiff(files: files)
    }

    /// Removes a leading `a/` or `b/` prefix from a diff path.
    private static func stripPrefix(_ path: String) -> String {
        if path.hasPrefix("a/") || path.hasPrefix("b/") {
            return String(path.dropFirst(2))
        }
        return path
    }

    /// Extracts the old and new starting line numbers from a hunk header such
    /// as `@@ -12,7 +14,6 @@`.
    private static func parseHunkHeader(_ header: String) -> (old: Int, new: Int) {
        var old = 0
        var new = 0
        let tokens = header.split(separator: " ")
        for token in tokens {
            if token.hasPrefix("-") {
                old = Int(token.dropFirst().split(separator: ",").first ?? "0") ?? 0
            } else if token.hasPrefix("+") {
                new = Int(token.dropFirst().split(separator: ",").first ?? "0") ?? 0
            }
        }
        return (old, new)
    }
}
