import Foundation

/// A user-defined label attachable to projects, repositories, and notes.
///
/// Tags are a cross-cutting organizational primitive, so they live in the
/// shared layer rather than any one feature module.
public struct Tag: Hashable, Sendable, Codable, Identifiable {
    public let id: Identifier<Tag>
    public var name: String
    /// Optional presentation color as a hex string, e.g. `"#FF5733"`.
    public var colorHex: String?

    public init(
        id: Identifier<Tag> = .generate(),
        name: String,
        colorHex: String? = nil
    ) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
    }
}
