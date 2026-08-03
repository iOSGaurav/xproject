import Foundation

/// The type prefix of a [Conventional Commit](https://www.conventionalcommits.org).
public enum ConventionalCommitType: String, Sendable, Codable, CaseIterable, Identifiable {
    case feat, fix, docs, style, refactor, perf, test, build, ci, chore, revert

    public var id: String { rawValue }

    public var summary: String {
        switch self {
        case .feat: "A new feature"
        case .fix: "A bug fix"
        case .docs: "Documentation only"
        case .style: "Formatting, no code change"
        case .refactor: "Neither fixes a bug nor adds a feature"
        case .perf: "Improves performance"
        case .test: "Adding or fixing tests"
        case .build: "Build system or dependencies"
        case .ci: "CI configuration"
        case .chore: "Other changes"
        case .revert: "Reverts a previous commit"
        }
    }
}

/// A structured Conventional Commit message, used by the commit composer and
/// the AI commit generator.
public struct ConventionalCommit: Sendable, Hashable {
    public var type: ConventionalCommitType
    public var scope: String?
    public var isBreaking: Bool
    public var summary: String
    public var body: String

    public init(
        type: ConventionalCommitType = .feat,
        scope: String? = nil,
        isBreaking: Bool = false,
        summary: String = "",
        body: String = ""
    ) {
        self.type = type
        self.scope = scope
        self.isBreaking = isBreaking
        self.summary = summary
        self.body = body
    }

    /// Renders the canonical commit message, e.g. `feat(auth)!: add SSO`.
    public func formatted() -> String {
        var header = type.rawValue
        if let scope, !scope.isEmpty {
            header += "(\(scope))"
        }
        if isBreaking {
            header += "!"
        }
        header += ": \(summary)"

        let trimmedBody = body.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedBody.isEmpty ? header : "\(header)\n\n\(trimmedBody)"
    }

    /// Parses a commit message into its structured form, or `nil` if it does not
    /// follow the conventional format.
    public static func parse(_ message: String) -> ConventionalCommit? {
        let lines = message.split(separator: "\n", omittingEmptySubsequences: false)
        guard let header = lines.first.map(String.init) else { return nil }

        guard let colonIndex = header.firstIndex(of: ":") else { return nil }
        var prefix = String(header[header.startIndex..<colonIndex])
        let summary = header[header.index(after: colonIndex)...]
            .trimmingCharacters(in: .whitespaces)

        let isBreaking = prefix.hasSuffix("!")
        if isBreaking { prefix.removeLast() }

        var scope: String?
        if let open = prefix.firstIndex(of: "("), prefix.hasSuffix(")") {
            scope = String(prefix[prefix.index(after: open)..<prefix.index(before: prefix.endIndex)])
            prefix = String(prefix[prefix.startIndex..<open])
        }

        guard let type = ConventionalCommitType(rawValue: prefix) else { return nil }

        let body = lines.dropFirst()
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return ConventionalCommit(
            type: type,
            scope: scope,
            isBreaking: isBreaking,
            summary: summary,
            body: body
        )
    }
}
