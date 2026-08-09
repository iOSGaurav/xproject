import SwiftUI

/// The Accessibility feature: contrast checking, palette auditing, and live
/// system status. A two-column layout with a tool list beside the selected tool.
public struct AccessibilityScene: View {
    @State private var selection: AccessibilityTool? = .contrast

    public init() {}

    public var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Section("Accessibility") {
                    ForEach(AccessibilityTool.allCases) { tool in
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
            .navigationTitle("Accessibility")
            .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 300)
        } detail: {
            if let selection {
                detail(for: selection)
            } else {
                EmptyStateView(title: "Choose a Tool", systemImage: "accessibility", message: "Select an accessibility tool from the sidebar.")
            }
        }
    }

    @ViewBuilder
    private func detail(for tool: AccessibilityTool) -> some View {
        switch tool {
        case .contrast: ContrastCheckerView()
        case .audit: PaletteAuditView()
        case .status: SystemStatusView()
        }
    }
}
