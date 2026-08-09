import SwiftUI

/// The SwiftUI Tools feature: a live design-system explorer. A two-column layout
/// with a tool list beside the selected tool.
public struct SwiftUIToolsScene: View {
    @State private var selection: SwiftUITool? = .symbols

    public init() {}

    public var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Section("SwiftUI") {
                    ForEach(SwiftUITool.allCases) { tool in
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
            .navigationTitle("SwiftUI")
            .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 300)
        } detail: {
            if let selection {
                detail(for: selection)
            } else {
                EmptyStateView(title: "Choose a Tool", systemImage: "rectangle.on.rectangle", message: "Select a SwiftUI tool from the sidebar.")
            }
        }
    }

    @ViewBuilder
    private func detail(for tool: SwiftUITool) -> some View {
        switch tool {
        case .symbols: SFSymbolsBrowserView()
        case .colors: ColorsToolView()
        case .typography: TypographyToolView()
        case .spacing: SpacingToolView()
        case .preview: PreviewCanvasView()
        }
    }
}
