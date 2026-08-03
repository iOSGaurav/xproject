import Foundation

/// A semantic-version requirement, parsed from strings like `"^1.2.0"`.
///
/// Supported forms:
/// - `"*"` — any version
/// - `"1.2.3"` — exactly that version
/// - `"^1.2.3"` — compatible with (same major, ≥ the given version)
/// - `"~1.2.3"` — approximately (same major.minor, ≥ the given version)
/// - `">=1.2.0"`, `">1.0.0"`, `"<=2.0.0"`, `"<2.0.0"` — comparators
public struct VersionRequirement: Sendable, Hashable, CustomStringConvertible {
    private enum Kind: Sendable, Hashable {
        case any
        case exact(SemanticVersion)
        case caret(SemanticVersion)
        case tilde(SemanticVersion)
        case atLeast(SemanticVersion)
        case greaterThan(SemanticVersion)
        case atMost(SemanticVersion)
        case lessThan(SemanticVersion)
    }

    private let kind: Kind
    public let description: String

    /// Parses a requirement string, returning `nil` if it is malformed.
    public init?(_ string: String) {
        let raw = string.trimmingCharacters(in: .whitespaces)
        self.description = raw

        if raw == "*" || raw.isEmpty {
            self.kind = .any
            return
        }

        func version(_ substring: some StringProtocol) -> SemanticVersion? {
            SemanticVersion(String(substring).trimmingCharacters(in: .whitespaces))
        }

        if raw.hasPrefix("^") {
            guard let v = version(raw.dropFirst()) else { return nil }
            self.kind = .caret(v)
        } else if raw.hasPrefix("~") {
            guard let v = version(raw.dropFirst()) else { return nil }
            self.kind = .tilde(v)
        } else if raw.hasPrefix(">=") {
            guard let v = version(raw.dropFirst(2)) else { return nil }
            self.kind = .atLeast(v)
        } else if raw.hasPrefix("<=") {
            guard let v = version(raw.dropFirst(2)) else { return nil }
            self.kind = .atMost(v)
        } else if raw.hasPrefix(">") {
            guard let v = version(raw.dropFirst()) else { return nil }
            self.kind = .greaterThan(v)
        } else if raw.hasPrefix("<") {
            guard let v = version(raw.dropFirst()) else { return nil }
            self.kind = .lessThan(v)
        } else if let v = version(raw) {
            self.kind = .exact(v)
        } else {
            return nil
        }
    }

    /// Whether `version` satisfies this requirement.
    public func isSatisfied(by version: SemanticVersion) -> Bool {
        switch kind {
        case .any:
            return true
        case let .exact(target):
            return version == target
        case let .caret(target):
            // Same major, and at least the target.
            return version.major == target.major && version >= target
        case let .tilde(target):
            // Same major and minor, and at least the target.
            return version.major == target.major
                && version.minor == target.minor
                && version >= target
        case let .atLeast(target):
            return version >= target
        case let .greaterThan(target):
            return version > target
        case let .atMost(target):
            return version <= target
        case let .lessThan(target):
            return version < target
        }
    }
}
