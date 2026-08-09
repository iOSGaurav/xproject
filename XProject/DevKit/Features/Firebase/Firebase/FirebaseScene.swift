import SwiftUI

/// The Firebase feature: a static inspector for a Firebase configuration file.
public struct FirebaseScene: View {
    @State private var store = FirebaseStore()
    @State private var revealed: Set<String> = []

    public init() {}

    public var body: some View {
        Group {
            if let config = store.config {
                configView(config)
            } else {
                EmptyStateView(
                    title: "Inspect Firebase Config",
                    systemImage: "flame",
                    message: "Open a GoogleService-Info.plist or google-services.json to view its project configuration.",
                    actionTitle: "Open Config…",
                    action: store.openFile
                )
            }
        }
        .navigationTitle(store.config?.fileName ?? "Firebase")
        .toolbar {
            Button("Open Config…", systemImage: "folder", action: store.openFile)
        }
        .alert("Couldn’t Read File", isPresented: errorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    private func configView(_ config: FirebaseConfig) -> some View {
        List {
            Section {
                Label(config.platform.title, systemImage: config.platform.systemImage)
                    .foregroundStyle(Palette.secondaryText)
            }
            Section("Configuration") {
                ForEach(config.entries) { entry in
                    row(entry)
                }
            }
        }
    }

    private func row(_ entry: FirebaseConfigEntry) -> some View {
        let isHidden = entry.isMaskable && !revealed.contains(entry.key)
        return HStack(spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(entry.label)
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.secondaryText)
                Text(isHidden ? String(repeating: "•", count: min(entry.value.count, 24)) : entry.value)
                    .font(Typography.code)
                    .textSelection(.enabled)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer()
            if entry.isMaskable {
                Button {
                    toggleReveal(entry.key)
                } label: {
                    Image(systemName: isHidden ? "eye" : "eye.slash")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(Palette.secondaryText)
            }
            Button {
                store.copy(entry)
            } label: {
                Image(systemName: "doc.on.doc")
            }
            .buttonStyle(.borderless)
            .foregroundStyle(Palette.secondaryText)
            .help("Copy \(entry.label)")
        }
        .padding(.vertical, Spacing.xxSmall)
    }

    private func toggleReveal(_ key: String) {
        if revealed.contains(key) {
            revealed.remove(key)
        } else {
            revealed.insert(key)
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })
    }
}
