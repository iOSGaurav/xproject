import Observation
import SwiftUI

/// State for the DerivedData cleaner.
@MainActor
@Observable
final class DerivedDataStore {
    private(set) var entries: Loadable<[DerivedDataEntry]> = .idle
    var errorMessage: String?

    private let logger = DevKitLogger(category: .app)

    func load() async {
        entries = .loading
        entries = await .loaded(DerivedDataService.entries())
    }

    var totalSize: Int64 {
        DerivedDataService.totalSize(of: entries.value ?? [])
    }

    func trash(_ entry: DerivedDataEntry) async {
        do {
            try DerivedDataService.trash(path: entry.path)
            await load()
        } catch {
            errorMessage = "Couldn’t move “\(entry.name)” to the Trash."
            logger.error("DerivedData trash failed: \(String(describing: error))")
        }
    }
}

/// Lists DerivedData folders by size with a move-to-Trash action.
struct DerivedDataCleanerView: View {
    @State private var store = DerivedDataStore()
    @State private var pendingDelete: DerivedDataEntry?

    var body: some View {
        Group {
            switch store.entries {
            case .idle, .loading:
                ProgressView("Measuring DerivedData…").frame(maxWidth: .infinity, maxHeight: .infinity)
            case .failed:
                EmptyStateView(title: "Unavailable", systemImage: "internaldrive", message: "DerivedData could not be read.")
            case let .loaded(entries):
                if entries.isEmpty {
                    EmptyStateView(title: "DerivedData Is Empty", systemImage: "checkmark.circle", message: "There are no build caches to clean.")
                } else {
                    list(entries)
                }
            }
        }
        .navigationTitle("DerivedData")
        .toolbar {
            Button("Reload", systemImage: "arrow.clockwise") { Task { await store.load() } }
        }
        .task { if store.entries.value == nil { await store.load() } }
        .confirmationDialog(
            "Move “\(pendingDelete?.name ?? "")” to the Trash?",
            isPresented: deleteBinding,
            titleVisibility: .visible
        ) {
            Button("Move to Trash", role: .destructive) {
                if let entry = pendingDelete { Task { await store.trash(entry) } }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You can restore it from the Trash until it is emptied.")
        }
        .alert("Delete Failed", isPresented: errorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    private func list(_ entries: [DerivedDataEntry]) -> some View {
        List {
            Section {
                ForEach(entries) { entry in
                    row(entry)
                }
            } header: {
                HStack {
                    Text("\(entries.count) folders")
                    Spacer()
                    Text("Total \(formatted(store.totalSize))")
                }
            }
        }
    }

    private func row(_ entry: DerivedDataEntry) -> some View {
        HStack(spacing: Spacing.medium) {
            Image(systemName: "shippingbox")
                .foregroundStyle(Palette.secondaryText)
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(entry.name).lineLimit(1).truncationMode(.middle)
                Text("Modified \(entry.modifiedAt, format: .relative(presentation: .named))")
                    .font(Typography.caption)
                    .foregroundStyle(Palette.tertiaryText)
            }
            Spacer()
            Text(formatted(entry.sizeBytes))
                .font(Typography.callout.monospacedDigit())
                .foregroundStyle(Palette.secondaryText)
            Button(role: .destructive) {
                pendingDelete = entry
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, Spacing.xxSmall)
    }

    private func formatted(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    private var deleteBinding: Binding<Bool> {
        Binding(
            get: { pendingDelete != nil },
            set: { if !$0 { pendingDelete = nil } }
        )
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )
    }
}
