import Foundation

/// A strongly-typed byte quantity with human-readable formatting.
///
/// Prevents the ambiguity of raw `Int64` sizes and centralizes presentation,
/// so a DerivedData folder or an asset file reports its size consistently
/// everywhere in the UI.
public struct ByteCount: Hashable, Sendable, Comparable, Codable {
    public let bytes: Int64

    public init(bytes: Int64) {
        self.bytes = bytes
    }

    public static func < (lhs: ByteCount, rhs: ByteCount) -> Bool {
        lhs.bytes < rhs.bytes
    }

    /// A localized, file-style representation, e.g. `"1.2 MB"`.
    public var formatted: String {
        bytes.formatted(.byteCount(style: .file))
    }

    public static let zero = ByteCount(bytes: 0)

    public static func + (lhs: ByteCount, rhs: ByteCount) -> ByteCount {
        ByteCount(bytes: lhs.bytes + rhs.bytes)
    }
}
