import SwiftUI

/// The REST API Client: a request history sidebar beside a request editor and
/// response viewer.
public struct APIClientScene: View {
    @State private var store = APIClientStore()

    public init() {}

    public var body: some View {
        NavigationSplitView {
            historySidebar
                .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 340)
        } detail: {
            VSplitView {
                APIRequestEditorView(store: store)
                    .frame(minHeight: 220)
                APIResponseView(state: store.response)
                    .frame(minHeight: 220)
            }
            .navigationTitle("API Client")
        }
    }

    private var historySidebar: some View {
        List {
            if store.history.isEmpty {
                Section {
                    Text("Sent requests appear here.")
                        .foregroundStyle(Palette.secondaryText)
                }
            } else {
                Section("History") {
                    ForEach(store.history) { entry in
                        Button {
                            store.loadFromHistory(entry)
                        } label: {
                            historyRow(entry)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .navigationTitle("Requests")
        .toolbar {
            if !store.history.isEmpty {
                Button("Clear", systemImage: "trash", action: store.clearHistory)
            }
        }
    }

    private func historyRow(_ entry: APIHistoryEntry) -> some View {
        HStack(spacing: Spacing.small) {
            Text(entry.method.rawValue)
                .font(Typography.codeSmall.weight(.semibold))
                .foregroundStyle(Palette.accent)
                .frame(width: 48, alignment: .leading)
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(entry.url)
                    .font(Typography.footnote)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(entry.statusCode == 0 ? "Failed" : "Status \(entry.statusCode)")
                    .font(Typography.caption)
                    .foregroundStyle(entry.statusCode == 0 ? Palette.danger : Palette.tertiaryText)
            }
        }
        .contentShape(Rectangle())
    }
}
