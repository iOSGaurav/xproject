import Foundation

/// A [Semantic Versioning 2.0](https://semver.org) version.
///
/// Used across the app wherever ordered versioning matters — plugin manifests,
/// release management, and dependency resolution. Ordering follows the spec:
/// numeric precedence on the core triple, and a pre-release version has lower
/// precedence than its associated normal version.
public struct SemanticVersion: Hashable, Sendable, Comparable, Codable,
    CustomStringConvertible, LosslessStringConvertible {

    public let major: Int
    public let minor: Int
    public let patch: Int
    public let prerelease: String?

    public init(major: Int, minor: Int, patch: Int, prerelease: String? = nil) {
        self.major = major
        self.minor = minor
        self.patch = patch
        self.prerelease = prerelease
    }

    /// Parses a string such as `"1.2.3"` or `"1.2.3-beta.1"`. Returns `nil` for
    /// malformed input.
    public init?(_ description: String) {
        let parts = description.split(separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
        let core = parts[0].split(separator: ".", omittingEmptySubsequences: false)
        guard core.count == 3,
              let major = Int(core[0]),
              let minor = Int(core[1]),
              let patch = Int(core[2]) else {
            return nil
        }
        self.major = major
        self.minor = minor
        self.patch = patch
        self.prerelease = parts.count > 1 ? String(parts[1]) : nil
    }

    public var description: String {
        let core = "\(major).\(minor).\(patch)"
        return prerelease.map { "\(core)-\($0)" } ?? core
    }

    public static func < (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        if lhs.major != rhs.major { return lhs.major < rhs.major }
        if lhs.minor != rhs.minor { return lhs.minor < rhs.minor }
        if lhs.patch != rhs.patch { return lhs.patch < rhs.patch }

        switch (lhs.prerelease, rhs.prerelease) {
        case (nil, nil): return false
        case (nil, .some): return false   // 1.0.0 > 1.0.0-rc
        case (.some, nil): return true    // 1.0.0-rc < 1.0.0
        case let (.some(lhsPre), .some(rhsPre)): return lhsPre < rhsPre
        }
    }
}
