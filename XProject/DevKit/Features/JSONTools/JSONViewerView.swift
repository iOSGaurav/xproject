import SwiftUI

/// The Viewer: paste JSON on the left, explore it as a collapsible tree on the
/// right. Node stats and the selected path appear in the inspector.
struct JSONViewerView: View {
    @Bindable var store: JSONStore

    var body: some View {
        JSONToolLayout(tool: .viewer) {
            HStack(alignment: .top, spacing: Spacing.large) {
                JSONEditorField(title: "JSON", text: $store.viewerText, minHeight: 400)
                    .frame(maxWidth: .infinity)
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    Text("Tree").font(Typography.headline)
                    tree
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    @ViewBuilder
    private var tree: some View {
        switch JSONStore.parse(store.viewerText) {
        case .empty:
            EmptyStateView(
                title: "Nothing to Show",
                systemImage: "curlybraces",
                message: "Paste JSON to see its tree."
            )
            .frame(minHeight: 400)
        case let .failure(error):
            VStack {
                ParseStatusLabel(result: .failure(error))
                Spacer()
            }
            .frame(minHeight: 400, alignment: .top)
        case let .success(value):
            JSONTreeView(root: value, selectedPath: $store.viewerSelectedPath)
                .frame(minHeight: 400)
        }
    }
}

#Preview {
    JSONViewerView(store: JSONStore())
        .frame(width: 900, height: 600)
}
