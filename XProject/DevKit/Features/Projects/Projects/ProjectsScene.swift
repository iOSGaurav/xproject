import SwiftUI
import SwiftData

/// The complete Projects feature assembled into the three-panel layout.
///
/// The content column shows the dashboard when nothing is selected, and the
/// project editor when a project is chosen.
public struct ProjectsScene: View {
    @State private var store: ProjectsStore
    @State private var router = Router()

    public init(repository: any ProjectsRepositoryProtocol) {
        _store = State(initialValue: ProjectsStore(repository: repository))
    }

    /// Builds the scene from a SwiftData container.
    public init(container: ModelContainer) {
        let repository = SwiftDataProjectsRepository(modelContainer: container)
        _store = State(initialValue: ProjectsStore(repository: repository))
    }

    public var body: some View {
        ThreePanelScene {
            ProjectsSidebarView(store: store)
        } content: {
            if store.selectedProject == nil {
                ProjectDashboardView(store: store)
            } else {
                ProjectDetailView(store: store)
            }
        } inspector: {
            ProjectInspectorView(store: store)
        }
        .environment(router)
        .task { await store.load() }
    }
}

#Preview {
    let container = try! ModelContainer(
        for: ProjectModel.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let samples = [
        Project(name: "DevKit", summary: "The developer toolkit.", kind: .app,
                health: .healthy, isFavorite: true, lastOpenedAt: Date()),
        Project(name: "PluginSDK", summary: "Plugin authoring SDK.", kind: .package,
                health: .warning),
    ]
    for sample in samples {
        container.mainContext.insert(ProjectModel(sample))
    }
    return ProjectsScene(container: container)
        .frame(width: 1100, height: 700)
}
