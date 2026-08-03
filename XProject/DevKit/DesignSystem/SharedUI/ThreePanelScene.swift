import SwiftUI

/// The canonical three-panel macOS layout: **sidebar · content · inspector**.
///
/// Built on `NavigationSplitView` with a trailing `.inspector`, driven by the
/// shared ``Router``. Every top-level feature screen composes this scaffold, so
/// the window chrome, column sizing, and inspector toggling behave identically
/// everywhere.
public struct ThreePanelScene<Sidebar: View, Content: View, Inspector: View>: View {
    @Environment(Router.self) private var router

    private let sidebar: Sidebar
    private let content: Content
    private let inspector: Inspector

    public init(
        @ViewBuilder sidebar: () -> Sidebar,
        @ViewBuilder content: () -> Content,
        @ViewBuilder inspector: () -> Inspector
    ) {
        self.sidebar = sidebar()
        self.content = content()
        self.inspector = inspector()
    }

    public var body: some View {
        @Bindable var router = router

        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 360)
        } detail: {
            NavigationStack(path: $router.path) {
                content
            }
            .inspector(isPresented: $router.isInspectorVisible) {
                inspector
                    .inspectorColumnWidth(min: 260, ideal: 320, max: 480)
            }
        }
    }
}
