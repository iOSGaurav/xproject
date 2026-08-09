import SwiftUI

/// The complete Settings feature assembled into a pane-based layout.
///
/// Settings deliberately differs from other feature scenes in two ways, both
/// because preferences are inherently global:
///
/// 1. It does **not** own its store. The ``SettingsStore`` is created and owned
///    by the app composition root and injected here, so appearance changes apply
///    window-wide, not only while this scene is visible.
/// 2. It uses a two-column pane layout (settings sidebar · pane) rather than the
///    three-panel scene, matching the platform's Settings conventions.
public struct SettingsScene: View {
    private let store: SettingsStore
    @State private var pluginsModel: PluginsSettingsModel
    @State private var selection: SettingsPane? = .appearance

    /// - Parameters:
    ///   - store: The app-owned settings store.
    ///   - pluginRegistry: The plugin registry backing the Plugins pane.
    public init(store: SettingsStore, pluginRegistry: PluginRegistry) {
        self.store = store
        _pluginsModel = State(initialValue: PluginsSettingsModel(registry: pluginRegistry))
    }

    public var body: some View {
        NavigationSplitView {
            List(SettingsPane.allCases, selection: $selection) { pane in
                Label(pane.title, systemImage: pane.systemImage)
                    .tag(pane)
            }
            .navigationTitle("Settings")
            .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 300)
        } detail: {
            if let selection {
                pane(for: selection)
            } else {
                EmptyStateView(
                    title: "Choose a Category",
                    systemImage: "gearshape",
                    message: "Select a settings category from the sidebar."
                )
            }
        }
    }

    @ViewBuilder
    private func pane(for pane: SettingsPane) -> some View {
        switch pane {
        case .appearance:
            AppearanceSettingsView(store: store)
        case .shortcuts:
            ShortcutsSettingsView(store: store)
        case .aiProviders:
            AIProvidersSettingsView(store: store)
        case .plugins:
            PluginsSettingsView(model: pluginsModel)
        case .updates:
            UpdatesSettingsView(store: store)
        case .developer:
            DeveloperSettingsView(store: store)
        }
    }
}
