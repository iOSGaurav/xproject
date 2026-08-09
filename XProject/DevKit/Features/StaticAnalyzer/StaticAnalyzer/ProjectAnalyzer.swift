import Foundation

/// A heuristic, line-based static analyzer for Swift source trees.
///
/// It walks a directory (bounded, pruning heavy folders), reads each `.swift`
/// file, and applies a set of regex and length rules to surface common smells.
/// It is deliberately not an AST analyzer — no external toolchain dependency —
/// which keeps it fast and self-contained at the cost of some heuristic
/// imprecision. Runs off the main actor via a detached task in the store.
public enum ProjectAnalyzer {
    private static let maxFiles = 8000
    private static let maxFileBytes = 1_000_000
    private static let largeFileThreshold = 400
    private static let longLineThreshold = 120

    private static let prunedDirectories: Set<String> = [
        ".git", "node_modules", ".build", "build", "dist", "DerivedData",
        "Pods", ".swiftpm", "vendor", "Carthage", ".venv",
    ]

    /// Regexes compiled once per run and passed through the file scan.
    private struct Rules {
        // A char, ')' or ']' immediately followed by '!' that isn't '!=' —
        // catches `foo!`, `bar()!`, `arr[0]!`, `try!`, `as!`.
        let forceUnwrap = #/[A-Za-z0-9_)\]]!(?!=)/#
        let emptyCatch = #/catch\s*(where[^{]+)?\{\s*\}/#
        let todo = #/\/\/\s*(TODO|FIXME|HACK)\b/#
        let debugPrint = #/\bprint\s*\(/#
        let deprecated = #/@available\([^)]*deprecated/#
    }

    public static func analyze(rootPath: String) -> AnalysisReport {
        let start = Date()
        let root = URL(fileURLWithPath: rootPath, isDirectory: true)
        let rules = Rules()
        let fileManager = FileManager.default

        var findings: [AnalysisFinding] = []
        var scanned = 0

        let enumerator = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey, .nameKey],
            options: [.skipsHiddenFiles]
        )

        while let url = enumerator?.nextObject() as? URL {
            guard scanned < maxFiles else { break }
            let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey, .nameKey])

            if values?.isDirectory == true {
                if let name = values?.name, prunedDirectories.contains(name) {
                    enumerator?.skipDescendants()
                }
                continue
            }

            guard url.pathExtension == "swift" else { continue }
            guard (values?.fileSize ?? 0) <= maxFileBytes else { continue }
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { continue }

            scanned += 1
            findings.append(contentsOf: scan(text: text, url: url, root: root, rules: rules))
        }

        return AnalysisReport(
            rootPath: rootPath,
            scannedFileCount: scanned,
            findings: findings,
            duration: Date().timeIntervalSince(start),
            startedAt: start
        )
    }

    private static func scan(text: String, url: URL, root: URL, rules: Rules) -> [AnalysisFinding] {
        let relativePath = relative(url, to: root)
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        var findings: [AnalysisFinding] = []

        func add(_ rule: AnalysisRule, line: Int, message: String, snippet: String) {
            findings.append(AnalysisFinding(
                ruleID: rule.id,
                ruleName: rule.name,
                severity: rule.severity,
                filePath: url.path,
                relativePath: relativePath,
                line: line,
                message: message,
                snippet: String(snippet.prefix(160))
            ))
        }

        if lines.count > largeFileThreshold {
            add(AnalysisRuleCatalog.largeFile, line: 1,
                message: "File is \(lines.count) lines (threshold \(largeFileThreshold)).",
                snippet: url.lastPathComponent)
        }

        for (index, rawLine) in lines.enumerated() {
            let lineNumber = index + 1
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            let isComment = trimmed.hasPrefix("//")

            if rawLine.count > longLineThreshold {
                add(AnalysisRuleCatalog.longLine, line: lineNumber,
                    message: "Line is \(rawLine.count) characters.", snippet: trimmed)
            }

            if rawLine.contains(rules.todo) {
                add(AnalysisRuleCatalog.todo, line: lineNumber,
                    message: "Unresolved TODO/FIXME/HACK.", snippet: trimmed)
            }

            // Rules below are code, not comments; skip comment-only lines.
            guard !isComment else { continue }

            if rawLine.contains(rules.forceUnwrap) {
                add(AnalysisRuleCatalog.forceUnwrap, line: lineNumber,
                    message: "Possible force unwrap or force operation.", snippet: trimmed)
            }
            if rawLine.contains(rules.emptyCatch) {
                add(AnalysisRuleCatalog.emptyCatch, line: lineNumber,
                    message: "Empty catch block swallows the error.", snippet: trimmed)
            }
            if rawLine.contains(rules.debugPrint) {
                add(AnalysisRuleCatalog.debugPrint, line: lineNumber,
                    message: "Leftover print() call.", snippet: trimmed)
            }
            if rawLine.contains(rules.deprecated) {
                add(AnalysisRuleCatalog.deprecated, line: lineNumber,
                    message: "Declaration marked deprecated.", snippet: trimmed)
            }
        }

        return findings
    }

    private static func relative(_ url: URL, to root: URL) -> String {
        let path = url.path
        let rootPath = root.path
        if path.hasPrefix(rootPath) {
            let trimmed = String(path.dropFirst(rootPath.count))
            return trimmed.hasPrefix("/") ? String(trimmed.dropFirst()) : trimmed
        }
        return url.lastPathComponent
    }
}
