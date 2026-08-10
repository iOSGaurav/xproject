import SwiftUI

/// The complete JSON feature assembled into the three-panel layout.
///
/// The JSON tools are stateless (no persistence), so the scene owns a
/// ``JSONStore`` and a ``Router`` directly. The store is shared with both the
/// content and the inspector so the inspector reflects live results.
public struct JSONScene: View {
    @State private var store = JSONStore()
    @State private var router = Router()

    public init() {}

    public var body: some View {
        ThreePanelScene {
            JSONSidebarView(store: store)
        } content: {
            content
        } inspector: {
            JSONInspectorView(store: store)
        }
        .environment(router)
    }

    @ViewBuilder
    private var content: some View {
        switch store.activeTool {
        case .viewer: JSONViewerView(store: store)
        case .editor: JSONEditorView(store: store)
        case .formatter: JSONFormatterView(store: store)
        case .path: JSONPathView(store: store)
        case .schema: JSONSchemaView(store: store)
        case .diff: JSONDiffView(store: store)
        case .convert: JSONConvertView(store: store)
        case .model: JSONModelView(store: store)
        }
    }
}

#Preview {
    JSONScene()
        .frame(width: 1100, height: 720)
}
