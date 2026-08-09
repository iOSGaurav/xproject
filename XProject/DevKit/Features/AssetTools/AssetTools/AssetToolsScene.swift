import SwiftUI

/// The Asset Tools feature: browse image assets and find duplicates.
public struct AssetToolsScene: View {
    @State private var store = AssetStore()
    @State private var tab: AssetTab = .all

    private enum AssetTab: String, CaseIterable, Identifiable {
        case all = "All Assets"
        case duplicates = "Duplicates"
        var id: String { rawValue }
    }

    public init() {}

    public var body: some View {
        Group {
            if store.rootPath == nil {
                EmptyStateView(
                    title: "Inspect Assets",
                    systemImage: "photo.stack",
                    message: "Open a folder to browse its images, see their sizes and dimensions, and find duplicates.",
                    actionTitle: "Open Folder…",
                    action: store.openFolder
                )
            } else {
                content
            }
        }
        .navigationTitle(store.folderName ?? "Assets")
        .toolbar { toolbarContent }
    }

    @ViewBuilder
    private var content: some View {
        switch store.items {
        case .idle, .loading:
            ProgressView("Scanning assets…").frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            EmptyStateView(title: "Scan Failed", systemImage: "photo.badge.exclamationmark", message: "The folder could not be scanned.")
        case let .loaded(items):
            VStack(spacing: 0) {
                summaryBar(items)
                Divider()
                Picker("View", selection: $tab) {
                    ForEach(AssetTab.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding(Spacing.small)
                Divider()
                switch tab {
                case .all: assetsGrid
                case .duplicates: duplicatesList
                }
            }
        }
    }

    private func summaryBar(_ items: [AssetItem]) -> some View {
        HStack(spacing: Spacing.xLarge) {
            stat("\(items.count)", "assets")
            stat(byteString(store.totalSize), "total")
            stat("\(store.duplicates.count)", "duplicate sets")
            if store.reclaimableBytes > 0 {
                stat(byteString(store.reclaimableBytes), "reclaimable", tint: Palette.warning)
            }
            Spacer()
        }
        .padding(Spacing.large)
    }

    private var assetsGrid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 132), spacing: Spacing.medium)], spacing: Spacing.medium) {
                ForEach(store.sortedItems) { item in
                    assetCard(item)
                }
            }
            .padding(Spacing.large)
        }
    }

    private func assetCard(_ item: AssetItem) -> some View {
        Button {
            store.reveal(path: item.path)
        } label: {
            VStack(spacing: Spacing.xSmall) {
                AssetThumbnail(path: item.path, size: 100)
                Text(item.name)
                    .font(Typography.caption)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text("\(item.dimensionsText) · \(byteString(item.sizeBytes))")
                    .font(.system(size: 9))
                    .foregroundStyle(Palette.tertiaryText)
            }
            .frame(width: 120)
            .padding(Spacing.small)
            .background(Palette.contentBackground.opacity(0.4), in: .rect(cornerRadius: Radius.medium))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(item.path)
    }

    @ViewBuilder
    private var duplicatesList: some View {
        if store.duplicates.isEmpty {
            EmptyStateView(title: "No Duplicates", systemImage: "checkmark.seal", message: "No byte-identical assets were found.")
        } else {
            List {
                ForEach(store.duplicates) { group in
                    Section {
                        ForEach(group.items) { item in
                            Button {
                                store.reveal(path: item.path)
                            } label: {
                                HStack(spacing: Spacing.small) {
                                    AssetThumbnail(path: item.path, size: 40)
                                    Text(item.path)
                                        .font(Typography.footnote)
                                        .lineLimit(1)
                                        .truncationMode(.head)
                                    Spacer()
                                    Image(systemName: "arrow.up.forward.app").foregroundStyle(Palette.tertiaryText)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    } header: {
                        HStack {
                            Text("\(group.items.count) copies")
                            Spacer()
                            Text("\(byteString(group.reclaimableBytes)) reclaimable")
                                .foregroundStyle(Palette.warning)
                        }
                    }
                }
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button("Open Folder…", systemImage: "folder", action: store.openFolder)
            if store.items.value != nil {
                Button("Re-scan", systemImage: "arrow.clockwise") { Task { await store.rescan() } }
                Picker("Sort", selection: $store.sort) {
                    ForEach(AssetSort.allCases) { Text($0.title).tag($0) }
                }
            }
        }
    }

    private func stat(_ value: String, _ label: String, tint: Color = Palette.primaryText) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(value).font(.system(.title3, design: .rounded).weight(.semibold)).foregroundStyle(tint)
            Text(label).font(Typography.caption).foregroundStyle(Palette.secondaryText)
        }
    }

    private func byteString(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}
