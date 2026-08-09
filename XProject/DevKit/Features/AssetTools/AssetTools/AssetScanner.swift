import AppKit
import Foundation
import ImageIO

/// Scans a directory for image assets and produces thumbnails.
///
/// Dimensions are read from image metadata via ImageIO (no full decode), and
/// scanning is bounded and prunes heavy directories. All filesystem work runs on
/// a detached task; thumbnails are returned as PNG `Data` so no non-`Sendable`
/// image object crosses a concurrency boundary.
public enum AssetScanner {
    private static let maxFiles = 20000
    private static let imageExtensions: Set<String> = [
        "png", "jpg", "jpeg", "gif", "heic", "heif", "tiff", "tif",
        "bmp", "webp", "pdf", "svg", "icns", "ico",
    ]
    private static let prunedDirectories: Set<String> = [
        ".git", "node_modules", ".build", "build", "DerivedData", "Pods", "vendor",
    ]

    public static func scan(root: String) async -> [AssetItem] {
        await Task.detached(priority: .userInitiated) { scanSynchronously(root: root) }.value
    }

    private static func scanSynchronously(root: String) -> [AssetItem] {
        let rootURL = URL(fileURLWithPath: root, isDirectory: true)
        let fileManager = FileManager.default
        let keys: [URLResourceKey] = [.isDirectoryKey, .fileSizeKey, .nameKey, .contentModificationDateKey]

        guard let enumerator = fileManager.enumerator(
            at: rootURL,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles]
        ) else { return [] }

        var items: [AssetItem] = []
        var visited = 0

        while let url = enumerator.nextObject() as? URL {
            guard visited < maxFiles else { break }
            visited += 1
            let values = try? url.resourceValues(forKeys: Set(keys))

            if values?.isDirectory == true {
                if let name = values?.name, prunedDirectories.contains(name) {
                    enumerator.skipDescendants()
                }
                continue
            }

            let ext = url.pathExtension.lowercased()
            guard imageExtensions.contains(ext) else { continue }

            let (width, height) = dimensions(of: url)
            items.append(AssetItem(
                path: url.path,
                name: url.lastPathComponent,
                fileExtension: ext,
                sizeBytes: Int64(values?.fileSize ?? 0),
                width: width,
                height: height,
                modifiedAt: values?.contentModificationDate ?? .distantPast
            ))
        }
        return items
    }

    private static func dimensions(of url: URL) -> (Int, Int) {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        else { return (0, 0) }
        let width = properties[kCGImagePropertyPixelWidth] as? Int ?? 0
        let height = properties[kCGImagePropertyPixelHeight] as? Int ?? 0
        return (width, height)
    }

    /// Generates a downscaled PNG thumbnail for `path`, sized to `maxPixel`.
    public static func thumbnailData(path: String, maxPixel: Int) -> Data? {
        let url = URL(fileURLWithPath: path)
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
            kCGImageSourceCreateThumbnailWithTransform: true,
        ]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { return nil }
        return NSBitmapImageRep(cgImage: thumbnail).representation(using: .png, properties: [:])
    }
}
