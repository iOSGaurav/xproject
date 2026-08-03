import SwiftUI

/// The application's root view: the feature rail beside the selected feature's
/// three-panel scene.
///
/// This is the single entry point the app shell renders. It owns the
/// ``AppModel`` and hands each feature scene the shared `ModelContainer`.
public struct RootView: View {
    @State private var model = AppModel()

    public init() {}

    public var body: some View {
        @Bindable var model = model

        VStack(spacing: 0) {
            if let warning = model.storageWarning {
                warningBanner(warning)
            }
            HStack(spacing: 0) {
                FeatureRailView(selection: $model.selectedSection)
                Divider()
                featureScene
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(minWidth: 960, minHeight: 600)
        .task { await model.bootstrapPlugins() }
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
        case .utilities:
            UtilitiesScene()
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
    RootView()
}
