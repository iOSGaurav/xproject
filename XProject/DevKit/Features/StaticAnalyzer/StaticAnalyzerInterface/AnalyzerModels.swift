import Foundation

/// How serious an analysis finding is. Ordered `info < warning < error`.
public enum AnalysisSeverity: String, Sendable, Codable, CaseIterable, Comparable, Identifiable {
    case info
    case warning
    case error

    public var id: String { rawValue }

    public var title: String { rawValue.capitalized }

    public var systemImage: String {
        switch self {
        case .info: "info.circle"
        case .warning: "exclamationmark.triangle"
        case .error: "xmark.octagon"
        }
    }

    private var rank: Int {
        switch self {
        case .info: 0
        case .warning: 1
        case .error: 2
        }
    }

    public static func < (lhs: AnalysisSeverity, rhs: AnalysisSeverity) -> Bool {
        lhs.rank < rhs.rank
    }
}

/// The description of an analysis rule: stable id, presentation, and severity.
public struct AnalysisRule: Identifiable, Sendable, Hashable {
    public let id: String
    public let name: String
    public let detail: String
    public let severity: AnalysisSeverity
    public let systemImage: String

    public init(id: String, name: String, detail: String, severity: AnalysisSeverity, systemImage: String) {
        self.id = id
        self.name = name
        self.detail = detail
        self.severity = severity
        self.systemImage = systemImage
    }
}

/// The catalog of rules the analyzer applies. Ids are the contract shared between
/// the engine (which emits them) and the UI (which presents them).
public enum AnalysisRuleCatalog {
    public static let largeFile = AnalysisRule(
        id: "large-file",
        name: "Large File",
        detail: "Files longer than 400 lines are hard to navigate and often do too much.",
        severity: .warning,
        systemImage: "doc.badge.ellipsis"
    )
    public static let forceUnwrap = AnalysisRule(
        id: "force-unwrap",
        name: "Force Unwrap",
        detail: "Force unwraps (!, try!, as!) crash at runtime when the value is nil or the cast fails.",
        severity: .warning,
        systemImage: "exclamationmark.triangle"
    )
    public static let emptyCatch = AnalysisRule(
        id: "empty-catch",
        name: "Empty Catch",
        detail: "An empty catch block swallows errors silently, hiding failures.",
        severity: .warning,
        systemImage: "xmark.bin"
    )
    public static let todo = AnalysisRule(
        id: "todo",
        name: "TODO / FIXME",
        detail: "An unresolved TODO, FIXME, or HACK comment.",
        severity: .info,
        systemImage: "checklist"
    )
    public static let debugPrint = AnalysisRule(
        id: "debug-print",
        name: "Debug Print",
        detail: "A leftover print() call that should be a logger or removed.",
        severity: .info,
        systemImage: "printer"
    )
    public static let longLine = AnalysisRule(
        id: "long-line",
        name: "Long Line",
        detail: "A line exceeding 120 characters.",
        severity: .info,
        systemImage: "arrow.left.and.right"
    )
    public static let deprecated = AnalysisRule(
        id: "deprecated",
        name: "Deprecated API",
        detail: "A declaration marked deprecated with @available.",
        severity: .info,
        systemImage: "clock.badge.xmark"
    )

    public static let all: [AnalysisRule] = [
        largeFile, forceUnwrap, emptyCatch, todo, debugPrint, longLine, deprecated,
    ]

    public static func rule(id: String) -> AnalysisRule? {
        all.first { $0.id == id }
    }
}

/// A single issue found in one file at one line.
public struct AnalysisFinding: Identifiable, Sendable, Hashable {
    public let id: String
    public let ruleID: String
    public let ruleName: String
    public let severity: AnalysisSeverity
    public let filePath: String
    public let relativePath: String
    public let line: Int
    public let message: String
    public let snippet: String

    public init(
        ruleID: String,
        ruleName: String,
        severity: AnalysisSeverity,
        filePath: String,
        relativePath: String,
        line: Int,
        message: String,
        snippet: String
    ) {
        id = "\(relativePath):\(line):\(ruleID)"
        self.ruleID = ruleID
        self.ruleName = ruleName
        self.severity = severity
        self.filePath = filePath
        self.relativePath = relativePath
        self.line = line
        self.message = message
        self.snippet = snippet
    }
}

/// The result of analyzing a directory tree.
public struct AnalysisReport: Sendable {
    public let rootPath: String
    public let scannedFileCount: Int
    public let findings: [AnalysisFinding]
    public let duration: TimeInterval
    public let startedAt: Date

    public init(
        rootPath: String,
        scannedFileCount: Int,
        findings: [AnalysisFinding],
        duration: TimeInterval,
        startedAt: Date = Date()
    ) {
        self.rootPath = rootPath
        self.scannedFileCount = scannedFileCount
        self.findings = findings
        self.duration = duration
        self.startedAt = startedAt
    }

    public func count(for severity: AnalysisSeverity) -> Int {
        findings.reduce(0) { $0 + ($1.severity == severity ? 1 : 0) }
    }

    public func count(forRuleID ruleID: String) -> Int {
        findings.reduce(0) { $0 + ($1.ruleID == ruleID ? 1 : 0) }
    }

    /// Findings grouped by file, files ordered by descending finding count.
    public var byFile: [(relativePath: String, findings: [AnalysisFinding])] {
        Dictionary(grouping: findings, by: \.relativePath)
            .map { (relativePath: $0.key, findings: $0.value.sorted { $0.line < $1.line }) }
            .sorted { lhs, rhs in
                lhs.findings.count != rhs.findings.count
                    ? lhs.findings.count > rhs.findings.count
                    : lhs.relativePath < rhs.relativePath
            }
    }
}
