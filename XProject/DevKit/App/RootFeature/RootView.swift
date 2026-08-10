import SwiftUI

/// The application's root view: the feature rail beside the selected feature's
/// three-panel scene.
///
/// This is the single entry point the app shell renders. It owns the
/// ``AppModel`` and hands each feature scene the shared `ModelContainer`.
public struct RootView: View {
    private let model: AppModel

    /// - Parameter model: The app composition root, owned by the App scene so it
    ///   is shared with the menu-bar extra.
    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        @Bindable var model = model
        let theme = model.settingsStore.theme

        VStack(spacing: 0) {
            if let warning = model.storageWarning {
                warningBanner(warning)
            }
            HStack(spacing: 0) {
                FeatureRailView(
                    selection: $model.selectedSection,
                    notificationCenter: model.notificationCenter
                )
                Divider()
                featureScene
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(minWidth: 960, minHeight: 600)
        .background(commandPaletteHotkey)
        .overlay { CommandPaletteOverlay(store: model.commandPalette) }
        .overlay { ToastOverlay(center: model.toastCenter) }
        .tint(theme.accentColor)
        .preferredColorScheme(theme.appearance.colorScheme)
        .environment(\.theme, theme)
        .environment(\.toastCenter, model.toastCenter)
        .task { await model.bootstrap() }
    }

    /// A zero-size button whose sole purpose is to register the global ⌘K
    /// shortcut that toggles the command palette.
    private var commandPaletteHotkey: some View {
        Button("Toggle Command Palette") { model.commandPalette.toggle() }
            .keyboardShortcut("k", modifiers: .command)
            .opacity(0)
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var featureScene: some View {
        switch model.selectedSection {
        case .workspaces:
            WorkspaceScene(container: model.container)
        case .projects:
            ProjectsScene(container: model.container)
        case .git:
            GitScene(container: model.container)
        case .json:
            JSONScene()
        case .api:
            APIClientScene()
        case .mock:
            MockServerScene(store: model.mockServerStore)
        case .network:
            NetworkToolsScene()
        case .database:
            DatabaseScene()
        case .firebase:
            FirebaseScene()
        case .utilities:
            UtilitiesScene()
        case .xcode:
            XcodeToolsScene()
        case .push:
            PushTesterScene()
        case .swiftui:
            SwiftUIToolsScene()
        case .assets:
            AssetToolsScene()
        case .accessibility:
            AccessibilityScene()
        case .search:
            SearchScene(
                container: model.container,
                pluginRegistry: model.pluginRegistry,
                onNavigate: { model.selectedSection = $0 }
            )
        case .reporting:
            ReportingScene(
                container: model.container,
                pluginRegistry: model.pluginRegistry
            )
        case .analyzer:
            StaticAnalyzerScene()
        case .settings:
            SettingsScene(store: model.settingsStore, pluginRegistry: model.pluginRegistry)
        }
    }

    private func warningBanner(_ message: String) -> some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: "exclamationmark.triangle.fill")
            Text(message)
                .font(Typography.caption)
            Spacer()
        }
        .foregroundStyle(Palette.warning)
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.xSmall)
        .background(Palette.warning.opacity(0.12))
    }
}

#Preview {
    RootView(model: AppModel())
}
