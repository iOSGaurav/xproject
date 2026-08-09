import AppKit
import SwiftData
import SwiftUI

/// The Updates pane: choose a release channel, control automatic checks, and
/// open the releases page to check manually.
struct UpdatesSettingsView: View {
    @Bindable var store: SettingsStore

    /// The project's releases page, opened by "Check for Updates".
    private static let releasesURL = URL(string: "https://github.com/iOSGaurav/xproject/releases")!

    var body: some View {
        SettingsPaneScaffold(
            title: "Updates",
            subtitle: "Keep DevKit current and choose how new versions reach you."
        ) {
            Section("Current Version") {
                LabeledContent("DevKit", value: AppModel.hostVersion.description)
                LabeledContent("Last Checked", value: lastCheckedText)
            }

            Section {
                Picker("Release Channel", selection: channelBinding) {
                    ForEach(UpdateChannel.allCases) { channel in
                        Text(channel.title).tag(channel)
                    }
                }
                Toggle("Check for updates automatically", isOn: autoCheckBinding)
            } header: {
                Text("Channel")
            } footer: {
                Text(store.settings.updates.channel.detail)
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }

            Section {
                Button {
                    NSWorkspace.shared.open(Self.releasesURL)
                    store.recordUpdateCheck()
                } label: {
                    Label("Check for Updates", systemImage: "arrow.triangle.2.circlepath")
                }
            }
        }
    }

    private var lastCheckedText: String {
        guard let date = store.settings.updates.lastCheckedAt else { return "Never" }
        return date.formatted(date: .abbreviated, time: .shortened)
    }

    private var channelBinding: Binding<UpdateChannel> {
        Binding(
            get: { store.settings.updates.channel },
            set: { newValue in store.updateUpdates { $0.channel = newValue } }
        )
    }

    private var autoCheckBinding: Binding<Bool> {
        Binding(
            get: { store.settings.updates.automaticallyChecks },
            set: { newValue in store.updateUpdates { $0.automaticallyChecks = newValue } }
        )
    }
}

#Preview {
    let store = SettingsStore(
        repository: InMemorySettingsRepository(),
        secureStore: InMemorySecureStore()
    )
    UpdatesSettingsView(store: store)
        .frame(width: 680, height: 480)
}
