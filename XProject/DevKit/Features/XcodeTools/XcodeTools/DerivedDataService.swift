import Foundation

/// Lists and clears Xcode's DerivedData build caches.
///
/// Deletions move the folder to the Trash (recoverable) rather than destroying
/// it, since a mistaken removal there is merely an inconvenience, not data loss.
public enum DerivedDataService {
    /// The standard DerivedData location.
    public static var derivedDataURL: URL {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return home.appendingPathComponent("Library/Developer/Xcode/DerivedData", isDirectory: true)
    }

    /// The immediate subdirectories of DerivedData with their sizes on disk.
    public static func entries() async -> [DerivedDataEntry] {
        let root = derivedDataURL
        return await Task.detached(priority: .userInitiated) {
            let fileManager = FileManager.default
            guard let contents = try? fileManager.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: [.isDirectoryKey, .contentModificationDateKey],
                options: [.skipsHiddenFiles]
            ) else { return [] }

            return contents.compactMap { url -> DerivedDataEntry? in
                let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .contentModificationDateKey])
                guard values?.isDirectory == true else { return nil }
                return DerivedDataEntry(
                    path: url.path,
                    name: url.lastPathComponent,
                    sizeBytes: directorySize(url),
                    modifiedAt: values?.contentModificationDate ?? .distantPast
                )
            }
            .sorted { $0.sizeBytes > $1.sizeBytes }
        }.value
    }

    /// The total size of all listed entries.
    public static func totalSize(of entries: [DerivedDataEntry]) -> Int64 {
        entries.reduce(0) { $0 + $1.sizeBytes }
    }

    /// Moves a DerivedData entry to the Trash.
    public static func trash(path: String) throws {
        try FileManager.default.trashItem(at: URL(fileURLWithPath: path), resultingItemURL: nil)
    }

    private static func directorySize(_ url: URL) -> Int64 {
        let fileManager = FileManager.default
        guard let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: [.totalFileAllocatedSizeKey, .fileAllocatedSizeKey]
        ) else { return 0 }

        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            let values = try? fileURL.resourceValues(
                forKeys: [.totalFileAllocatedSizeKey, .fileAllocatedSizeKey]
            )
            total += Int64(values?.totalFileAllocatedSize ?? values?.fileAllocatedSize ?? 0)
        }
        return total
    }
}
