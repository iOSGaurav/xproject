import SwiftUI

/// The Utilities feature: a categorized list of small developer tools beside the
/// selected tool's view. A two-column layout, since utilities are stateless and
/// need no inspector.
struct UtilitiesScene: View {
    @State private var selection: UtilityTool? = .uuid

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                ForEach(UtilityTool.Category.allCases) { category in
                    Section(category.title) {
                        ForEach(UtilityTool.allCases.filter { $0.category == category }) { tool in
                            Label(tool.title, systemImage: tool.systemImage)
                                .tag(tool)
                        }
                    }
                }
            }
            .navigationTitle("Utilities")
            .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 320)
        } detail: {
            if let selection {
                detail(for: selection)
            } else {
                EmptyStateView(
                    title: "Choose a Tool",
                    systemImage: "wrench.and.screwdriver",
                    message: "Select a utility from the sidebar."
                )
            }
        }
    }

    @ViewBuilder
    private func detail(for tool: UtilityTool) -> some View {
        switch tool {
        case .uuid: UUIDToolView()
        case .password: PasswordToolView()
        case .qrcode: QRCodeToolView()
        case .base64: Base64ToolView()
        case .hash: HashToolView()
        case .jwt: JWTToolView()
        case .timestamp: TimestampToolView()
        case .color: ColorToolView()
        case .regex: RegexToolView()
        case .markdown: MarkdownToolView()
        }
    }
}

#Preview {
    UtilitiesScene()
        .frame(width: 1000, height: 700)
}
