import Foundation

/// The kinds of report DevKit can generate from its own data.
public enum ReportKind: String, Sendable, CaseIterable, Identifiable {
    case projects
    case plugins
    case environment

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .projects: "Projects"
        case .plugins: "Plugins"
        case .environment: "Environment"
        }
    }

    public var systemImage: String {
        switch self {
        case .projects: "square.grid.2x2"
        case .plugins: "puzzlepiece.extension"
        case .environment: "cpu"
        }
    }

    public var detail: String {
        switch self {
        case .projects: "All tracked projects and their health."
        case .plugins: "Installed plugins, versions, and permissions."
        case .environment: "Host, OS, and DevKit runtime details."
        }
    }
}

/// Builds ``Report`` values from live app data.
@MainActor
public struct ReportBuilder {
    private let projectsRepository: any ProjectsRepositoryProtocol
    private let pluginRegistry: PluginRegistry

    public init(
        projectsRepository: any ProjectsRepositoryProtocol,
        pluginRegistry: PluginRegistry
    ) {
        self.projectsRepository = projectsRepository
        self.pluginRegistry = pluginRegistry
    }

    public func build(_ kind: ReportKind) async -> Report {
        switch kind {
        case .projects: await projectsReport()
        case .plugins: await pluginsReport()
        case .environment: environmentReport()
        }
    }

    private func projectsReport() async -> Report {
        let projects = await (try? projectsRepository.all()) ?? []
        let favorites = projects.filter(\.isFavorite).count

        let blocks: [ReportBlock] = projects.isEmpty
            ? [.text("No projects are being tracked yet.")]
            : [.table(ReportTable(
                headers: ["Name", "Type", "Health", "Favorite", "Path"],
                rows: projects.map { project in
                    [
                        project.name,
                        project.kind.displayName,
                        project.health.rawValue.capitalized,
                        project.isFavorite ? "★" : "",
                        project.path,
                    ]
                }
            ))]

        return Report(
            title: "Projects Report",
            subtitle: "Every project DevKit is tracking.",
            metadata: [
                ReportKeyValue(key: "Total Projects", value: "\(projects.count)"),
                ReportKeyValue(key: "Favorites", value: "\(favorites)"),
            ],
            sections: [ReportSection(title: "Projects", blocks: blocks)]
        )
    }

    private func pluginsReport() async -> Report {
        let installed = await pluginRegistry.allInstalled()
            .sorted { $0.manifest.name.localizedCaseInsensitiveCompare($1.manifest.name) == .orderedAscending }

        let blocks: [ReportBlock] = installed.isEmpty
            ? [.text("No plugins are installed.")]
            : [.table(ReportTable(
                headers: ["Name", "Version", "Author", "State", "Granted Permissions"],
                rows: installed.map { plugin in
                    [
                        plugin.manifest.name,
                        plugin.manifest.version.description,
                        plugin.manifest.author,
                        plugin.state.rawValue.capitalized,
                        plugin.grantedCapabilities.map(\.displayName).sorted().joined(separator: ", "),
                    ]
                }
            ))]

        return Report(
            title: "Plugins Report",
            subtitle: "Installed plugins and their permissions.",
            metadata: [ReportKeyValue(key: "Installed Plugins", value: "\(installed.count)")],
            sections: [ReportSection(title: "Plugins", blocks: blocks)]
        )
    }

    private func environmentReport() -> Report {
        let info = ProcessInfo.processInfo
        let os = info.operatingSystemVersion
        let memoryGB = Double(info.physicalMemory) / 1_073_741_824

        let pairs = [
            ReportKeyValue(key: "DevKit Version", value: AppModel.hostVersion.description),
            ReportKeyValue(key: "Operating System", value: "macOS \(os.majorVersion).\(os.minorVersion).\(os.patchVersion)"),
            ReportKeyValue(key: "Host Name", value: info.hostName),
            ReportKeyValue(key: "Processors", value: "\(info.processorCount) (\(info.activeProcessorCount) active)"),
            ReportKeyValue(key: "Physical Memory", value: String(format: "%.1f GB", memoryGB)),
            ReportKeyValue(key: "Locale", value: Locale.current.identifier),
        ]

        return Report(
            title: "Environment Report",
            subtitle: "Host and runtime information.",
            sections: [ReportSection(title: "System", blocks: [.keyValues(pairs)])]
        )
    }
}
