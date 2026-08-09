import SwiftData
import SwiftUI

/// The Reporting feature: choose a report, preview it, and export to any format.
public struct ReportingScene: View {
    @State private var store: ReportingStore

    public init(container: ModelContainer, pluginRegistry: PluginRegistry) {
        let builder = ReportBuilder(
            projectsRepository: SwiftDataProjectsRepository(modelContainer: container),
            pluginRegistry: pluginRegistry
        )
        _store = State(initialValue: ReportingStore(builder: builder))
    }

    public var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 300)
        } detail: {
            detail
        }
        .task { await store.generate() }
        .onChange(of: store.selectedKind) { _, _ in Task { await store.generate() } }
        .alert("Export Failed", isPresented: exportErrorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.exportError ?? "")
        }
    }

    private var sidebar: some View {
        List(selection: kindBinding) {
            Section("Reports") {
                ForEach(ReportKind.allCases) { kind in
                    VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                        Label(kind.title, systemImage: kind.systemImage)
                        Text(kind.detail)
                            .font(Typography.caption)
                            .foregroundStyle(Palette.secondaryText)
                    }
                    .tag(kind)
                }
            }
        }
        .navigationTitle("Reports")
    }

    @ViewBuilder
    private var detail: some View {
        Group {
            switch store.report {
            case .idle, .loading:
                ProgressView("Building report…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case let .loaded(report):
                preview(for: report)
            case let .failed(error):
                EmptyStateView(
                    title: "Couldn’t Build Report",
                    systemImage: "exclamationmark.triangle",
                    message: error.message
                )
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Picker("Format", selection: $store.selectedFormat) {
                    ForEach(ReportFormat.allCases) { format in
                        Label(format.displayName, systemImage: format.systemImage).tag(format)
                    }
                }
                .pickerStyle(.menu)

                Button {
                    store.export()
                } label: {
                    Label("Export", systemImage: "square.and.arrow.up")
                }
                .disabled(store.report.value == nil)
            }
        }
    }

    private func preview(for report: Report) -> some View {
        ScrollView {
            Text(store.previewText)
                .font(Typography.code)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.xLarge)
        }
        .navigationTitle(report.title)
        .navigationSubtitle("\(store.selectedFormat.displayName) export ready")
    }

    private var kindBinding: Binding<ReportKind?> {
        Binding(
            get: { store.selectedKind },
            set: { if let value = $0 { store.selectedKind = value } }
        )
    }

    private var exportErrorBinding: Binding<Bool> {
        Binding(
            get: { store.exportError != nil },
            set: { if !$0 { store.exportError = nil } }
        )
    }
}

#Preview {
    let container = try! ModelContainer(
        for: ProjectModel.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    ReportingScene(
        container: container,
        pluginRegistry: PluginRegistry(hostVersion: AppModel.hostVersion)
    )
    .frame(width: 1000, height: 680)
}
