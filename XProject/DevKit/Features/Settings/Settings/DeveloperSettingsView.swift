import SwiftData
import SwiftUI

/// The Developer pane: opt into diagnostic and advanced behaviors. Everything
/// beyond the master switch is hidden until developer mode is enabled.
struct DeveloperSettingsView: View {
    @Bindable var store: SettingsStore

    var body: some View {
        SettingsPaneScaffold(
            title: "Developer",
            subtitle: "Diagnostic tools and advanced options for power users."
        ) {
            Section {
                Toggle("Enable Developer Mode", isOn: developerModeBinding)
            } footer: {
                Text("Unlocks verbose diagnostics and advanced controls. Leave off for everyday use.")
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }

            if store.settings.developer.isDeveloperModeEnabled {
                Section("Diagnostics") {
                    Toggle("Verbose Logging", isOn: flagBinding(\.verboseLogging))
                    Toggle("Show Debug Overlay", isOn: flagBinding(\.showsDebugOverlay))
                }

                Section {
                    Toggle("Allow Unsigned Plugins", isOn: flagBinding(\.allowsUnsignedPlugins))
                } header: {
                    Text("Plugins")
                } footer: {
                    Label(
                        "Loading unsigned plugins runs untrusted code with the permissions you grant it. Only enable this while developing your own plugins.",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.warning)
                }
            }
        }
    }

    private var developerModeBinding: Binding<Bool> {
        Binding(
            get: { store.settings.developer.isDeveloperModeEnabled },
            set: { newValue in store.updateDeveloper { $0.isDeveloperModeEnabled = newValue } }
        )
    }

    private func flagBinding(_ keyPath: WritableKeyPath<DeveloperSettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { store.settings.developer[keyPath: keyPath] },
            set: { newValue in store.updateDeveloper { $0[keyPath: keyPath] = newValue } }
        )
    }
}

#Preview {
    let store = SettingsStore(
        repository: InMemorySettingsRepository(),
        secureStore: InMemorySecureStore()
    )
    DeveloperSettingsView(store: store)
        .frame(width: 680, height: 500)
}
