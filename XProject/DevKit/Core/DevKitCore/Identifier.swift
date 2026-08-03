import Foundation

/// A type-safe, phantom-typed identifier.
///
/// Tagging the identifier by its owning type makes it a compile-time error to
/// pass, say, a `Identifier<Project>` where a `Identifier<Repository>` is
/// expected — a class of bug that stringly-typed IDs allow silently.
///
/// ```swift
/// struct Project: Identifiable { let id: Identifier<Project> }
/// ```
public struct Identifier<Tag>: RawRepresentable, Hashable, Sendable,
    CustomStringConvertible, ExpressibleByStringLiteral {

    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    public init(stringLiteral value: String) {
        self.rawValue = value
    }

    public var description: String { rawValue }
}

public extension Identifier {
    /// Generates a fresh, globally-unique identifier.
    static func generate() -> Identifier {
        Identifier(UUID().uuidString)
    }
}

// Encode/decode transparently as the raw string rather than a keyed container,
// keeping persisted and serialized representations compact and human-readable.
extension Identifier: Codable {
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.rawValue = try container.decode(String.self)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}
