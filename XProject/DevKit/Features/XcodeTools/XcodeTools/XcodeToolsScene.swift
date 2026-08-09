import SwiftUI

/// The Xcode Tools feature: a categorized list of Xcode-adjacent utilities
/// beside the selected tool. A two-column layout — each tool manages its own
/// state, so no inspector is needed.
public struct XcodeToolsScene: View {
    @State private var selection: XcodeTool? = .simulators

    public init() {}

    public var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Section("Xcode") {
                    ForEach(XcodeTool.allCases) { tool in
                        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                            Label(tool.title, systemImage: tool.systemImage)
                            Text(tool.detail)
                                .font(Typography.caption)
                                .foregroundStyle(Palette.secondaryText)
                        }
                        .tag(tool)
                    }
                }
            }
            .navigationTitle("Xcode")
            .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 300)
        } detail: {
            if let selection {
                detail(for: selection)
            } else {
                EmptyStateView(title: "Choose a Tool", systemImage: "hammer", message: "Select an Xcode tool from the sidebar.")
            }
        }
    }

    @ViewBuilder
    private func detail(for tool: XcodeTool) -> some View {
        switch tool {
        case .simulators: SimulatorManagerView()
        case .derivedData: DerivedDataCleanerView()
        case .provisioning: ProvisioningProfilesView()
        }
    }
}
