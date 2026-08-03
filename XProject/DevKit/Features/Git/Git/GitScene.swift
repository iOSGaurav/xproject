import SwiftUI
import SwiftData

/// The complete Git feature assembled into the three-panel layout.
public struct GitScene: View {
    @State private var store: GitStore
    @State private var router = Router()

    /// Builds the scene from a SwiftData container (production).
    public init(container: ModelContainer) {
        let repositoryList = SwiftDataGitRepositoryListStore(modelContainer: container)
        _store = State(initialValue: GitStore(service: GitCLIService(), repositoryList: repositoryList))
    }

    public var body: some View {
        ThreePanelScene {
            GitSidebarView(store: store)
        } content: {
            GitContentView(store: store)
        } inspector: {
            GitInspectorView(store: store)
        }
        .environment(router)
        .task { await store.loadRepositories() }
        .alert(
            "Git Error",
            isPresented: Binding(
                get: { store.actionError != nil },
                set: { if !$0 { store.actionError = nil } }
            )
        ) {
            Button("OK", role: .cancel) { store.actionError = nil }
        } message: {
            Text(store.actionError?.message ?? "")
        }
    }
}

#Preview {
    let container = try! ModelContainer(
        for: GitRepositoryModel.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    return GitScene(container: container)
        .frame(width: 1200, height: 760)
}
