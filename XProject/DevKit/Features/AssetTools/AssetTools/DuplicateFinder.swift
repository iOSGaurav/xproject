import CryptoKit
import Foundation

/// Finds byte-identical assets by content hash.
///
/// Hashing every file would be wasteful, so candidates are first bucketed by
/// size — only files that share a size can be duplicates — and just those are
/// hashed with SHA-256. Runs on a detached task.
public enum DuplicateFinder {
    public static func find(in items: [AssetItem]) async -> [DuplicateGroup] {
        await Task.detached(priority: .userInitiated) { findSynchronously(items) }.value
    }

    private static func findSynchronously(_ items: [AssetItem]) -> [DuplicateGroup] {
        let bySize = Dictionary(grouping: items, by: \.sizeBytes)
        var byHash: [String: [AssetItem]] = [:]

        for (_, sameSize) in bySize where sameSize.count > 1 {
            for item in sameSize {
                guard let hash = sha256(path: item.path) else { continue }
                byHash[hash, default: []].append(item)
            }
        }

        return byHash
            .filter { $0.value.count > 1 }
            .map { DuplicateGroup(hash: $0.key, items: $0.value.sorted { $0.path < $1.path }) }
            .sorted { $0.reclaimableBytes > $1.reclaimableBytes }
    }

    private static func sha256(path: String) -> String? {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe) else {
            return nil
        }
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
