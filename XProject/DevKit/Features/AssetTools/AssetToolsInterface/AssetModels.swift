import Foundation

/// An image asset discovered on disk.
public struct AssetItem: Identifiable, Sendable, Hashable {
    public let path: String
    public let name: String
    public let fileExtension: String
    public let sizeBytes: Int64
    public let width: Int
    public let height: Int
    public let modifiedAt: Date

    public var id: String { path }

    public var dimensionsText: String {
        width > 0 && height > 0 ? "\(width) × \(height)" : "—"
    }

    public init(
        path: String,
        name: String,
        fileExtension: String,
        sizeBytes: Int64,
        width: Int,
        height: Int,
        modifiedAt: Date
    ) {
        self.path = path
        self.name = name
        self.fileExtension = fileExtension
        self.sizeBytes = sizeBytes
        self.width = width
        self.height = height
        self.modifiedAt = modifiedAt
    }
}

/// A set of byte-identical assets, keyed by their content hash.
public struct DuplicateGroup: Identifiable, Sendable, Hashable {
    public let hash: String
    public let items: [AssetItem]

    public var id: String { hash }

    /// Bytes that could be reclaimed by keeping a single copy.
    public var reclaimableBytes: Int64 {
        guard let size = items.first?.sizeBytes, items.count > 1 else { return 0 }
        return size * Int64(items.count - 1)
    }

    public init(hash: String, items: [AssetItem]) {
        self.hash = hash
        self.items = items
    }
}

/// How the asset grid is ordered.
public enum AssetSort: String, Sendable, CaseIterable, Identifiable {
    case size
    case name
    case dimensions

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .size: "Size"
        case .name: "Name"
        case .dimensions: "Dimensions"
        }
    }
}
