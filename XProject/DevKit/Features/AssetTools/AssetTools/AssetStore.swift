import AppKit
import Foundation
import Observation

/// The observable state and behavior of the Asset Tools section.
@MainActor
@Observable
public final class AssetStore {
    public private(set) var rootPath: String?
    public private(set) var folderName: String?
    public private(set) var items: Loadable<[AssetItem]> = .idle
    public private(set) var duplicates: [DuplicateGroup] = []
    public var sort: AssetSort = .size

    private let logger = DevKitLogger(category: .app)

    public init() {}

    // MARK: Folder

    public func openFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Scan"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        rootPath = url.path
        folderName = url.lastPathComponent
        Task { await scan() }
    }

    public func rescan() async {
        await scan()
    }

    private func scan() async {
        guard let rootPath else { return }
        items = .loading
        duplicates = []
        let found = await AssetScanner.scan(root: rootPath)
        items = .loaded(found)
        duplicates = await DuplicateFinder.find(in: found)
        logger.info("Scanned \(found.count) assets, \(duplicates.count) duplicate groups.")
    }

    // MARK: Derived

    public var sortedItems: [AssetItem] {
        guard let items = items.value else { return [] }
        switch sort {
        case .size:
            return items.sorted { $0.sizeBytes > $1.sizeBytes }
        case .name:
            return items.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        case .dimensions:
            return items.sorted { ($0.width * $0.height) > ($1.width * $1.height) }
        }
    }

    public var totalSize: Int64 {
        (items.value ?? []).reduce(0) { $0 + $1.sizeBytes }
    }

    public var reclaimableBytes: Int64 {
        duplicates.reduce(0) { $0 + $1.reclaimableBytes }
    }

    public func reveal(path: String) {
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
    }
}
