import SwiftUI
import SwiftData

/// The complete Workspace feature assembled into the three-panel layout.
///
/// This is the feature's public entry point. The app composition root injects a
/// repository (SwiftData in production); previews and tests can inject any
/// ``WorkspaceRepositoryProtocol``.
public struct WorkspaceScene: View {
    @State private var store: WorkspaceStore
    @State private var router = Router()

    public init(repository: any WorkspaceRepositoryProtocol) {
        _store = State(initialValue: WorkspaceStore(repository: repository))
    }

    /// Builds the scene from a SwiftData container.
    public init(container: ModelContainer) {
        let repository = SwiftDataWorkspaceRepository(modelContainer: container)
        _store = State(initialValue: WorkspaceStore(repository: repository))
    }

    public var body: some View {
        ThreePanelScene {
            WorkspaceSidebarView(store: store)
        } content: {
            WorkspaceDetailView(store: store)
        } inspector: {
            WorkspaceInspectorView(store: store)
        }
        .environment(router)
        .task { await store.load() }
    }
}

#Preview {
    // An in-memory container seeded with one sample workspace.
    let container = try! ModelContainer(
        for: WorkspaceModel.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let sample = Workspace(
        name: "DevKit",
        summary: "The developer toolkit project.",
        tasks: [WorkspaceTask(title: "Ship the plugin system", priority: .high)],
        environmentVariables: [EnvironmentVariable(key: "API_TOKEN", value: "secret", isSecret: true)]
    )
    container.mainContext.insert(WorkspaceModel(sample))

    return WorkspaceScene(container: container)
        .frame(width: 1100, height: 700)
}
