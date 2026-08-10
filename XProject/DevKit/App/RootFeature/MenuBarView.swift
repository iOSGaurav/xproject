import SwiftUI

/// The menu-bar label: a server icon badged when the mock server is running.
struct MenuBarLabel: View {
    let isRunning: Bool

    var body: some View {
        Image(systemName: "server.rack")
            .overlay(alignment: .topTrailing) {
                if isRunning {
                    Circle().fill(.green).frame(width: 6, height: 6).offset(x: 2, y: -2)
                }
            }
    }
}

/// The menu-bar panel: mock server status and quick controls.
struct MenuBarView: View {
    @Bindable var store: MockEndpointStore
    let onOpen: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            HStack(spacing: Spacing.small) {
                Image(systemName: "server.rack")
                Text("Mock Server").font(Typography.headline)
                Spacer()
                statusBadge
            }

            if store.isRunning {
                urlRow(store.baseURL, label: "Local")
                if let lan = store.lanBaseURL { urlRow(lan, label: "Network") }
            }

            HStack(spacing: Spacing.large) {
                Label("\(store.endpoints.count)", systemImage: "list.bullet")
                Label("\(store.requestLog.count)", systemImage: "arrow.down.circle")
            }
            .font(Typography.footnote)
            .foregroundStyle(Palette.secondaryText)

            HStack {
                Button {
                    store.toggle()
                } label: {
                    Label(store.isRunning ? "Stop" : "Start", systemImage: store.isRunning ? "stop.fill" : "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(store.isRunning ? Palette.danger : Palette.accent)
            }

            Divider()

            Button("Open DevKit", systemImage: "arrow.up.forward.app", action: onOpen)
            Button("Quit DevKit", systemImage: "power") { NSApplication.shared.terminate(nil) }
        }
        .buttonStyle(.plain)
        .padding(Spacing.large)
        .frame(width: 280)
    }

    private var statusBadge: some View {
        Badge(
            store.isRunning ? "Running" : "Stopped",
            tint: store.isRunning ? Palette.success : Palette.neutral
        )
    }

    private func urlRow(_ url: String, label: String) -> some View {
        HStack(spacing: Spacing.small) {
            Text(label).font(Typography.caption).foregroundStyle(Palette.tertiaryText).frame(width: 56, alignment: .leading)
            Text(url).font(Typography.codeSmall)
            Spacer()
            Button {
                Clipboard.copy(url)
            } label: {
                Image(systemName: "doc.on.doc")
            }
            .buttonStyle(.borderless)
        }
    }
}
